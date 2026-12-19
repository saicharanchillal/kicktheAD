//
//  SafariWebExtensionHandler.swift
//  kicktheAD Extension
//
//  Native messaging bridge between the kicktheAD macOS app (via App Group)
//  and the Safari Web Extension background script.
//

import Foundation
import SafariServices
import os.log

class SafariWebExtensionHandler: NSObject, NSExtensionRequestHandling {

    private static let appGroupID = "group.com.saicharan.kicktheAD"
    private static let configDefaultsKey = "kicktheAD_config_v1"
    private static let compiledDefaultsKey = "kicktheAD_compiled_payload_v1"
    private static let compiledPayloadFilename = "kicktheAD_compiled.json"
    private static let logger = Logger(subsystem: "com.saicharan.kicktheAD.Extension", category: "NativeMessaging")

    func beginRequest(with context: NSExtensionContext) {
        let request = context.inputItems.first as? NSExtensionItem
        let rawMessage: Any?
        if #available(iOS 15.0, macOS 11.0, *) {
            rawMessage = request?.userInfo?[SFExtensionMessageKey]
        } else {
            rawMessage = request?.userInfo?["message"]
        }

        let payload = rawMessage as? [String: Any] ?? [:]
        let action = payload["action"] as? String ?? "getConfig"

        Self.logger.debug("Received native message action: \(action, privacy: .public)")

        let responseDict: [String: Any]
        switch action {
        case "getConfig":
            responseDict = readCompiledPayload()
        case "setMasterEnabled":
            let enabled = payload["enabled"] as? Bool ?? true
            updateMasterEnabled(enabled)
            responseDict = ["ok": true, "masterEnabled": enabled]
        case "setSiteRule":
            let domain = (payload["domain"] as? String ?? "").lowercased()
            let mode = payload["mode"] as? String ?? "clear"
            updateSiteRule(domain: domain, mode: mode)
            responseDict = ["ok": true, "domain": domain, "mode": mode]
        case "ping":
            responseDict = ["ok": true, "appGroupAvailable": sharedContainerURL != nil]
        default:
            responseDict = ["ok": false, "error": "Unknown action: \(action)"]
        }

