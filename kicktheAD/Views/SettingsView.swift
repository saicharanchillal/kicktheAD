//
//  SettingsView.swift
//  kicktheAD
//
//  App preferences, filter updates, import/export, Safari extension status, and about section.
//

import SwiftUI

struct SettingsView: View {
    @Bindable var store: AdBlockStore

    @State private var isShowingPreferences = false
    @State private var isShowingWhatsNew = false
    @State private var isShowingPrivacy = false

    var body: some View {
        SettingsPageScroll {
            SettingsCard("Extension & Filters") {
                NavigationSettingRow(
                    title: "Safari Extension Status",
                    subtitle: store.isExtensionEnabled ? "Active and blocking content in Safari" : "Turn on in Safari Settings > Extensions",
                    trailingText: store.isExtensionEnabled ? "Enabled" : "Disabled",
                    color: store.isExtensionEnabled ? KickTheme.toggleGreen : KickTheme.brandRed,
                    symbolName: "safari.fill",
                    showDivider: true
                ) {
                    store.openSafariExtensionSettings()
                }

                NavigationSettingRow(
                    title: store.isUpdatingFilters ? "Updating Filters…" : "Update Filters Now",
                    subtitle: updateSubtitle,
                    trailingText: "\(store.stats.totalNetworkRules) rules",
                    color: Color(red: 0.36, green: 0.44, blue: 0.98),
                    symbolName: "arrow.triangle.2.circlepath",
                    showChevron: false,
                    showDivider: true
                ) {
                    Task { await store.updateFiltersNow() }
                }

                NavigationSettingRow(
                    title: "iCloud Sync",
                    subtitle: store.iCloudSyncStatus.detailText,
                    trailingText: store.iCloudSyncStatus.shortText,
                    color: Color(red: 0.16, green: 0.60, blue: 0.98),
                    symbolName: store.iCloudSyncStatus.symbolName,
                    showChevron: false,
                    showDivider: true
                ) {
                    if store.config.iCloudSyncEnabled {
                        store.syncWithICloudNow()
                    } else {
                        store.setICloudSyncEnabled(true)
                    }
                }

                NavigationSettingRow(
                    title: "Preferences",
                    subtitle: "Appearance, toolbar badge, and sync behavior",
                    color: Color(red: 0.52, green: 0.54, blue: 0.58),
                    symbolName: "gearshape.fill",
                    showDivider: false
                ) {
                    isShowingPreferences = true
                }
            }

            SettingsCard("Rules Data") {
                NavigationSettingRow(
                    title: "Export Configuration",
                    subtitle: "Save toggles, regional filters, and custom rules as JSON",
                    color: Color(red: 0.14, green: 0.56, blue: 0.98),
                    symbolName: "square.and.arrow.up.fill",
                    showDivider: true
                ) {
                    store.exportRules()
                }

                NavigationSettingRow(
                    title: "Import Configuration",
                    subtitle: "Restore a previously exported kicktheAD JSON file",
                    color: Color(red: 0.96, green: 0.58, blue: 0.16),
                    symbolName: "square.and.arrow.down.fill",
                    showDivider: false
                ) {
                    store.importRules()
                }
            }

            SettingsCard("About") {
                VStack(alignment: .leading, spacing: 0) {
                    Text("kicktheAD blocks ads, trackers, and annoyances directly in Safari without collecting your browsing history.")
                        .font(.system(size: 12.5))
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 12)

                    Divider()
                        .background(KickTheme.dividerColor)

                    NavigationSettingRow(
                        title: "What's New",
                        trailingText: store.appVersionString,
                        color: Color(red: 0.52, green: 0.54, blue: 0.58),
                        symbolName: "list.bullet.rectangle.fill",
                        showDivider: true
                    ) {
                        isShowingWhatsNew = true
                    }

                    NavigationSettingRow(
                        title: "Privacy & Terms",
                        color: Color(red: 0.52, green: 0.54, blue: 0.58),
                        symbolName: "hand.raised.fill",
                        showDivider: true
                    ) {
                        isShowingPrivacy = true
                    }

                    ShareLink(
                        item: "kicktheAD — Fast, private ad and tracker blocker for Safari."
                    ) {
                        HStack(spacing: 12) {
                            IconBadge(color: Color(red: 0.14, green: 0.56, blue: 0.98), symbolName: "square.and.arrow.up")
                            Text("Share App")
                                .font(.system(size: 13.5, weight: .medium))
                                .foregroundStyle(.primary)
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(.tertiary)
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 11)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }

            if let message = store.lastUpdateMessage {
                Text(message)
                    .font(.system(size: 11.5))
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .center)
            }
        }
        .sheet(isPresented: $isShowingPreferences) {
            PreferencesSheet(store: store)
        }
        .sheet(isPresented: $isShowingWhatsNew) {
            InfoModalSheet(
                title: "What's New in kicktheAD \(store.appVersionString)",
                icon: "sparkles",
                color: KickTheme.brandRed,
                bullets: [
                    "Full native macOS SwiftUI interface with Liquid Glass toolbar and sidebar.",
                    "17 granular protection toggles covering ads, anti-adblock, safe browsing, trackers, adult sites, cookies, popups, app banners, annoyances, comments, social buttons, webfonts, mining, images, JavaScript, and Force HTTPS.",
                    "32 regional language filter lists with instant search.",
                    "Per-website custom rules supporting Blocked, Paused, and Custom CSS modes.",
                    "Safari toolbar popup for quick pause, block, and status checks."
                ]
            )
        }
        .sheet(isPresented: $isShowingPrivacy) {
            InfoModalSheet(
                title: "Privacy & Terms",
                icon: "hand.raised.fill",
                color: Color(red: 0.18, green: 0.78, blue: 0.35),
                bullets: [
                    "Zero browsing history collection: all blocking runs locally on your Mac inside Safari's Declarative Net Request engine.",
                    "No analytics, telemetry, or third-party tracking SDKs are included in kicktheAD.",
                    "Optional Background Updates fetch public filter lists only when enabled.",
                    "Your custom website rules stay on-device in the shared kicktheAD App Group container."
                ]
            )
        }
    }

