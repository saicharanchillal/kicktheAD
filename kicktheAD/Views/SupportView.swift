//
//  SupportView.swift
//  kicktheAD
//
//  Safari guides, setup tutorial, troubleshooting diagnostics, and website reporting.
//

import AppKit
import SwiftUI

private struct SupportGuide: Identifiable {
    let id = UUID()
    let title: String
    let symbolName: String
    let color: Color
    let intro: String
    let steps: [String]
}

struct SupportView: View {
    @Bindable var store: AdBlockStore

    @State private var selectedGuide: SupportGuide?
    @State private var isShowingTroubleshooting = false
    @State private var isShowingReportSheet = false
    @State private var isShowingResetConfirm = false

    private let safariGuides: [SupportGuide] = [
        SupportGuide(
            title: "Block YouTube Ads",
            symbolName: "play.rectangle.fill",
            color: Color(red: 0.96, green: 0.14, blue: 0.16),
            intro: "Get the cleanest YouTube playback experience in Safari using kicktheAD alongside Safari's built-in controls.",
            steps: [
                "Enable Block Ads and Bypass Anti-Adblock in the General tab.",
                "Ensure kicktheAD Extension is granted permission for youtube.com in Safari Settings > Extensions.",
                "If a pre-roll ad stalls, click the kicktheAD toolbar button in Safari and reload the page.",
                "For distraction-free viewing, enable Hide Article Comments and Hide Annoyances."
            ]
        ),
        SupportGuide(
            title: "Picture-in-Picture Mode",
            symbolName: "pip.enter",
            color: Color(red: 0.98, green: 0.58, blue: 0.14),
            intro: "Pop any HTML5 video into a floating macOS window so it stays on top while you work.",
            steps: [
                "Start playing a video in Safari.",
                "Right-click the audio icon in Safari's address bar and choose Enter Picture in Picture.",
                "On sites with custom players like YouTube, right-click the video twice and select Enter Picture in Picture.",
                "Resize or snap the floating window to any corner of your screen."
            ]
        ),
        SupportGuide(
            title: "Block Popups",
            symbolName: "macwindow.on.rectangle",
            color: Color(red: 0.14, green: 0.56, blue: 0.98),
            intro: "Combine Safari's native popup blocker with kicktheAD's Hide Popups filter for complete protection.",
            steps: [
                "Open kicktheAD > General and toggle on Hide Popups and Hide Cookie Prompts.",
                "In Safari, choose Safari > Settings > Websites > Pop-up Windows.",
                "Set 'When visiting other websites' to Block and Notify.",
                "Add trusted web apps to Allow only when needed."
            ]
        ),
        SupportGuide(
            title: "Reader Mode",
            symbolName: "doc.text.fill",
            color: Color(red: 0.18, green: 0.78, blue: 0.35),
            intro: "Read long articles without sidebars, ads, or visual clutter using Safari Reader.",
            steps: [
                "Open any article in Safari.",
                "Click the Page Menu icon on the left edge of Safari's address bar and select Show Reader (or press Shift-Command-R).",
                "To enable automatically for a site, open Safari > Settings > Websites > Reader.",
                "Use kicktheAD's Block Custom Webfonts and Hide Article Comments for an even lighter web experience."
            ]
        )
    ]

    private let setupGuide = SupportGuide(
        title: "Setup Tutorial",
        symbolName: "list.clipboard.fill",
        color: Color(red: 0.52, green: 0.54, blue: 0.58),
        intro: "Activate kicktheAD in Safari in less than a minute.",
        steps: [
            "Open Safari and choose Safari > Settings (Command-,).",
            "Select the Extensions tab and check the box next to kicktheAD Extension.",
            "Click 'Always Allow on Every Website…' so declarative blocking and cosmetic hiding work on all tabs.",
            "Return to kicktheAD and toggle on your preferred protections in General and Regional.",
            "Use the kicktheAD icon in Safari's toolbar anytime to pause or block the current website."
        ]
    )

