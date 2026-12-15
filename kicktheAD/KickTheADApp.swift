//
//  KickTheADApp.swift
//  kicktheAD
//
//  SwiftUI application entry point for the kicktheAD macOS app.
//

import SwiftUI

@main
struct KickTheADApp: App {
    @State private var store = AdBlockStore()

    var body: some Scene {
        WindowGroup("kicktheAD") {
            ContentView(store: store)
                .frame(minWidth: 860, minHeight: 580)
        }
        .defaultSize(width: 1060, height: 720)
        .windowToolbarStyle(.unified)
        .commands {
            CommandGroup(after: .appSettings) {
                Button(store.config.masterEnabled ? "Pause Ad Blocking" : "Resume Ad Blocking") {
                    store.toggleMaster()
                }
                .keyboardShortcut("p", modifiers: [.command, .shift])

                Button("Update Filter Lists") {
                    Task { await store.updateFiltersNow() }
                }
                .keyboardShortcut("r", modifiers: [.command, .shift])

                Divider()

                Button("Open Safari Extension Settings") {
                    store.openSafariExtensionSettings()
                }
            }
        }
    }
}
