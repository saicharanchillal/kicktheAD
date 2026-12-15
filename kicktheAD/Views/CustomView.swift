//
//  CustomView.swift
//  kicktheAD
//
//  Per-website custom blocking, pausing, and CSS element hiding rules.
//

import SwiftUI

struct CustomView: View {
    @Bindable var store: AdBlockStore
    let searchText: String
    @Binding var isShowingAddSheet: Bool

    @State private var editingRule: CustomSiteRule?

    private var filteredRules: [CustomSiteRule] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return store.config.customRules }
        return store.config.customRules.filter {
            $0.domain.localizedCaseInsensitiveContains(query)
                || $0.mode.displayName.localizedCaseInsensitiveContains(query)
        }
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            SettingsPageScroll {
                SettingsCard("Customize blocking per website") {
                    if filteredRules.isEmpty {
                        emptyStateView
                    } else {
                        ForEach(Array(filteredRules.enumerated()), id: \.element.id) { index, rule in
                            NavigationSettingRow(
                                title: rule.domain,
                                subtitle: subtitle(for: rule),
                                color: rule.mode.badgeColor,
                                symbolName: rule.mode.symbolName,
                                showChevron: true,
                                showDivider: index < filteredRules.count - 1
                            ) {
                                editingRule = rule
                            }
                            .contextMenu {
                                Button("Set as Paused") {
                                    var updated = rule
                                    updated.mode = .paused
                                    store.upsertCustomRule(updated)
                                }
                                Button("Set as Blocked") {
                                    var updated = rule
                                    updated.mode = .blocked
                                    store.upsertCustomRule(updated)
                                }
                                Button("Set as Custom") {
                                    var updated = rule
                                    updated.mode = .custom
                                    store.upsertCustomRule(updated)
                                }
                                Divider()
                                Button("Delete Rule", role: .destructive) {
                                    store.deleteCustomRule(id: rule.id)
                                }
                            }
                        }
                    }
                }
            }

            // Bottom subtle sync status bar
            HStack(spacing: 6) {
                Image(systemName: store.iCloudSyncStatus.symbolName)
                    .font(.system(size: 11.5))
                Text(store.iCloudSyncStatus.detailText)
                    .font(.system(size: 11.5))
            }
            .foregroundStyle(.secondary)
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity)
            .background(.ultraThinMaterial)
        }
        .sheet(isPresented: $isShowingAddSheet) {
            CustomRuleEditorSheet(existingRule: nil) { rule in
                store.upsertCustomRule(rule)
            } onDelete: { _ in }
        }
        .sheet(item: $editingRule) { rule in
            CustomRuleEditorSheet(existingRule: rule) { updated in
                store.upsertCustomRule(updated)
            } onDelete: { id in
                store.deleteCustomRule(id: id)
            }
        }
    }

    private func subtitle(for rule: CustomSiteRule) -> String {
        switch rule.mode {
        case .blocked:
            return "Blocked"
        case .paused:
            return "Paused"
        case .custom:
            var parts: [String] = []
            if rule.blockImages { parts.append("No images") }
            if rule.blockJavaScript { parts.append("No JS") }
            if rule.blockFonts { parts.append("No fonts") }
            if !rule.customCSS.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                parts.append("Custom CSS")
            }
            return parts.isEmpty ? "Custom" : "Custom • \(parts.joined(separator: ", "))"
        }
    }

    private var emptyStateView: some View {
        VStack(spacing: 10) {
            Image(systemName: searchText.isEmpty ? "checkmark.shield" : "magnifyingglass")
                .font(.system(size: 28))
                .foregroundStyle(.secondary)

            Text(searchText.isEmpty ? "No Custom Website Rules" : "No Matching Websites")
                .font(.system(size: 14, weight: .semibold))

            Text(searchText.isEmpty
                 ? "Click the + button in the toolbar to pause blocking, completely block a site, or add custom CSS rules."
                 : "No custom rules match \"\(searchText)\".")
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 320)

            if searchText.isEmpty {
                Button("Add Website") {
                    isShowingAddSheet = true
                }
                .buttonStyle(.borderedProminent)
                .tint(KickTheme.brandRed)
                .controlSize(.small)
                .padding(.top, 4)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 36)
        .padding(.horizontal, 16)
    }
}

// MARK: - Add / Edit Website Rule Sheet

