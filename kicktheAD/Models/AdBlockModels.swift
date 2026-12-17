//
//  AdBlockModels.swift
//  kicktheAD
//
//  Shared configuration models for the macOS app and Safari Web Extension.
//

import Foundation
import SwiftUI

// MARK: - App Group Constants

enum SharedConstants {
    static let appGroupID = "group.com.saicharan.kicktheAD"
    static let extensionBundleID = "com.saicharan.kicktheAD.kicktheAD.Extension"
    static let configDefaultsKey = "kicktheAD_config_v1"
    static let compiledPayloadFilename = "kicktheAD_compiled.json"
    static let remoteCacheFilename = "kicktheAD_remote_rules.json"
    static let statsDefaultsKey = "kicktheAD_stats_v1"
}

// MARK: - Navigation & Appearance

enum AppSection: String, CaseIterable, Identifiable, Hashable {
    case general = "General"
    case regional = "Regional"
    case custom = "Custom"
    case support = "Support"
    case settings = "Settings"

    var id: String { rawValue }

    var symbolName: String {
        switch self {
        case .general: return "xmark.circle"
        case .regional: return "xmark.square"
        case .custom: return "checkmark.circle"
        case .support: return "questionmark.diamond"
        case .settings: return "ellipsis.circle"
        }
    }
}

enum AppearanceMode: String, CaseIterable, Identifiable, Codable, Sendable {
    case system
    case dark
    case light

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .system: return "System"
        case .dark: return "Dark"
        case .light: return "Light"
        }
    }

    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .dark: return .dark
        case .light: return .light
        }
    }
}

// MARK: - General Filter Options

enum GeneralOptionGroup: String, CaseIterable, Identifiable {
    case global = "Global Settings"
    case recommended = "Recommended Settings"
    case other = "Other Settings"

    var id: String { rawValue }
}

enum GeneralOption: String, CaseIterable, Identifiable, Codable, Sendable {
    // Global
    case backgroundUpdates

    // Recommended
    case blockAds
    case bypassAntiAdblock
    case safeBrowsing
    case stopTrackingScripts

    // Other
    case blockAdultSites
    case hideCookiePrompts
    case hidePopups
    case hideAppBanners
    case hideAnnoyances
    case hideArticleComments
    case blockSocialButtons
    case blockCustomWebfonts
    case blockMining
    case dontLoadImages
    case blockJavaScript
    case forceHTTPS

    var id: String { rawValue }

    var group: GeneralOptionGroup {
        switch self {
        case .backgroundUpdates:
            return .global
        case .blockAds, .bypassAntiAdblock, .safeBrowsing, .stopTrackingScripts:
            return .recommended
        case .blockAdultSites, .hideCookiePrompts, .hidePopups, .hideAppBanners,
             .hideAnnoyances, .hideArticleComments, .blockSocialButtons,
             .blockCustomWebfonts, .blockMining, .dontLoadImages,
             .blockJavaScript, .forceHTTPS:
            return .other
        }
    }

    var title: String {
        switch self {
        case .backgroundUpdates: return "Background Updates"
        case .blockAds: return "Block Ads"
        case .bypassAntiAdblock: return "Bypass Anti-Adblock"
        case .safeBrowsing: return "Safe Browsing"
        case .stopTrackingScripts: return "Stop Tracking Scripts"
        case .blockAdultSites: return "Block Adult Sites"
        case .hideCookiePrompts: return "Hide Cookie Prompts"
        case .hidePopups: return "Hide Popups"
        case .hideAppBanners: return "Hide App Banners"
        case .hideAnnoyances: return "Hide Annoyances"
        case .hideArticleComments: return "Hide Article Comments"
        case .blockSocialButtons: return "Block Social Buttons"
        case .blockCustomWebfonts: return "Block Custom Webfonts"
        case .blockMining: return "Block Mining"
        case .dontLoadImages: return "Don't Load Images"
        case .blockJavaScript: return "Block JavaScript"
        case .forceHTTPS: return "Force HTTPS"
        }
    }