        let response = NSExtensionItem()
        if #available(iOS 15.0, macOS 11.0, *) {
            response.userInfo = [SFExtensionMessageKey: responseDict]
        } else {
            response.userInfo = ["message": responseDict]
        }
        context.completeRequest(returningItems: [response], completionHandler: nil)
    }

    // MARK: - App Group Storage

    private var userDefaults: UserDefaults {
        UserDefaults(suiteName: Self.appGroupID) ?? .standard
    }

    private var sharedContainerURL: URL? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: Self.appGroupID)
    }

    private func readCompiledPayload() -> [String: Any] {
        // Prefer compiled file written by the macOS app
        if let url = sharedContainerURL?.appendingPathComponent(Self.compiledPayloadFilename),
           let data = try? Data(contentsOf: url),
           let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
            return ["ok": true, "payload": json]
        }

        // Fallback to UserDefaults copy
        if let data = userDefaults.data(forKey: Self.compiledDefaultsKey),
           let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
            return ["ok": true, "payload": json]
        }

        // Default lightweight fallback when app hasn't been opened yet
        return [
            "ok": true,
            "payload": defaultFallbackPayload()
        ]
    }

    private func updateMasterEnabled(_ enabled: Bool) {
        var config = loadRawConfig()
        config["masterEnabled"] = enabled
        config["configVersion"] = (config["configVersion"] as? Int ?? 1) + 1
        saveRawConfig(config)
        updateCompiledFlag(key: "masterEnabled", value: enabled)
    }

    private func updateSiteRule(domain: String, mode: String) {
        let normalized = normalizeDomain(domain)
        guard !normalized.isEmpty else { return }

        var config = loadRawConfig()
        var customRules = config["customRules"] as? [[String: Any]] ?? []
        customRules.removeAll { (($0["domain"] as? String) ?? "").lowercased() == normalized }

        if mode == "paused" || mode == "blocked" {
            let newRule: [String: Any] = [
                "id": UUID().uuidString,
                "domain": normalized,
                "mode": mode,
                "customCSS": "",
                "blockImages": false,
                "blockJavaScript": false,
                "blockFonts": false,
                "updatedAt": Date().timeIntervalSinceReferenceDate
            ]
            customRules.append(newRule)
        }

        customRules.sort {
            (($0["domain"] as? String) ?? "") < (($1["domain"] as? String) ?? "")
        }
        config["customRules"] = customRules
        config["configVersion"] = (config["configVersion"] as? Int ?? 1) + 1
        saveRawConfig(config)

        // Immediately reflect paused/blocked domains in compiled payload and DNR rules so Safari applies changes right away
        if var payload = (readCompiledPayload()["payload"] as? [String: Any]) {
            var paused = Set(payload["pausedDomains"] as? [String] ?? [])
            var blocked = Set(payload["blockedDomains"] as? [String] ?? [])
            paused.remove(normalized)
            blocked.remove(normalized)
            if mode == "paused" { paused.insert(normalized) }
            if mode == "blocked" { blocked.insert(normalized) }
            payload["pausedDomains"] = Array(paused).sorted()
            payload["blockedDomains"] = Array(blocked).sorted()

            if var siteCSS = payload["customSiteCSS"] as? [[String: Any]] {
                siteCSS.removeAll { (($0["domain"] as? String) ?? "").lowercased() == normalized }
                payload["customSiteCSS"] = siteCSS
            }

            if var rules = payload["rules"] as? [[String: Any]] {
                let targetFilter = "||\(normalized)^"
                rules.removeAll { rule in
                    let priority = rule["priority"] as? Int ?? 0
                    let condition = rule["condition"] as? [String: Any]
                    let urlFilter = (condition?["urlFilter"] as? String ?? "").lowercased()
                    let initiators = (condition?["initiatorDomains"] as? [String] ?? []).map { $0.lowercased() }
                    if (priority == 1000 || priority == 900) && urlFilter == targetFilter {
                        return true
                    }
                    if priority == 800 && initiators == [normalized] {
                        return true
                    }
                    return false
                }

                let maxExistingID = rules.compactMap { $0["id"] as? Int }.max() ?? 0
                let newRuleID = max(maxExistingID + 1, 1)
                if mode == "paused" {
                    rules.insert([
                        "id": newRuleID,
                        "priority": 1000,
                        "action": ["type": "allowAllRequests"],
                        "condition": [
                            "urlFilter": targetFilter,
                            "resourceTypes": ["main_frame"]
                        ]
                    ], at: 0)
                } else if mode == "blocked" {
                    rules.insert([
                        "id": newRuleID,
                        "priority": 900,
                        "action": ["type": "block"],
                        "condition": [
                            "urlFilter": targetFilter,
                            "resourceTypes": ["main_frame", "sub_frame", "xmlhttprequest", "script", "image"]
                        ]
                    ], at: 0)
                }
                payload["rules"] = rules
            }

            payload["version"] = (payload["version"] as? Int ?? 1) + 1
            saveCompiledPayload(payload)
        }
    }

    private func loadRawConfig() -> [String: Any] {
        guard let data = userDefaults.data(forKey: Self.configDefaultsKey),
              let dict = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return [
                "masterEnabled": true,
                "enabledOptions": ["blockAds"],
                "enabledLanguageIDs": [],
                "customRules": [],
                "appearanceMode": "dark",
                "regionalBannerDismissed": false,
                "showBadgeCount": true,
                "reloadTabsOnChange": false,
                "configVersion": 1
            ]
        }
        return dict
    }

    private func saveRawConfig(_ config: [String: Any]) {
        if let data = try? JSONSerialization.data(withJSONObject: config) {
            userDefaults.set(data, forKey: Self.configDefaultsKey)
            userDefaults.synchronize()
        }
    }

    private func updateCompiledFlag(key: String, value: Any) {
        guard var payload = (readCompiledPayload()["payload"] as? [String: Any]) else { return }
        payload[key] = value
        payload["version"] = (payload["version"] as? Int ?? 1) + 1
        saveCompiledPayload(payload)
    }

    private func saveCompiledPayload(_ payload: [String: Any]) {
        guard let data = try? JSONSerialization.data(withJSONObject: payload) else { return }
        if let url = sharedContainerURL?.appendingPathComponent(Self.compiledPayloadFilename) {
            try? data.write(to: url, options: .atomic)
        }
        userDefaults.set(data, forKey: Self.compiledDefaultsKey)
        userDefaults.synchronize()
    }

    private func normalizeDomain(_ raw: String) -> String {
        var value = raw.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if value.hasPrefix("https://") { value.removeFirst(8) }
        if value.hasPrefix("http://") { value.removeFirst(7) }
        if value.hasPrefix("www.") { value.removeFirst(4) }
        if let slash = value.firstIndex(of: "/") { value = String(value[..<slash]) }
        if let colon = value.firstIndex(of: ":") { value = String(value[..<colon]) }
        return value.trimmingCharacters(in: CharacterSet(charactersIn: "."))
    }

    private func defaultFallbackPayload() -> [String: Any] {
        return [
            "version": 1,
            "masterEnabled": true,
            "blockAds": true,
            "bypassAntiAdblock": false,
            "hideCookiePrompts": false,
            "hidePopups": false,
            "showBadgeCount": true,
            "reloadTabsOnChange": false,
            "pausedDomains": [],
            "blockedDomains": [],
            "customSiteCSS": [],
            "globalCSS": "ins.adsbygoogle, .adsbygoogle, [id^=\"google_ads_\"], [id^=\"div-gpt-ad\"] { display: none !important; }\n#player-ads, #masthead-ad, ytd-ad-slot-renderer, ytd-companion-slot-renderer, ytd-action-companion-ad-renderer, ytd-in-feed-ad-layout-renderer, ytd-promoted-sparkles-web-renderer, ytd-promoted-video-renderer, ytd-display-ad-renderer, .ytp-ad-overlay-container, .ytp-ad-text-overlay, .ytp-ad-image-overlay, .ytp-ad-player-overlay-layout__player-card-container { display: none !important; }",
            "rules": [
                [
                    "id": 1,
                    "priority": 100,
                    "action": ["type": "block"],
                    "condition": ["urlFilter": "||doubleclick.net^", "domainType": "thirdParty"]
                ],
                [
                    "id": 2,
                    "priority": 100,
                    "action": ["type": "block"],
                    "condition": ["urlFilter": "||googlesyndication.com^", "domainType": "thirdParty"]
                ],
                [
                    "id": 3,
                    "priority": 100,
                    "action": ["type": "block"],
                    "condition": ["urlFilter": "||googleadservices.com^", "domainType": "thirdParty"]
                ],
                [
                    "id": 4,
                    "priority": 100,
                    "action": ["type": "block"],
                    "condition": ["urlFilter": "||adnxs.com^", "domainType": "thirdParty"]
                ],
                [
                    "id": 5,
                    "priority": 100,
                    "action": ["type": "block"],
                    "condition": ["urlFilter": "||taboola.com^", "domainType": "thirdParty"]
                ],
                [
                    "id": 6,
                    "priority": 100,
                    "action": ["type": "block"],
                    "condition": ["urlFilter": "||outbrain.com^", "domainType": "thirdParty"]
                ],
                [
                    "id": 7,
                    "priority": 120,
                    "action": ["type": "block"],
                    "condition": ["urlFilter": "||youtube.com/pagead/"]
                ],
                [
                    "id": 8,
                    "priority": 120,
                    "action": ["type": "block"],
                    "condition": ["urlFilter": "||youtube.com/api/stats/ads"]
                ],
                [
                    "id": 9,
                    "priority": 120,
                    "action": ["type": "block"],
                    "condition": ["urlFilter": "||youtube.com/ptracking"]
                ],
                [
                    "id": 10,
                    "priority": 120,
                    "action": ["type": "block"],
                    "condition": ["urlFilter": "||youtube.com/youtubei/v1/player/ad_break"]
                ],
                [
                    "id": 11,
                    "priority": 100,
                    "action": ["type": "block"],
                    "condition": ["urlFilter": "||ad-maven.com^", "domainType": "thirdParty"]
                ],
                [
                    "id": 12,
                    "priority": 100,
                    "action": ["type": "block"],
                    "condition": ["urlFilter": "||popads.net^", "domainType": "thirdParty"]
                ],
                [
                    "id": 13,
                    "priority": 100,
                    "action": ["type": "block"],
                    "condition": ["urlFilter": "||propellerads.com^", "domainType": "thirdParty"]
                ],
                [
                    "id": 14,
                    "priority": 100,
                    "action": ["type": "block"],
                    "condition": ["urlFilter": "||adsterra.com^", "domainType": "thirdParty"]
                ],
                [
                    "id": 15,
                    "priority": 90,
                    "action": ["type": "block"],
                    "condition": ["urlFilter": "?lzcod="]
                ],
                [
                    "id": 16,
                    "priority": 100,
                    "action": ["type": "block"],
                    "condition": ["urlFilter": "||wingsmob.com^", "domainType": "thirdParty"]
                ],
                [
                    "id": 17,
                    "priority": 100,
                    "action": ["type": "block"],
                    "condition": ["urlFilter": "||grop.net^", "domainType": "thirdParty"]
                ]
            ],
            "stats": [
                "totalNetworkRules": 17,
                "totalCSSSelectors": 17
            ]
        ]
    }
}
