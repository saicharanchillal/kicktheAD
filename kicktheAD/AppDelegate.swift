//
//  AppDelegate.swift
//  kicktheAD
//
//  Legacy AppKit delegate retained for compatibility; SwiftUI app entry lives in KickTheADApp.swift.
//

import Cocoa

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        return true
    }
}