    var subtitle: String {
        switch self {
        case .backgroundUpdates: return "Update filters automatically"
        case .blockAds: return "4x faster loading, 60% less data"
        case .bypassAntiAdblock: return "Bypass ad blocker detection (experimental)"
        case .safeBrowsing: return "Block known malware websites"
        case .stopTrackingScripts: return "Block known tracking scripts"
        case .blockAdultSites: return "Block known adult websites"
        case .hideCookiePrompts: return "Hide cookie consent banners"
        case .hidePopups: return "Hide newsletter and promotional popups"
        case .hideAppBanners: return "Hide app install prompts"
        case .hideAnnoyances: return "Hide distracting page elements"
        case .hideArticleComments: return "Hide comment sections"
        case .blockSocialButtons: return "Block social media tracking"
        case .blockCustomWebfonts: return "Skip custom font downloads"
        case .blockMining: return "Block cryptocurrency mining scripts"
        case .dontLoadImages: return "Save data by blocking images"
        case .blockJavaScript: return "Prevent websites from running JavaScript"
        case .forceHTTPS: return "Upgrade HTTP connections to HTTPS (may break some websites)"
        }
    }

    var symbolName: String {
        switch self {
        case .backgroundUpdates: return "arrow.triangle.2.circlepath"
        case .blockAds: return "nosign"
        case .bypassAntiAdblock: return "exclamationmark.square.fill"
        case .safeBrowsing: return "ladybug.fill"
        case .stopTrackingScripts: return "eye.fill"
        case .blockAdultSites: return "18.circle.fill"
        case .hideCookiePrompts: return "rectangle.bottomhalf.inset.filled"
        case .hidePopups: return "macwindow.on.rectangle"
        case .hideAppBanners: return "arrow.down.app.fill"
        case .hideAnnoyances: return "ellipsis.message.fill"
        case .hideArticleComments: return "text.bubble.fill"
        case .blockSocialButtons: return "person.2.wave.2.fill"
        case .blockCustomWebfonts: return "textformat"
        case .blockMining: return "hammer.fill"
        case .dontLoadImages: return "photo.fill"
        case .blockJavaScript: return "chevron.left.forwardslash.chevron.right"
        case .forceHTTPS: return "lock.fill"
        }
    }

    var badgeColor: Color {
        switch self {
        case .backgroundUpdates: return Color(red: 0.36, green: 0.44, blue: 0.98)
        case .blockAds: return Color(red: 0.98, green: 0.20, blue: 0.22)
        case .bypassAntiAdblock: return Color(red: 0.96, green: 0.61, blue: 0.14)
        case .safeBrowsing: return Color(red: 0.14, green: 0.56, blue: 0.98)
        case .stopTrackingScripts: return Color(red: 0.11, green: 0.68, blue: 0.96)
        case .blockAdultSites: return Color(red: 0.95, green: 0.18, blue: 0.20)
        case .hideCookiePrompts: return Color(red: 0.92, green: 0.26, blue: 0.42)
        case .hidePopups: return Color(red: 0.96, green: 0.58, blue: 0.20)
        case .hideAppBanners: return Color(red: 0.36, green: 0.48, blue: 0.95)
        case .hideAnnoyances: return Color(red: 0.18, green: 0.78, blue: 0.35)
        case .hideArticleComments: return Color(red: 0.22, green: 0.58, blue: 0.98)
        case .blockSocialButtons: return Color(red: 0.14, green: 0.68, blue: 0.96)
        case .blockCustomWebfonts: return Color(red: 0.22, green: 0.78, blue: 0.35)
        case .blockMining: return Color(red: 0.95, green: 0.55, blue: 0.16)
        case .dontLoadImages: return Color(red: 0.58, green: 0.59, blue: 0.62)
        case .blockJavaScript: return Color(red: 0.52, green: 0.53, blue: 0.56)
        case .forceHTTPS: return Color(red: 0.55, green: 0.56, blue: 0.59)
        }
    }

    var badgeText: String? {
        switch self {
        case .blockCustomWebfonts: return "Aa"
        case .blockAdultSites: return "18"
        case .blockJavaScript: return ">_"
        default: return nil
        }
    }

    static var defaultEnabled: Set<GeneralOption> {
        [.blockAds]
    }
}

// MARK: - Regional Language Filters

struct RegionalLanguage: Identifiable, Hashable, Codable, Sendable {
    let id: String
    let name: String
    let flag: String
    let isAlwaysIncluded: Bool
    let remoteListURL: String?