    var body: some View {
        SettingsPageScroll {
            SettingsCard("Safari Guides") {
                ForEach(Array(safariGuides.enumerated()), id: \.element.id) { index, guide in
                    NavigationSettingRow(
                        title: guide.title,
                        color: guide.color,
                        symbolName: guide.symbolName,
                        showDivider: index < safariGuides.count - 1
                    ) {
                        selectedGuide = guide
                    }
                }
            }

            SettingsCard("Help") {
                NavigationSettingRow(
                    title: "Setup Tutorial",
                    color: Color(red: 0.52, green: 0.54, blue: 0.58),
                    symbolName: "list.clipboard.fill",
                    showDivider: true
                ) {
                    selectedGuide = setupGuide
                }

                NavigationSettingRow(
                    title: "Troubleshooting",
                    color: Color(red: 0.48, green: 0.50, blue: 0.55),
                    symbolName: "wrench.and.screwdriver.fill",
                    showDivider: true
                ) {
                    Task { await store.refreshExtensionStatus() }
                    isShowingTroubleshooting = true
                }

                NavigationSettingRow(
                    title: "Open Safari Extension Settings",
                    color: Color(red: 0.44, green: 0.48, blue: 0.55),
                    symbolName: "safari.fill",
                    showDivider: false
                ) {
                    store.openSafariExtensionSettings()
                }
            }

            SettingsCard("Support") {
                NavigationSettingRow(
                    title: "Report Website",
                    color: Color(red: 0.18, green: 0.78, blue: 0.35),
                    symbolName: "flag.fill",
                    showDivider: true
                ) {
                    isShowingReportSheet = true
                }

                NavigationSettingRow(
                    title: "Rule Diagnostics",
                    color: Color(red: 0.14, green: 0.56, blue: 0.98),
                    symbolName: "chart.bar.fill",
                    showDivider: true
                ) {
                    Task { await store.refreshExtensionStatus() }
                    isShowingTroubleshooting = true
                }

                NavigationSettingRow(
                    title: "Reset All Settings",
                    color: Color(red: 0.96, green: 0.58, blue: 0.16),
                    symbolName: "arrow.counterclockwise",
                    showDivider: false
                ) {
                    isShowingResetConfirm = true
                }
            }
        }
        .sheet(item: $selectedGuide) { guide in
            GuideDetailSheet(guide: guide) {
                store.openSafariExtensionSettings()
            }
        }
        .sheet(isPresented: $isShowingTroubleshooting) {
            TroubleshootingSheet(store: store)
        }
        .sheet(isPresented: $isShowingReportSheet) {
            ReportWebsiteSheet(store: store)
        }
        .alert("Reset All Settings?", isPresented: $isShowingResetConfirm) {
            Button("Cancel", role: .cancel) {}
            Button("Reset", role: .destructive) {
                store.resetToDefaults()
            }
        } message: {
            Text("This will restore default protection toggles and clear all regional selections and custom website rules.")
        }
    }
}

// MARK: - Guide Detail Sheet

private struct GuideDetailSheet: View {
    @Environment(\.dismiss) private var dismiss
    let guide: SupportGuide
    let openSafariAction: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(spacing: 12) {
                IconBadge(color: guide.color, symbolName: guide.symbolName, size: 36)
                Text(guide.title)
                    .font(.system(size: 18, weight: .semibold))
                Spacer()
            }

            Text(guide.intro)
                .font(.system(size: 13))
                .foregroundStyle(.secondary)

            VStack(alignment: .leading, spacing: 12) {
                ForEach(Array(guide.steps.enumerated()), id: \.offset) { index, step in
                    HStack(alignment: .top, spacing: 10) {
                        Text("\(index + 1)")
                            .font(.system(size: 11.5, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(width: 22, height: 22)
                            .background(Circle().fill(guide.color))

                        Text(step)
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
                Button("Open Safari Settings") {
                    openSafariAction()
                }
                Spacer()
                Button("Done") { dismiss() }
                    .buttonStyle(.borderedProminent)
                    .tint(KickTheme.brandRed)
                    .keyboardShortcut(.defaultAction)
            }
        }
        .padding(22)
        .frame(width: 460)
    }
}

// MARK: - Troubleshooting & Rule Diagnostics Sheet

private struct TroubleshootingSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Bindable var store: AdBlockStore

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("Troubleshooting & Diagnostics")
                    .font(.system(size: 17, weight: .semibold))
                Spacer()
                Button("Done") { dismiss() }
                    .keyboardShortcut(.defaultAction)
            }

