//
//  CloudSyncService.swift
//  kicktheAD
//
//  Synchronizes ad blocker settings, regional language selections, and custom
//  website rules across Apple devices using NSUbiquitousKeyValueStore.
//

import Foundation
import Security

enum CloudSyncStatus: Equatable, Sendable {
    case disabled
    case capabilityMissing
    case unavailable
    case syncing
    case synced(Date)
    case quotaExceeded
    case error(String)

    var shortText: String {
        switch self {
        case .disabled:
            return "Off"
        case .capabilityMissing:
            return "Setup needed"
        case .unavailable:
            return "Unavailable"
        case .syncing:
            return "Syncing…"
        case .synced:
            return "Synced"
        case .quotaExceeded:
            return "Quota full"
        case .error:
            return "Error"
        }
    }

    var detailText: String {
        switch self {
        case .disabled:
            return "iCloud sync is off • Rules sync locally with Safari"
        case .capabilityMissing:
            return "Enable iCloud Key-value storage with a paid Apple Developer team to sync across devices"
        case .unavailable:
            return "iCloud sync isn't available. Check your Apple Account and network connection."
        case .syncing:
            return "Syncing rules with iCloud…"
        case .synced(let date):
            return "iCloud synced \(date.formatted(date: .omitted, time: .shortened))"
        case .quotaExceeded:
            return "iCloud key-value storage limit (1 MB) reached"
        case .error(let message):
            return "iCloud sync error: \(message)"
        }
    }

    var symbolName: String {
        switch self {
        case .disabled: return "icloud.slash"
        case .capabilityMissing: return "exclamationmark.icloud"
        case .unavailable: return "exclamationmark.icloud"
        case .syncing: return "arrow.triangle.2.circlepath.icloud"
        case .synced: return "checkmark.icloud"
        case .quotaExceeded: return "exclamationmark.icloud"
        case .error: return "xmark.icloud"
        }
    }
}

/// Subset of configuration synced via iCloud Key-Value Storage.
struct SyncedCloudPayload: Codable, Equatable, Sendable {
    var masterEnabled: Bool
    var enabledOptions: Set<String>
    var enabledLanguageIDs: Set<String>
    var customRules: [CustomSiteRule]
    var showBadgeCount: Bool
    var reloadTabsOnChange: Bool
    var configVersion: Int
    var modifiedAt: Date

    init(from config: AdBlockConfig, modifiedAt: Date = Date()) {
        self.masterEnabled = config.masterEnabled
        self.enabledOptions = config.enabledOptions
        self.enabledLanguageIDs = config.enabledLanguageIDs
        self.customRules = config.customRules
        self.showBadgeCount = config.showBadgeCount
        self.reloadTabsOnChange = config.reloadTabsOnChange
        self.configVersion = config.configVersion
        self.modifiedAt = modifiedAt
    }
}

enum CloudSyncChangeEvent: Sendable {
    case remotePayload(SyncedCloudPayload, reason: Int)
    case accountChanged
    case quotaViolation
    case identityChanged
}

@MainActor
final class CloudSyncService {

    private static let cloudConfigKey = "kicktheAD_cloud_config_v1"
    private static let maxPayloadBytes = 900_000 // Stay comfortably below 1 MB KVS limit

    private let store: NSUbiquitousKeyValueStore?
    private var externalObserver: NSObjectProtocol?
    private var identityObserver: NSObjectProtocol?
    private var onChange: ((CloudSyncChangeEvent) -> Void)?

    /// Checks whether the signed binary includes `com.apple.developer.ubiquity-kvstore-identifier`.
    /// Free Personal Development Teams cannot provision the iCloud capability, so checking
    /// at runtime avoids crashes or spurious warnings until a paid team enables it.
    let hasKVStoreEntitlement: Bool

    init() {
        let entitled = Self.checkKVStoreEntitlement()
        self.hasKVStoreEntitlement = entitled
        self.store = entitled ? .default : nil
    }

    private static func checkKVStoreEntitlement() -> Bool {
        guard let task = SecTaskCreateFromSelf(nil) else { return false }
        let value = SecTaskCopyValueForEntitlement(
            task,
            "com.apple.developer.ubiquity-kvstore-identifier" as CFString,
            nil
        )
        return value != nil
    }

    /// Returns true when an Apple Account is signed into iCloud on this Mac.
    var isICloudAccountAvailable: Bool {
        hasKVStoreEntitlement && FileManager.default.ubiquityIdentityToken != nil
    }