    static let all: [RegionalLanguage] = [
        RegionalLanguage(id: "en", name: "English", flag: "🇺🇸", isAlwaysIncluded: true, remoteListURL: "https://easylist.to/easylist/easylist.txt"),
        RegionalLanguage(id: "ar", name: "Arabic", flag: "🇸🇦", isAlwaysIncluded: false, remoteListURL: "https://easylist-downloads.adblockplus.org/Liste_AR.txt"),
        RegionalLanguage(id: "bg", name: "Bulgarian", flag: "🇧🇬", isAlwaysIncluded: false, remoteListURL: "https://stanev.org/abp/adblock_bg.txt"),
        RegionalLanguage(id: "zh", name: "Chinese", flag: "🇨🇳", isAlwaysIncluded: false, remoteListURL: "https://easylist-downloads.adblockplus.org/easylistchina.txt"),
        RegionalLanguage(id: "cs", name: "Czech and Slovak", flag: "🇨🇿", isAlwaysIncluded: false, remoteListURL: "https://raw.githubusercontent.com/tomasko126/easylistczechandslovak/master/filters.txt"),
        RegionalLanguage(id: "da", name: "Danish", flag: "🇩🇰", isAlwaysIncluded: false, remoteListURL: nil),
        RegionalLanguage(id: "nl", name: "Dutch", flag: "🇳🇱", isAlwaysIncluded: false, remoteListURL: "https://easylist-downloads.adblockplus.org/easylistdutch.txt"),
        RegionalLanguage(id: "et", name: "Estonian", flag: "🇪🇪", isAlwaysIncluded: false, remoteListURL: "https://adblock.ee/list.php"),
        RegionalLanguage(id: "fi", name: "Finnish", flag: "🇫🇮", isAlwaysIncluded: false, remoteListURL: "https://raw.githubusercontent.com/finnish-easylist-addition/finnish-easylist-addition/master/Finland_adb.txt"),
        RegionalLanguage(id: "fr", name: "French", flag: "🇫🇷", isAlwaysIncluded: false, remoteListURL: "https://easylist-downloads.adblockplus.org/liste_fr.txt"),
        RegionalLanguage(id: "de", name: "German", flag: "🇩🇪", isAlwaysIncluded: false, remoteListURL: "https://easylist-downloads.adblockplus.org/easylistgermany.txt"),
        RegionalLanguage(id: "el", name: "Greek", flag: "🇬🇷", isAlwaysIncluded: false, remoteListURL: nil),
        RegionalLanguage(id: "he", name: "Hebrew", flag: "🇮🇱", isAlwaysIncluded: false, remoteListURL: "https://raw.githubusercontent.com/easylist/EasyListHebrew/master/EasyListHebrew.txt"),
        RegionalLanguage(id: "hu", name: "Hungarian", flag: "🇭🇺", isAlwaysIncluded: false, remoteListURL: "https://raw.githubusercontent.com/hufilter/hufilter/master/hufilter.txt"),
        RegionalLanguage(id: "is", name: "Icelandic", flag: "🇮🇸", isAlwaysIncluded: false, remoteListURL: nil),
        RegionalLanguage(id: "id", name: "Indonesian", flag: "🇮🇩", isAlwaysIncluded: false, remoteListURL: "https://raw.githubusercontent.com/ABPindo/indonesianadblockrules/master/subscriptions/abpindo.txt"),
        RegionalLanguage(id: "it", name: "Italian", flag: "🇮🇹", isAlwaysIncluded: false, remoteListURL: "https://easylist-downloads.adblockplus.org/easylistitaly.txt"),
        RegionalLanguage(id: "ja", name: "Japanese", flag: "🇯🇵", isAlwaysIncluded: false, remoteListURL: "https://raw.githubusercontent.com/tofukko/filter/master/Adblock_Plus_list.txt"),
        RegionalLanguage(id: "ko", name: "Korean", flag: "🇰🇷", isAlwaysIncluded: false, remoteListURL: "https://raw.githubusercontent.com/List-KR/List-KR/master/filter.txt"),
        RegionalLanguage(id: "lv", name: "Latvian", flag: "🇱🇻", isAlwaysIncluded: false, remoteListURL: "https://raw.githubusercontent.com/Latvian-List/adblock-latvian/master/lists/latvian-list.txt"),
        RegionalLanguage(id: "lt", name: "Lithuanian", flag: "🇱🇹", isAlwaysIncluded: false, remoteListURL: "https://raw.githubusercontent.com/EasyList-Lithuania/easylist_lithuania/master/easylistlithuania.txt"),
        RegionalLanguage(id: "no", name: "Norwegian", flag: "🇳🇴", isAlwaysIncluded: false, remoteListURL: nil),
        RegionalLanguage(id: "fa", name: "Persian", flag: "🇮🇷", isAlwaysIncluded: false, remoteListURL: nil),
        RegionalLanguage(id: "pl", name: "Polish", flag: "🇵🇱", isAlwaysIncluded: false, remoteListURL: "https://easylist-downloads.adblockplus.org/easylistpolish.txt"),
        RegionalLanguage(id: "ro", name: "Romanian", flag: "🇷🇴", isAlwaysIncluded: false, remoteListURL: "https://www.zoso.ro/pages/rolist.txt"),
        RegionalLanguage(id: "ru", name: "Russian", flag: "🇷🇺", isAlwaysIncluded: false, remoteListURL: "https://easylist-downloads.adblockplus.org/ruadlist.txt"),
        RegionalLanguage(id: "es-pt", name: "Spanish and Portuguese", flag: "🇪🇸", isAlwaysIncluded: false, remoteListURL: "https://easylist-downloads.adblockplus.org/easylistspanish.txt"),
        RegionalLanguage(id: "sv", name: "Swedish", flag: "🇸🇪", isAlwaysIncluded: false, remoteListURL: nil),
        RegionalLanguage(id: "th", name: "Thai", flag: "🇹🇭", isAlwaysIncluded: false, remoteListURL: nil),
        RegionalLanguage(id: "tr", name: "Turkish", flag: "🇹🇷", isAlwaysIncluded: false, remoteListURL: "https://raw.githubusercontent.com/adguardteam/AdguardFilters/master/TurkishFilter/sections/general_domain.txt"),
        RegionalLanguage(id: "uk", name: "Ukrainian", flag: "🇺🇦", isAlwaysIncluded: false, remoteListURL: nil),
        RegionalLanguage(id: "vi", name: "Vietnamese", flag: "🇻🇳", isAlwaysIncluded: false, remoteListURL: "https://raw.githubusercontent.com/abpvn/abpvn/master/filter/abpvn.txt")
    ]
}

