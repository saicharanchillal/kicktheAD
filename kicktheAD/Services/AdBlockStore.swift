//
//  AdBlockStore.swift
//  kicktheAD
//
//  Observable application state store managing shared App Group configuration,
//  Safari extension status, rule compilation, and background filter updates.
//

import AppKit
import Foundation
import Observation
import SafariServices
import UniformTypeIdentifiers

@Observable
@MainActor
final class AdBlockStore {

    // MARK: - Published State

    var config: AdBlockConfig
    var stats: FilterStats = .empty
    var isExtensionEnabled: Bool = false
    var extensionStatusChecked: Bool = false
    var isUpdatingFilters: Bool = false
    var lastUpdateMessage: String?
    var syncStatusMessage: String = "Synced with Safari Extension"
    var remoteCache: RemoteFilterCache = .empty
    var iCloudSyncStatus: CloudSyncStatus = .disabled

    // MARK: - Private Storage

    private let userDefaults: UserDefaults
    private let sharedContainerURL: URL?
    private let cloudSyncService = CloudSyncService()
    private var backgroundUpdateTask: Task<Void, Never>?
    private var cloudPushTask: Task<Void, Never>?

    // MARK: - Init

    init() {
        let suite = UserDefaults(suiteName: SharedConstants.appGroupID)
        self.userDefaults = suite ?? .standard
        self.sharedContainerURL = FileManager.default.containerURL(
            forSecurityApplicationGroupIdentifier: SharedConstants.appGroupID
        )

        self.config = Self.loadConfig(from: self.userDefaults)
        self.remoteCache = Self.loadRemoteCache(from: self.sharedContainerURL)

        compileAndPersist()
        configureCloudSync()
        configureBackgroundUpdateLoop()

        Task {
            await refreshExtensionStatus()
        }
    }

    // MARK: - Config Mutations

    func toggleMaster() {
        config.masterEnabled.toggle()
        config.modifiedAt = Date()
        config.configVersion += 1
        saveAndCompile(syncToCloud: true)
    }

    func setMaster(_ enabled: Bool) {
        guard config.masterEnabled != enabled else { return }
        config.masterEnabled = enabled
        config.modifiedAt = Date()
        config.configVersion += 1
        saveAndCompile(syncToCloud: true)
    }

    func setOption(_ option: GeneralOption, enabled: Bool) {
        config.set(option, enabled: enabled)
        saveAndCompile(syncToCloud: true)
        if option == .backgroundUpdates {
            configureBackgroundUpdateLoop()
            if enabled {
                Task { await updateFiltersNow() }
            }
        }
    }

    func setLanguage(_ languageID: String, enabled: Bool) {
        config.setLanguage(languageID, enabled: enabled)
        saveAndCompile(syncToCloud: true)
    }

    func setICloudSyncEnabled(_ enabled: Bool) {
        config.iCloudSyncEnabled = enabled
        saveConfigOnly()
        configureCloudSync()
        if enabled {
            syncWithICloudNow()
        }
    }

    func dismissRegionalBanner() {
        config.regionalBannerDismissed = true
        saveConfigOnly()
    }

    func resetDismissedBanners() {
        config.regionalBannerDismissed = false
        saveConfigOnly()
    }

    func setAppearance(_ mode: AppearanceMode) {
        config.appearanceMode = mode
        saveConfigOnly()
    }

    func setShowBadgeCount(_ enabled: Bool) {
        config.showBadgeCount = enabled
        config.modifiedAt = Date()
        config.configVersion += 1
        saveAndCompile(syncToCloud: true)
    }

    func setReloadTabsOnChange(_ enabled: Bool) {
        config.reloadTabsOnChange = enabled
        config.modifiedAt = Date()
        config.configVersion += 1
        saveAndCompile(syncToCloud: true)
    }

    // MARK: - Custom Website Rules