    func startObserving(handler: @escaping (CloudSyncChangeEvent) -> Void) {
        stopObserving()
        guard let store else { return }
        self.onChange = handler

        externalObserver = NotificationCenter.default.addObserver(
            forName: NSUbiquitousKeyValueStore.didChangeExternallyNotification,
            object: store,
            queue: .main
        ) { [weak self] notification in
            let reason = (notification.userInfo?[NSUbiquitousKeyValueStoreChangeReasonKey] as? Int) ?? -1
            let changedKeys = notification.userInfo?[NSUbiquitousKeyValueStoreChangedKeysKey] as? [String] ?? []

            MainActor.assumeIsolated {
                guard let self else { return }
                switch reason {
                case NSUbiquitousKeyValueStoreQuotaViolationChange:
                    self.onChange?(.quotaViolation)
                case NSUbiquitousKeyValueStoreAccountChange:
                    self.onChange?(.accountChanged)
                case NSUbiquitousKeyValueStoreServerChange, NSUbiquitousKeyValueStoreInitialSyncChange:
                    if changedKeys.isEmpty || changedKeys.contains(Self.cloudConfigKey) {
                        if let payload = self.fetchRemotePayload() {
                            self.onChange?(.remotePayload(payload, reason: reason))
                        }
                    }
                default:
                    if let payload = self.fetchRemotePayload() {
                        self.onChange?(.remotePayload(payload, reason: reason))
                    }
                }
            }
        }

        identityObserver = NotificationCenter.default.addObserver(
            forName: .NSUbiquityIdentityDidChange,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.onChange?(.identityChanged)
            }
        }

        // Trigger initial pull from iCloud daemon
        store.synchronize()
    }

    func stopObserving() {
        if let externalObserver {
            NotificationCenter.default.removeObserver(externalObserver)
            self.externalObserver = nil
        }
        if let identityObserver {
            NotificationCenter.default.removeObserver(identityObserver)
            self.identityObserver = nil
        }
        self.onChange = nil
    }

    func fetchRemotePayload() -> SyncedCloudPayload? {
        guard let store, isICloudAccountAvailable else { return nil }
        store.synchronize()
        guard let data = store.data(forKey: Self.cloudConfigKey) else { return nil }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try? decoder.decode(SyncedCloudPayload.self, from: data)
    }

    @discardableResult
    func push(config: AdBlockConfig, modifiedAt: Date = Date()) -> CloudSyncStatus {
        guard hasKVStoreEntitlement else {
            return .capabilityMissing
        }
        guard let store, isICloudAccountAvailable else {
            return .unavailable
        }

        let payload = SyncedCloudPayload(from: config, modifiedAt: modifiedAt)
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601

        guard let data = try? encoder.encode(payload) else {
            return .error("Could not encode configuration")
        }

        guard data.count <= Self.maxPayloadBytes else {
            return .quotaExceeded
        }

        store.set(data, forKey: Self.cloudConfigKey)
        store.synchronize()
        return .synced(Date())
    }

    /// Merges local config with a remote iCloud payload.
    /// - Newer `modifiedAt` (or higher `configVersion`) wins for global toggles.
    /// - `customRules` are merged by domain using each rule's `updatedAt` timestamp
    ///   so rules added on separate devices are preserved.
    static func merge(local: AdBlockConfig, remote: SyncedCloudPayload) -> (config: AdBlockConfig, didChangeLocal: Bool) {
        let localTimestamp = local.modifiedAt ?? .distantPast
        let remoteIsNewer = remote.modifiedAt > localTimestamp
            || (remote.modifiedAt == localTimestamp && remote.configVersion > local.configVersion)

        var merged = local
        if remoteIsNewer {
            merged.masterEnabled = remote.masterEnabled
            merged.enabledOptions = remote.enabledOptions
            merged.enabledLanguageIDs = remote.enabledLanguageIDs
            merged.showBadgeCount = remote.showBadgeCount
            merged.reloadTabsOnChange = remote.reloadTabsOnChange
            merged.configVersion = max(local.configVersion, remote.configVersion)
            merged.modifiedAt = remote.modifiedAt
        }

        // Preserve local-only iCloudSyncEnabled preference (don't unexpectedly disable on another Mac)
        merged.iCloudSyncEnabled = local.iCloudSyncEnabled

        // Union custom website rules keeping the latest updatedAt entry per domain
        var rulesByDomain: [String: CustomSiteRule] = [:]
        for rule in local.customRules {
            rulesByDomain[rule.domain] = rule
        }
        for remoteRule in remote.customRules {
            if let existing = rulesByDomain[remoteRule.domain] {
                if remoteRule.updatedAt > existing.updatedAt {
                    rulesByDomain[remoteRule.domain] = remoteRule
                }
            } else {
                rulesByDomain[remoteRule.domain] = remoteRule
            }
        }
        let mergedRules = rulesByDomain.values.sorted { $0.domain < $1.domain }
        if mergedRules != merged.customRules {
            merged.customRules = mergedRules
            merged.configVersion = max(merged.configVersion, remote.configVersion)
        }

        let didChange = merged != local
        return (merged, didChange)
    }
}