// MARK: - Custom Website Rules

enum SiteRuleMode: String, CaseIterable, Identifiable, Codable, Sendable {
    case blocked
    case paused
    case custom

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .blocked: return "Blocked"
        case .paused: return "Paused"
        case .custom: return "Custom"
        }
    }

    var description: String {
        switch self {
        case .blocked: return "Completely block access to this website"
        case .paused: return "Pause all ad blocking on this website"
        case .custom: return "Apply per-website rules and custom CSS"
        }
    }

    var symbolName: String {
        switch self {
        case .blocked: return "xmark"
        case .paused: return "pause.fill"
        case .custom: return "slider.horizontal.3"
        }
    }

    var badgeColor: Color {
        switch self {
        case .blocked: return Color(red: 0.98, green: 0.20, blue: 0.26)
        case .paused: return Color(red: 0.97, green: 0.60, blue: 0.14)
        case .custom: return Color(red: 0.18, green: 0.56, blue: 0.98)
        }
    }
}

struct CustomSiteRule: Identifiable, Hashable, Codable, Sendable {
    var id: UUID
    var domain: String
    var mode: SiteRuleMode
    var customCSS: String
    var blockImages: Bool
    var blockJavaScript: Bool
    var blockFonts: Bool
    var updatedAt: Date

    init(
        id: UUID = UUID(),
        domain: String,
        mode: SiteRuleMode = .paused,
        customCSS: String = "",
        blockImages: Bool = false,
        blockJavaScript: Bool = false,
        blockFonts: Bool = false,
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.domain = CustomSiteRule.normalizeDomain(domain)
        self.mode = mode
        self.customCSS = customCSS
        self.blockImages = blockImages
        self.blockJavaScript = blockJavaScript
        self.blockFonts = blockFonts
        self.updatedAt = updatedAt
    }

