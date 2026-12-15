//
//  GeneralView.swift
//  kicktheAD
//
//  General settings page containing Global, Recommended, and Other protection toggles.
//

import SwiftUI

struct GeneralView: View {
    @Bindable var store: AdBlockStore

    private let globalOptions = GeneralOption.allCases.filter { $0.group == .global }
    private let recommendedOptions = GeneralOption.allCases.filter { $0.group == .recommended }
    private let otherOptions = GeneralOption.allCases.filter { $0.group == .other }

    var body: some View {
        SettingsPageScroll {
            if store.extensionStatusChecked && !store.isExtensionEnabled {
                extensionDisabledBanner
            }

            if !store.config.masterEnabled {
                protectionPausedBanner
            }

            SettingsCard(GeneralOptionGroup.global.rawValue) {
                ToggleSettingRow(
                    title: "iCloud Sync",
                    subtitle: "Sync rules and settings across your Apple devices",
                    color: Color(red: 0.16, green: 0.60, blue: 0.98),
                    symbolName: "icloud.fill",
                    isOn: Binding(
                        get: { store.config.iCloudSyncEnabled },
                        set: { store.setICloudSyncEnabled($0) }
                    ),
                    showDivider: true
                )

                ForEach(Array(globalOptions.enumerated()), id: \.element.id) { index, option in
                    optionRow(option, showDivider: index < globalOptions.count - 1)
                }
            }

            SettingsCard(GeneralOptionGroup.recommended.rawValue) {
                ForEach(Array(recommendedOptions.enumerated()), id: \.element.id) { index, option in
                    optionRow(option, showDivider: index < recommendedOptions.count - 1)
                }
            }

            SettingsCard(GeneralOptionGroup.other.rawValue) {
                ForEach(Array(otherOptions.enumerated()), id: \.element.id) { index, option in
                    optionRow(option, showDivider: index < otherOptions.count - 1)
                }
            }

            Text(store.syncStatusMessage)
                .font(.system(size: 11.5))
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .center)
                .padding(.top, 4)
        }
    }

    private func optionRow(_ option: GeneralOption, showDivider: Bool) -> some View {
        ToggleSettingRow(
            title: option.title,
            subtitle: option.subtitle,
            color: option.badgeColor,
            symbolName: option.badgeText == nil ? option.symbolName : nil,
            badgeText: option.badgeText,
            isOn: Binding(
                get: { store.config.isEnabled(option) },
                set: { store.setOption(option, enabled: $0) }
            ),
            showDivider: showDivider,
            isDisabled: option != .backgroundUpdates && !store.config.masterEnabled
        )
    }

    private var extensionDisabledBanner: some View {
        HStack(spacing: 12) {
            IconBadge(color: KickTheme.brandRed, symbolName: "safari.fill", size: 32)

            VStack(alignment: .leading, spacing: 2) {
                Text("Enable kicktheAD in Safari")
                    .font(.system(size: 13.5, weight: .semibold))
                Text("Turn on kicktheAD Extension in Safari Settings > Extensions to start blocking ads.")
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
            }

            Spacer(minLength: 12)

            Button("Open Safari Settings") {
                store.openSafariExtensionSettings()
            }
            .buttonStyle(.borderedProminent)
            .tint(KickTheme.brandRed)
            .controlSize(.small)
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(KickTheme.brandRed.opacity(0.10))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(KickTheme.brandRed.opacity(0.28), lineWidth: 1)
        )
    }

    private var protectionPausedBanner: some View {
        HStack(spacing: 12) {
            IconBadge(color: Color.orange, symbolName: "pause.fill", size: 30)

            VStack(alignment: .leading, spacing: 2) {
                Text("Protection is Paused")
                    .font(.system(size: 13.5, weight: .semibold))
                Text("Click the power button in the toolbar to resume ad blocking across Safari.")
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
            }

            Spacer(minLength: 12)

            Button("Resume") {
                store.setMaster(true)
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Color.orange.opacity(0.10))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(Color.orange.opacity(0.28), lineWidth: 1)
        )
    }
}