private struct CustomRuleEditorSheet: View {
    @Environment(\.dismiss) private var dismiss

    let existingRule: CustomSiteRule?
    let onSave: (CustomSiteRule) -> Void
    let onDelete: (UUID) -> Void

    @State private var domain: String
    @State private var mode: SiteRuleMode
    @State private var customCSS: String
    @State private var blockImages: Bool
    @State private var blockJavaScript: Bool
    @State private var blockFonts: Bool
    @State private var validationError: String?

    init(
        existingRule: CustomSiteRule?,
        onSave: @escaping (CustomSiteRule) -> Void,
        onDelete: @escaping (UUID) -> Void
    ) {
        self.existingRule = existingRule
        self.onSave = onSave
        self.onDelete = onDelete
        _domain = State(initialValue: existingRule?.domain ?? "")
        _mode = State(initialValue: existingRule?.mode ?? .paused)
        _customCSS = State(initialValue: existingRule?.customCSS ?? "")
        _blockImages = State(initialValue: existingRule?.blockImages ?? false)
        _blockJavaScript = State(initialValue: existingRule?.blockJavaScript ?? false)
        _blockFonts = State(initialValue: existingRule?.blockFonts ?? false)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack {
                Text(existingRule == nil ? "Add Website Rule" : "Edit Website Rule")
                    .font(.system(size: 17, weight: .semibold))
                Spacer()
                Button("Cancel") { dismiss() }
                    .keyboardShortcut(.cancelAction)
            }

            VStack(alignment: .leading, spacing: 6) {
                Text("Domain")
                    .font(.system(size: 12.5, weight: .medium))
                    .foregroundStyle(.secondary)

                TextField("example.com", text: $domain)
                    .textFieldStyle(.roundedBorder)
                    .onChange(of: domain) { _, _ in
                        validationError = nil
                    }

                if let validationError {
                    Text(validationError)
                        .font(.system(size: 11.5))
                        .foregroundStyle(KickTheme.brandRed)
                }
            }

            VStack(alignment: .leading, spacing: 8) {
                Text("Mode")
                    .font(.system(size: 12.5, weight: .medium))
                    .foregroundStyle(.secondary)

                Picker("Mode", selection: $mode) {
                    ForEach(SiteRuleMode.allCases) { item in
                        Text(item.displayName).tag(item)
                    }
                }
                .pickerStyle(.segmented)

                Text(mode.description)
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
            }

            if mode == .custom {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Per-Site Restrictions")
                        .font(.system(size: 12.5, weight: .medium))
                        .foregroundStyle(.secondary)

                    Toggle("Don't Load Images", isOn: $blockImages)
                    Toggle("Block JavaScript", isOn: $blockJavaScript)
                    Toggle("Block Custom Webfonts", isOn: $blockFonts)

                    Text("Custom CSS (element hiding rules)")
                        .font(.system(size: 12.5, weight: .medium))
                        .foregroundStyle(.secondary)
                        .padding(.top, 4)

                    TextEditor(text: $customCSS)
                        .font(.system(size: 12, design: .monospaced))
                        .frame(height: 88)
                        .padding(6)
                        .background(
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .fill(Color.primary.opacity(0.05))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .strokeBorder(KickTheme.cardBorder, lineWidth: 1)
                        )
                    Text("Example: .promo-banner, #sidebar { display: none !important; }")
                        .font(.system(size: 11))
                        .foregroundStyle(.tertiary)
                }
            }

            Spacer(minLength: 4)

            HStack {
                if let existingRule {
                    Button("Delete Rule", role: .destructive) {
                        onDelete(existingRule.id)
                        dismiss()
                    }
                }
                Spacer()
                Button("Save") {
                    guard CustomSiteRule.isValidDomain(domain) else {
                        validationError = "Enter a valid domain such as example.com"
                        return
                    }
                    let rule = CustomSiteRule(
                        id: existingRule?.id ?? UUID(),
                        domain: domain,
                        mode: mode,
                        customCSS: customCSS,
                        blockImages: blockImages,
                        blockJavaScript: blockJavaScript,
                        blockFonts: blockFonts
                    )
                    onSave(rule)
                    dismiss()
                }
                .buttonStyle(.borderedProminent)
                .tint(KickTheme.brandRed)
                .keyboardShortcut(.defaultAction)
            }
        }
        .padding(22)
        .frame(width: 440)
    }
}