            VStack(alignment: .leading, spacing: 10) {
                diagnosticRow("Safari Extension", value: store.isExtensionEnabled ? "Enabled" : "Disabled", ok: store.isExtensionEnabled)
                diagnosticRow("Master Protection", value: store.config.masterEnabled ? "Active" : "Paused", ok: store.config.masterEnabled)
                diagnosticRow("Active Network Rules", value: "\(store.stats.totalNetworkRules)", ok: true)
                diagnosticRow("Active CSS Selectors", value: "\(store.stats.totalCSSSelectors)", ok: true)
                diagnosticRow("Enabled Categories", value: "\(store.enabledCategoryCount)", ok: true)
                diagnosticRow("Custom Website Rules", value: "\(store.config.customRules.count)", ok: true)
                diagnosticRow(
                    "Last Filter Update",
                    value: store.stats.lastUpdated.map { $0.formatted(date: .abbreviated, time: .shortened) } ?? "Built-in rules",
                    ok: true
                )
            }
            .padding(14)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Color.primary.opacity(0.05))
            )

            if !store.stats.categoryCounts.isEmpty {
                Text("Rules by Category")
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundStyle(.secondary)

                ScrollView {
                    VStack(spacing: 6) {
                        ForEach(store.stats.categoryCounts.sorted(by: { $0.key < $1.key }), id: \.key) { key, count in
                            HStack {
                                Text(key)
                                    .font(.system(size: 12.5))
                                Spacer()
                                Text("\(count)")
                                    .font(.system(size: 12.5, design: .monospaced))
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }
                .frame(maxHeight: 150)
                .padding(12)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(Color.primary.opacity(0.05))
                )
            }

            HStack {
                Button("Open Safari Settings") {
                    store.openSafariExtensionSettings()
                }
                Spacer()
                Button("Update Filters Now") {
                    Task { await store.updateFiltersNow() }
                }
                .disabled(store.isUpdatingFilters)
            }
        }
        .padding(22)
        .frame(width: 460)
    }

    private func diagnosticRow(_ label: String, value: String, ok: Bool) -> some View {
        HStack {
            Text(label)
                .font(.system(size: 13))
            Spacer()
            Text(value)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(ok ? Color.primary : KickTheme.brandRed)
        }
    }
}

// MARK: - Report Website Sheet

private struct ReportWebsiteSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Bindable var store: AdBlockStore

    @State private var website = ""
    @State private var issueType = "Ads still visible"
    @State private var notes = ""
    @State private var copied = false

    private let issueTypes = [
        "Ads still visible",
        "Website layout broken",
        "Anti-adblock popup shown",
        "Cookie banner still visible"
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("Report Website")
                    .font(.system(size: 17, weight: .semibold))
                Spacer()
                Button("Close") { dismiss() }
                    .keyboardShortcut(.cancelAction)
            }

            Text("Generate a clean diagnostic report for a misbehaving site, or quickly pause blocking for it.")
                .font(.system(size: 12.5))
                .foregroundStyle(.secondary)

            TextField("example.com", text: $website)
                .textFieldStyle(.roundedBorder)

            Picker("Issue", selection: $issueType) {
                ForEach(issueTypes, id: \.self) { type in
                    Text(type).tag(type)
                }
            }

            TextEditor(text: $notes)
                .font(.system(size: 12.5))
                .frame(height: 80)
                .padding(6)
                .background(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(Color.primary.opacity(0.05))
                )

            HStack {
                if CustomSiteRule.isValidDomain(website) {
                    Button("Pause This Site") {
                        store.upsertCustomRule(CustomSiteRule(domain: website, mode: .paused))
                        dismiss()
                    }
                }
                Spacer()
                Button(copied ? "Copied!" : "Copy Diagnostic Report") {
                    let report = """
                    kicktheAD Website Report
                    Version: \(store.appVersionString)
                    Website: \(website.isEmpty ? "(unspecified)" : website)
                    Issue: \(issueType)
                    Enabled Categories: \(store.config.enabledOptions.sorted().joined(separator: ", "))
                    Regional Filters: \(store.config.enabledLanguageIDs.sorted().joined(separator: ", "))
                    Notes: \(notes.isEmpty ? "None" : notes)
                    """
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(report, forType: .string)
                    copied = true
                }
                .buttonStyle(.borderedProminent)
                .tint(KickTheme.brandRed)
            }
        }
        .padding(22)
        .frame(width: 440)
    }
}
