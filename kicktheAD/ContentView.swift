//
//  ContentView.swift
//  kicktheAD
//
//  Main NavigationSplitView shell matching the sidebar layout with Liquid Glass toolbar.
//

import SwiftUI

struct ContentView: View {
    @Bindable var store: AdBlockStore

    @State private var selectedSection: AppSection = .general
    @State private var searchText: String = ""
    @State private var isShowingAddCustomRule = false
    @State private var isShowingVersionPopover = false
    @State private var columnVisibility: NavigationSplitViewVisibility = .all

    var body: some View {
        NavigationSplitView(columnVisibility: $columnVisibility) {
            sidebarContent
                .navigationSplitViewColumnWidth(min: 200, ideal: 220, max: 260)
        } detail: {
            detailContent
                .navigationTitle(selectedSection.rawValue)
                .toolbar {
                    detailToolbar
                }
        }
        .preferredColorScheme(store.config.appearanceMode.colorScheme)
        .onChange(of: selectedSection) { _, _ in
            searchText = ""
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            store.reloadFromSharedStore()
            Task {
                await store.refreshExtensionStatus()
            }
        }
    }

    // MARK: - Sidebar

    private var sidebarContent: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Brand header
            HStack(spacing: 2) {
                Text("kickthe")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(.primary)
                Text("AD")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(KickTheme.brandRed)
            }
            .padding(.horizontal, 18)
            .padding(.top, 14)
            .padding(.bottom, 16)

            // Navigation items
            VStack(spacing: 4) {
                ForEach(AppSection.allCases) { section in
                    SidebarRow(
                        section: section,
                        isSelected: selectedSection == section
                    ) {
                        selectedSection = section
                    }
                }
            }
            .padding(.horizontal, 10)

            Spacer()

            // Footer version & info button
            HStack {
                Text(store.appVersionString)
                    .font(.system(size: 11.5))
                    .foregroundStyle(.secondary)

                Spacer()

                Button {
                    Task { await store.refreshExtensionStatus() }
                    isShowingVersionPopover.toggle()
                } label: {
                    Image(systemName: "info.circle")
                        .font(.system(size: 13))
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
                .help("App and Extension Status")
                .popover(isPresented: $isShowingVersionPopover, arrowEdge: .top) {
                    StatusPopover(store: store)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
        }
    }

    // MARK: - Detail View

    @ViewBuilder
    private var detailContent: some View {
        switch selectedSection {
        case .general:
            GeneralView(store: store)
        case .regional:
            RegionalView(store: store, searchText: searchText)
        case .custom:
            CustomView(
                store: store,
                searchText: searchText,
                isShowingAddSheet: $isShowingAddCustomRule
            )
        case .support:
            SupportView(store: store)
        case .settings:
            SettingsView(store: store)
        }
    }

    // MARK: - Liquid Glass Toolbar

    @ToolbarContentBuilder
    private var detailToolbar: some ToolbarContent {
        switch selectedSection {
        case .general:
            ToolbarItem(placement: .primaryAction) {
                masterPowerButton
            }

        case .regional:
            ToolbarItem(placement: .primaryAction) {
                masterPowerButton
            }
            ToolbarSpacer(.fixed, placement: .primaryAction)
            ToolbarItem(placement: .primaryAction) {
                searchFieldToolbarItem(placeholder: "Search languages")
            }

        case .custom:
            ToolbarItem(placement: .primaryAction) {
                Button {
                    isShowingAddCustomRule = true
                } label: {
                    Image(systemName: "plus")
                }
                .help("Add website rule")
            }
            ToolbarSpacer(.fixed, placement: .primaryAction)
            ToolbarItem(placement: .primaryAction) {
                searchFieldToolbarItem(placeholder: "Search websites")
            }

        case .support:
            ToolbarItem(placement: .primaryAction) {
                Button {
                    store.openSafariExtensionSettings()
                } label: {
                    Image(systemName: "questionmark.square")
                }
                .help("Open Safari Extension Settings")
            }

        case .settings:
            ToolbarItemGroup(placement: .primaryAction) {
                Button {
                    store.openSafariExtensionSettings()
                } label: {
                    Image(systemName: "arrow.up.right.square")
                }
                .help("Open Safari Extension Settings")

                ShareLink(item: "kicktheAD — Fast, private ad and tracker blocker for Safari.") {
                    Image(systemName: "square.and.arrow.up")
                }
                .help("Share kicktheAD")
            }
        }
    }

    private var masterPowerButton: some View {
        Button {
            withAnimation(.easeInOut(duration: 0.18)) {
                store.toggleMaster()
            }
        } label: {
            Image(systemName: "power")
                .foregroundStyle(store.config.masterEnabled ? KickTheme.toggleGreen : .secondary)
        }
        .help(store.config.masterEnabled ? "Pause all ad blocking" : "Enable all ad blocking")
    }

    private func searchFieldToolbarItem(placeholder: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
            TextField(placeholder, text: $searchText)
                .textFieldStyle(.plain)
                .font(.system(size: 12.5))
                .frame(width: 150)
            if !searchText.isEmpty {
                Button {
                    searchText = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
    }
}

// MARK: - Sidebar Row

private struct SidebarRow: View {
    let section: AppSection
    let isSelected: Bool
    let action: () -> Void

    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Image(systemName: section.symbolName)
                    .font(.system(size: 14, weight: isSelected ? .semibold : .regular))
                    .foregroundStyle(isSelected ? .white : KickTheme.brandRed)
                    .frame(width: 20)

                Text(section.rawValue)
                    .font(.system(size: 13.5, weight: isSelected ? .semibold : .medium))
                    .foregroundStyle(isSelected ? .white : .primary)

                Spacer()
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(
                        isSelected
                            ? KickTheme.brandRed
                            : (isHovered ? Color.primary.opacity(0.06) : Color.clear)
                    )
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            isHovered = hovering
        }
    }
}

// MARK: - Status Popover

private struct StatusPopover: View {
    @Bindable var store: AdBlockStore

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 2) {
                Text("kickthe")
                    .font(.system(size: 14, weight: .bold))
                Text("AD")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(KickTheme.brandRed)
                Spacer()
                Text(store.appVersionString)
                    .font(.system(size: 11.5))
                    .foregroundStyle(.secondary)
            }

            Divider()

            statusLine("Protection", value: store.config.masterEnabled ? "Active" : "Paused", active: store.config.masterEnabled)
            statusLine("Safari Extension", value: store.isExtensionEnabled ? "Enabled" : "Disabled", active: store.isExtensionEnabled)
            statusLine("Network Rules", value: "\(store.stats.totalNetworkRules)", active: true)
            statusLine("CSS Selectors", value: "\(store.stats.totalCSSSelectors)", active: true)
            statusLine("Regional Lists", value: "\(store.config.enabledLanguageIDs.count + 1) active", active: true)

            Divider()

            Button("Open Safari Settings") {
                store.openSafariExtensionSettings()
            }
            .buttonStyle(.borderedProminent)
            .tint(KickTheme.brandRed)
            .controlSize(.small)
            .frame(maxWidth: .infinity)
        }
        .padding(14)
        .frame(width: 240)
    }

    private func statusLine(_ label: String, value: String, active: Bool) -> some View {
        HStack {
            Text(label)
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
            Spacer()
            Text(value)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(active ? .primary : KickTheme.brandRed)
        }
    }
}