    func upsertCustomRule(_ rule: CustomSiteRule) {
        let normalizedDomain = CustomSiteRule.normalizeDomain(rule.domain)
        guard !normalizedDomain.isEmpty else { return }

        var updatedRule = rule
        updatedRule.domain = normalizedDomain
        updatedRule.updatedAt = Date()

        if let index = config.customRules.firstIndex(where: { $0.id == rule.id || $0.domain == normalizedDomain }) {
            config.customRules[index] = updatedRule
        } else {
            config.customRules.append(updatedRule)
        }
        config.customRules.sort { $0.domain < $1.domain }
        config.modifiedAt = Date()
        config.configVersion += 1
        saveAndCompile(syncToCloud: true)
    }

    func deleteCustomRule(id: UUID) {
        config.customRules.removeAll { $0.id == id }
        config.modifiedAt = Date()
        config.configVersion += 1
        saveAndCompile(syncToCloud: true)
    }

    func resetToDefaults() {
        let appearance = config.appearanceMode
        let syncEnabled = config.iCloudSyncEnabled
        config = .default
        config.appearanceMode = appearance
        config.iCloudSyncEnabled = syncEnabled
        config.modifiedAt = Date()
        remoteCache = .empty
        saveRemoteCache()
        lastUpdateMessage = nil
        saveAndCompile(syncToCloud: true)
    }

    // MARK: - Persistence & Rule Compilation

    func reloadFromSharedStore() {
        let latest = Self.loadConfig(from: userDefaults)
        if latest != config {
            config = latest
            compileAndPersist()
            scheduleCloudPush()
        } else if config.iCloudSyncEnabled {
            syncWithICloudNow()
        }
    }

    private func saveAndCompile(syncToCloud: Bool = false) {
        saveConfigOnly()
        compileAndPersist()
        if syncToCloud {
            scheduleCloudPush()
        }
    }

    // MARK: - iCloud Sync

    private func configureCloudSync() {
        guard config.iCloudSyncEnabled else {
            cloudPushTask?.cancel()
            cloudPushTask = nil
            cloudSyncService.stopObserving()
            iCloudSyncStatus = .disabled
            return
        }

        guard cloudSyncService.hasKVStoreEntitlement else {
            cloudPushTask?.cancel()
            cloudPushTask = nil
            cloudSyncService.stopObserving()
            iCloudSyncStatus = .capabilityMissing
            return
        }

        guard cloudSyncService.isICloudAccountAvailable else {
            iCloudSyncStatus = .unavailable
            cloudSyncService.startObserving { [weak self] event in
                self?.handleCloudSyncEvent(event)
            }
            return
        }

        cloudSyncService.startObserving { [weak self] event in
            self?.handleCloudSyncEvent(event)
        }
        syncWithICloudNow()
    }

    func syncWithICloudNow() {
        guard config.iCloudSyncEnabled else {
            iCloudSyncStatus = .disabled
            return
        }
        guard cloudSyncService.hasKVStoreEntitlement else {
            iCloudSyncStatus = .capabilityMissing
            return
        }
        guard cloudSyncService.isICloudAccountAvailable else {
            iCloudSyncStatus = .unavailable
            return
        }

        iCloudSyncStatus = .syncing
        if let remote = cloudSyncService.fetchRemotePayload() {
            let result = CloudSyncService.merge(local: config, remote: remote)
            if result.didChangeLocal {
                config = result.config
                saveAndCompile(syncToCloud: false)
            }
            let localTimestamp = config.modifiedAt ?? .distantPast
            if localTimestamp >= remote.modifiedAt {
                iCloudSyncStatus = cloudSyncService.push(config: config, modifiedAt: config.modifiedAt ?? Date())
            } else {
                iCloudSyncStatus = .synced(Date())
            }
        } else {
            // Seed iCloud with local configuration
            iCloudSyncStatus = cloudSyncService.push(config: config, modifiedAt: config.modifiedAt ?? Date())
        }
    }