    private var updateSubtitle: String {
        if let updated = store.stats.lastUpdated {
            return "Last updated \(updated.formatted(date: .abbreviated, time: .shortened))"
        }
        return "Using curated built-in filter lists"
    }
}

// MARK: - Preferences Sheet

private struct PreferencesSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Bindable var store: AdBlockStore

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack {
                Text("Preferences")
                    .font(.system(size: 17, weight: .semibold))
                Spacer()
                Button("Done") { dismiss() }
                    .buttonStyle(.borderedProminent)
                    .tint(KickTheme.brandRed)
                    .keyboardShortcut(.defaultAction)
            }

            VStack(alignment: .leading, spacing: 10) {
                Text("Appearance")
                    .font(.system(size: 12.5, weight: .medium))
                    .foregroundStyle(.secondary)

                Picker("Appearance", selection: Binding(
                    get: { store.config.appearanceMode },
                    set: { store.setAppearance($0) }
                )) {
                    ForEach(AppearanceMode.allCases) { mode in
                        Text(mode.displayName).tag(mode)
                    }
                }
                .pickerStyle(.segmented)
            }

            Divider()

            Toggle("Show rule badge on Safari toolbar icon", isOn: Binding(
                get: { store.config.showBadgeCount },
                set: { store.setShowBadgeCount($0) }
            ))

            Toggle("Reload active tab after toggling site rule", isOn: Binding(
                get: { store.config.reloadTabsOnChange },
                set: { store.setReloadTabsOnChange($0) }
            ))

            Divider()

            HStack {
                Button("Show Dismissed Banners") {
                    store.resetDismissedBanners()
                }
                Spacer()
            }
        }
        .padding(22)
        .frame(width: 400)
    }
}

// MARK: - Info Sheet

private struct InfoModalSheet: View {
    @Environment(\.dismiss) private var dismiss
    let title: String
    let icon: String
    let color: Color
    let bullets: [String]

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 12) {
                IconBadge(color: color, symbolName: icon, size: 34)
                Text(title)
                    .font(.system(size: 16.5, weight: .semibold))
                Spacer()
            }

            VStack(alignment: .leading, spacing: 10) {
                ForEach(bullets, id: \.self) { bullet in
                    HStack(alignment: .top, spacing: 8) {
                        Circle()
                            .fill(color)
                            .frame(width: 6, height: 6)
                            .padding(.top, 6)
                        Text(bullet)
                            .font(.system(size: 13))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Color.primary.opacity(0.05))
            )

            HStack {
                Spacer()
                Button("Done") { dismiss() }
                    .buttonStyle(.borderedProminent)
                    .tint(KickTheme.brandRed)
                    .keyboardShortcut(.defaultAction)
            }
        }
        .padding(22)
        .frame(width: 440)
    }
}