    static func normalizeDomain(_ raw: String) -> String {
        var value = raw.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if value.hasPrefix("https://") {
            value.removeFirst("https://".count)
        } else if value.hasPrefix("http://") {
            value.removeFirst("http://".count)
        }
        if value.hasPrefix("www.") {
            value.removeFirst("www.".count)
        }
        if let slashIndex = value.firstIndex(of: "/") {
            value = String(value[..<slashIndex])
        }
        if let colonIndex = value.firstIndex(of: ":") {
            value = String(value[..<colonIndex])
        }
        return value.trimmingCharacters(in: CharacterSet(charactersIn: "."))
    }

    static func isValidDomain(_ raw: String) -> Bool {
        let normalized = normalizeDomain(raw)
        guard !normalized.isEmpty,
              normalized.contains("."),
              !normalized.contains(" "),
              !normalized.contains(".."),
              !normalized.hasPrefix("-"),
              !normalized.hasSuffix("-") else {
            return false
        }
        let allowed = CharacterSet(charactersIn: "abcdefghijklmnopqrstuvwxyz0123456789.-")
        guard normalized.unicodeScalars.allSatisfy({ allowed.contains($0) }) else {
            return false
        }
        let labels = normalized.split(separator: ".", omittingEmptySubsequences: false)
        return labels.count >= 2 && labels.allSatisfy { !$0.isEmpty && !$0.hasPrefix("-") && !$0.hasSuffix("-") }
    }
}

// MARK: - Persistent App Configuration

struct AdBlockConfig: Codable, Equatable, Sendable {
    var masterEnabled: Bool
    var enabledOptions: Set<String>
    var enabledLanguageIDs: Set<String>
    var customRules: [CustomSiteRule]
    var appearanceMode: AppearanceMode
    var regionalBannerDismissed: Bool
    var showBadgeCount: Bool
    var reloadTabsOnChange: Bool
    var iCloudSyncEnabled: Bool
    var lastUpdated: Date?
    var modifiedAt: Date?
    var configVersion: Int

    enum CodingKeys: String, CodingKey {
        case masterEnabled
        case enabledOptions
        case enabledLanguageIDs
        case customRules
        case appearanceMode
        case regionalBannerDismissed
        case showBadgeCount
        case reloadTabsOnChange
        case iCloudSyncEnabled
        case lastUpdated
        case modifiedAt
        case configVersion
    }

    init(
        masterEnabled: Bool,
        enabledOptions: Set<String>,
        enabledLanguageIDs: Set<String>,
        customRules: [CustomSiteRule],
        appearanceMode: AppearanceMode,
        regionalBannerDismissed: Bool,
        showBadgeCount: Bool,
        reloadTabsOnChange: Bool,
        iCloudSyncEnabled: Bool = true,
        lastUpdated: Date? = nil,
        modifiedAt: Date? = nil,
        configVersion: Int = 1
    ) {
        self.masterEnabled = masterEnabled
        self.enabledOptions = enabledOptions
        self.enabledLanguageIDs = enabledLanguageIDs
        self.customRules = customRules
        self.appearanceMode = appearanceMode
        self.regionalBannerDismissed = regionalBannerDismissed
        self.showBadgeCount = showBadgeCount
        self.reloadTabsOnChange = reloadTabsOnChange
        self.iCloudSyncEnabled = iCloudSyncEnabled
        self.lastUpdated = lastUpdated
        self.modifiedAt = modifiedAt
        self.configVersion = configVersion
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        masterEnabled = try container.decodeIfPresent(Bool.self, forKey: .masterEnabled) ?? true
        enabledOptions = try container.decodeIfPresent(Set<String>.self, forKey: .enabledOptions) ?? Set(GeneralOption.defaultEnabled.map(\.rawValue))
        enabledLanguageIDs = try container.decodeIfPresent(Set<String>.self, forKey: .enabledLanguageIDs) ?? []
        customRules = try container.decodeIfPresent([CustomSiteRule].self, forKey: .customRules) ?? []
        appearanceMode = try container.decodeIfPresent(AppearanceMode.self, forKey: .appearanceMode) ?? .dark
        regionalBannerDismissed = try container.decodeIfPresent(Bool.self, forKey: .regionalBannerDismissed) ?? false
        showBadgeCount = try container.decodeIfPresent(Bool.self, forKey: .showBadgeCount) ?? true
        reloadTabsOnChange = try container.decodeIfPresent(Bool.self, forKey: .reloadTabsOnChange) ?? false
        iCloudSyncEnabled = try container.decodeIfPresent(Bool.self, forKey: .iCloudSyncEnabled) ?? true
        lastUpdated = try container.decodeIfPresent(Date.self, forKey: .lastUpdated)
        modifiedAt = try container.decodeIfPresent(Date.self, forKey: .modifiedAt)
        configVersion = try container.decodeIfPresent(Int.self, forKey: .configVersion) ?? 1
    }