    private func scheduleCloudPush() {
        guard config.iCloudSyncEnabled else { return }
        cloudPushTask?.cancel()
        cloudPushTask = Task { [weak self] in
            // Debounce rapid toggles so iCloud KVS does not throttle updates
            try? await Task.sleep(for: .milliseconds(750))
            guard !Task.isCancelled, let self, self.config.iCloudSyncEnabled else { return }
            self.iCloudSyncStatus = self.cloudSyncService.push(
                config: self.config,
                modifiedAt: self.config.modifiedAt ?? Date()
            )
        }
    }

    private func handleCloudSyncEvent(_ event: CloudSyncChangeEvent) {
        guard config.iCloudSyncEnabled else { return }
        switch event {
        case .remotePayload(let payload, _):
            let result = CloudSyncService.merge(local: config, remote: payload)
            if result.didChangeLocal {
                config = result.config
                saveAndCompile(syncToCloud: false)
            }
            iCloudSyncStatus = .synced(Date())
        case .accountChanged, .identityChanged:
            if cloudSyncService.isICloudAccountAvailable {
                syncWithICloudNow()
            } else {
                iCloudSyncStatus = .unavailable
            }
        case .quotaViolation:
            iCloudSyncStatus = .quotaExceeded
        }
    }

    private func saveConfigOnly() {
        if let encoded = try? JSONEncoder().encode(config) {
            userDefaults.set(encoded, forKey: SharedConstants.configDefaultsKey)
            userDefaults.synchronize()
        }
    }

    private func compileAndPersist() {
        let payload = FilterRuleCatalog.compile(config: config, remoteCache: remoteCache)
        self.stats = payload.stats

        if let data = try? JSONEncoder().encode(payload) {
            if let url = sharedContainerURL?.appendingPathComponent(SharedConstants.compiledPayloadFilename) {
                try? data.write(to: url, options: .atomic)
            }
            userDefaults.set(data, forKey: "kicktheAD_compiled_payload_v1")
            userDefaults.synchronize()
        }

        if config.masterEnabled {
            syncStatusMessage = "Synced with Safari Extension • \(stats.totalNetworkRules) network rules, \(stats.totalCSSSelectors) CSS selectors"
        } else {
            syncStatusMessage = "Protection paused • Custom blocked sites remain active"
        }

        DistributedNotificationCenter.default().post(
            name: Notification.Name("com.saicharan.kicktheAD.configChanged"),
            object: nil
        )
    }

    private func saveRemoteCache() {
        guard let url = sharedContainerURL?.appendingPathComponent(SharedConstants.remoteCacheFilename),
              let data = try? JSONEncoder().encode(remoteCache) else {
            return
        }
        try? data.write(to: url, options: .atomic)
    }

    private static func loadConfig(from defaults: UserDefaults) -> AdBlockConfig {
        guard let data = defaults.data(forKey: SharedConstants.configDefaultsKey),
              let decoded = try? JSONDecoder().decode(AdBlockConfig.self, from: data) else {
            return .default
        }
        return decoded
    }

    private static func loadRemoteCache(from containerURL: URL?) -> RemoteFilterCache {
        guard let url = containerURL?.appendingPathComponent(SharedConstants.remoteCacheFilename),
              let data = try? Data(contentsOf: url),
              let decoded = try? JSONDecoder().decode(RemoteFilterCache.self, from: data) else {
            return .empty
        }
        return decoded
    }

    // MARK: - Safari Extension Management

    func refreshExtensionStatus() async {
        do {
            let state = try await SFSafariExtensionManager.stateOfSafariExtension(withIdentifier: SharedConstants.extensionBundleID)
            isExtensionEnabled = state.isEnabled
        } catch {
            isExtensionEnabled = false
        }
        extensionStatusChecked = true
    }

    func openSafariExtensionSettings() {
        Task {
            try? await SFSafariApplication.showPreferencesForExtension(withIdentifier: SharedConstants.extensionBundleID)
        }
    }

    // MARK: - Filter Updates

