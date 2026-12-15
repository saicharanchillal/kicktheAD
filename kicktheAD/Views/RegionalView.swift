//
//  RegionalView.swift
//  kicktheAD
//
//  Regional language filter lists matching the 32 language filters.
//

import SwiftUI

struct RegionalView: View {
    @Bindable var store: AdBlockStore
    let searchText: String

    private var filteredLanguages: [RegionalLanguage] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return RegionalLanguage.all }
        return RegionalLanguage.all.filter {
            $0.name.localizedCaseInsensitiveContains(query)
        }
    }

    var body: some View {
        SettingsPageScroll {
            if !store.config.regionalBannerDismissed && searchText.isEmpty {
                regionalInfoBanner
            }

            SettingsCard("Language Filters") {
                if filteredLanguages.isEmpty {
                    VStack(spacing: 8) {
                        Image(systemName: "magnifyingglass")
                            .font(.system(size: 22))
                            .foregroundStyle(.secondary)
                        Text("No languages match \"\(searchText)\"")
                            .font(.system(size: 13))
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 28)
                } else {
                    ForEach(Array(filteredLanguages.enumerated()), id: \.element.id) { index, language in
                        let showDivider = index < filteredLanguages.count - 1
                        if language.isAlwaysIncluded {
                            englishRow(language, showDivider: showDivider)
                        } else {
                            ToggleSettingRow(
                                title: language.name,
                                subtitle: nil,
                                color: .clear,
                                flag: language.flag,
                                isOn: Binding(
                                    get: { store.config.isLanguageEnabled(language.id) },
                                    set: { store.setLanguage(language.id, enabled: $0) }
                                ),
                                showDivider: showDivider,
                                isDisabled: !store.config.masterEnabled
                            )
                        }
                    }
                }
            }
        }
    }

    private func englishRow(_ language: RegionalLanguage, showDivider: Bool) -> some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                FlagBadge(flag: language.flag)

                Text(language.name)
                    .font(.system(size: 13.5, weight: .medium))

                Spacer()

                Image(systemName: "checkmark")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(KickTheme.brandRed)
                    .accessibilityLabel("Always included")
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)

            if showDivider {
                Divider()
                    .background(KickTheme.dividerColor)
                    .padding(.leading, 54)
            }
        }
    }

    private var regionalInfoBanner: some View {
        HStack(spacing: 14) {
            Image(systemName: "globe")
                .font(.system(size: 28, weight: .regular))
                .foregroundStyle(KickTheme.brandRed)
                .frame(width: 40, height: 40)

            VStack(alignment: .leading, spacing: 3) {
                Text("Block ads in other languages")
                    .font(.system(size: 14, weight: .semibold))
                Text("Enable filters for the languages of websites you visit. English filters are always included.")
                    .font(.system(size: 12.5))
                    .foregroundStyle(.secondary)
            }

            Spacer(minLength: 12)

            Button {
                withAnimation(.easeInOut(duration: 0.2)) {
                    store.dismissRegionalBanner()
                }
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(.secondary)
                    .frame(width: 24, height: 24)
                    .background(Circle().fill(Color.primary.opacity(0.08)))
            }
            .buttonStyle(.plain)
            .help("Dismiss banner")
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 16)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(KickTheme.cardBackground)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(KickTheme.cardBorder, lineWidth: 1)
        )
    }
}