    static var `default`: AdBlockConfig {
        AdBlockConfig(
            masterEnabled: true,
            enabledOptions: Set(GeneralOption.defaultEnabled.map(\.rawValue)),
            enabledLanguageIDs: [],
            customRules: [],
            appearanceMode: .dark,
            regionalBannerDismissed: false,
            showBadgeCount: true,
            reloadTabsOnChange: false,
            iCloudSyncEnabled: true,
            lastUpdated: nil,
            modifiedAt: nil,
            configVersion: 1
        )
    }

    func isEnabled(_ option: GeneralOption) -> Bool {
        enabledOptions.contains(option.rawValue)
    }

    mutating func set(_ option: GeneralOption, enabled: Bool) {
        if enabled {
            enabledOptions.insert(option.rawValue)
        } else {
            enabledOptions.remove(option.rawValue)
        }
        modifiedAt = Date()
        configVersion += 1
    }

    func isLanguageEnabled(_ id: String) -> Bool {
        if id == "en" { return true }
        return enabledLanguageIDs.contains(id)
    }

    mutating func setLanguage(_ id: String, enabled: Bool) {
        guard id != "en" else { return }
        if enabled {
            enabledLanguageIDs.insert(id)
        } else {
            enabledLanguageIDs.remove(id)
        }
        modifiedAt = Date()
        configVersion += 1
    }
}

// MARK: - Remote Filter Cache & Stats

struct RemoteFilterCache: Codable, Sendable {
    var domainsByKey: [String: [String]]
    var selectorsByKey: [String: [String]]
    var lastUpdated: Date
    var lastError: String?

    static var empty: RemoteFilterCache {
        RemoteFilterCache(domainsByKey: [:], selectorsByKey: [:], lastUpdated: .distantPast, lastError: nil)
    }
}

struct FilterStats: Codable, Equatable, Sendable {
    var totalNetworkRules: Int
    var totalCSSSelectors: Int
    var categoryCounts: [String: Int]
    var lastUpdated: Date?

    static var empty: FilterStats {
        FilterStats(totalNetworkRules: 0, totalCSSSelectors: 0, categoryCounts: [:], lastUpdated: nil)
    }
}

// MARK: - Safari DeclarativeNetRequest Payload Models

struct DNRRuleAction: Codable, Sendable {
    let type: String
}

struct DNRRuleCondition: Codable, Sendable {
    var urlFilter: String?
    var resourceTypes: [String]?
    var excludedRequestDomains: [String]?
    var requestDomains: [String]?
    var initiatorDomains: [String]?
    var excludedInitiatorDomains: [String]?
    var domainType: String?
}

struct DNRRule: Codable, Sendable {
    let id: Int
    let priority: Int
    let action: DNRRuleAction
    let condition: DNRRuleCondition
}

struct CustomSiteCSS: Codable, Sendable {
    let domain: String
    let css: String
    let mode: String
}

struct CompiledExtensionPayload: Codable, Sendable {
    let version: Int
    let masterEnabled: Bool
    let blockAds: Bool
    let bypassAntiAdblock: Bool
    let hideCookiePrompts: Bool
    let hidePopups: Bool
    let showBadgeCount: Bool
    let reloadTabsOnChange: Bool
    let pausedDomains: [String]
    let blockedDomains: [String]
    let customSiteCSS: [CustomSiteCSS]
    let globalCSS: String
    let rules: [DNRRule]
    let stats: FilterStats
}