    func updateFiltersNow() async {
        guard !isUpdatingFilters else { return }
        isUpdatingFilters = true
        lastUpdateMessage = "Updating filter lists…"

        let fetched = await FilterUpdateService.fetchUpdates(enabledLanguageIDs: config.enabledLanguageIDs)
        if !fetched.domainsByKey.isEmpty {
            remoteCache = fetched
            saveRemoteCache()
            config.lastUpdated = fetched.lastUpdated
            config.configVersion += 1
            saveAndCompile(syncToCloud: true)
            let remoteCount = fetched.domainsByKey.values.reduce(0) { $0 + $1.count }
            lastUpdateMessage = "Updated \(remoteCount) remote rules across \(fetched.domainsByKey.count) lists"
        } else {
            lastUpdateMessage = "Using built-in rules (offline or remote list unreachable)"
        }

        isUpdatingFilters = false
    }

    private func configureBackgroundUpdateLoop() {
        backgroundUpdateTask?.cancel()
        backgroundUpdateTask = nil

        guard config.isEnabled(.backgroundUpdates) else { return }

        let staleInterval: TimeInterval = 6 * 60 * 60
        let needsImmediateRefresh = Date().timeIntervalSince(remoteCache.lastUpdated) > staleInterval

        backgroundUpdateTask = Task { [weak self] in
            if needsImmediateRefresh {
                await self?.updateFiltersNow()
            }
            while !Task.isCancelled {
                // Check every 6 hours while the app runs
                try? await Task.sleep(for: .seconds(6 * 60 * 60))
                guard !Task.isCancelled, let self else { break }
                if self.config.isEnabled(.backgroundUpdates) {
                    await self.updateFiltersNow()
                }
            }
        }
    }

    // MARK: - Import / Export Rules

    func exportRules() {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.json]
        panel.nameFieldStringValue = "kicktheAD-rules.json"
        panel.title = "Export kicktheAD Configuration"

        if panel.runModal() == .OK, let url = panel.url {
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            encoder.dateEncodingStrategy = .iso8601
            do {
                let data = try encoder.encode(config)
                try data.write(to: url, options: .atomic)
                lastUpdateMessage = "Exported rules to \(url.lastPathComponent)"
            } catch {
                lastUpdateMessage = "Export failed: \(error.localizedDescription)"
            }
        }
    }

    func importRules() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.json]
        panel.allowsMultipleSelection = false
        panel.title = "Import kicktheAD Configuration"

        if panel.runModal() == .OK, let url = panel.url {
            do {
                let data = try Data(contentsOf: url)
                let decoder = JSONDecoder()
                decoder.dateDecodingStrategy = .iso8601
                var imported = try decoder.decode(AdBlockConfig.self, from: data)
                imported.iCloudSyncEnabled = config.iCloudSyncEnabled
                imported.modifiedAt = Date()
                imported.configVersion = config.configVersion + 1
                config = imported
                saveAndCompile(syncToCloud: true)
                lastUpdateMessage = "Imported configuration from \(url.lastPathComponent)"
            } catch {
                // Retry with default date strategy
                if let data = try? Data(contentsOf: url),
                   var imported = try? JSONDecoder().decode(AdBlockConfig.self, from: data) {
                    imported.iCloudSyncEnabled = config.iCloudSyncEnabled
                    imported.modifiedAt = Date()
                    imported.configVersion = config.configVersion + 1
                    config = imported
                    saveAndCompile(syncToCloud: true)
                    lastUpdateMessage = "Imported configuration from \(url.lastPathComponent)"
                } else {
                    lastUpdateMessage = "Could not read configuration file"
                }
            }
        }
    }

    // MARK: - Derived Helpers

    var enabledCategoryCount: Int {
        GeneralOption.allCases.filter { $0 != .backgroundUpdates && config.isEnabled($0) }.count
    }

    var appVersionString: String {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        return "v\(version) (\(build))"
    }
}
