# kicktheAD

**Fast, private ad, tracker, popunder, and YouTube blocker for Safari on macOS.**

`kicktheAD` combines a native SwiftUI macOS companion app with a Manifest V3 Safari Web Extension powered by Safari's `declarativeNetRequest` engine, cosmetic CSS injection, a MAIN-world popunder/click-shield blocker, and a YouTube ad-stripping/auto-skipping pipeline—all running locally on your Mac with zero browsing history collection.

---

## Download & Install

### Option 1: Download Prebuilt App
1. Go to [**Releases**](https://github.com/saicharanchillal/kicktheAD/releases/latest) and download **`kicktheAD-v1.1.0-macOS.zip`**.
2. Unzip it and move **`kicktheAD.app`** into your **`/Applications`** folder.
3. Open **kicktheAD** once so it compiles and syncs the rule payload to the shared App Group container.
   > **Gatekeeper note:** Prebuilt GitHub releases are signed with an Apple Development certificate rather than notarized with a Developer ID. If macOS blocks opening it on another Mac, right-click `kicktheAD.app` → **Open** (or allow it in **System Settings → Privacy & Security**), or build from source in Xcode with your own team.
4. Enable the extension in Safari:
   - Open **Safari → Settings (`⌘,`) → Extensions**
   - Check **kicktheAD Extension**
   - Click **Always Allow on Every Website…**
5. Click the **kicktheAD** toolbar icon in Safari and choose **Sync Rules** (or reload your tab).

### Option 2: Build from Source
Requirements: **Xcode** (macOS SDK 27.2+, Swift 5) on Apple Silicon (`arm64`).

```bash
git clone https://github.com/saicharanchillal/kicktheAD.git
cd kicktheAD
open kicktheAD.xcodeproj
```

Or build a standalone Release app from the command line:

```bash
xcodebuild \
  -project kicktheAD.xcodeproj \
  -scheme kicktheAD \
  -configuration Release \
  -destination 'platform=macOS' \
  -derivedDataPath /tmp/kicktheAD-release-build \
  build
```

Then copy `/tmp/kicktheAD-release-build/Build/Products/Release/kicktheAD.app` into `/Applications/`.

---

## Features

### General Protection (17 Toggles + iCloud Sync)
- **Recommended:** Block Ads, Bypass Anti-Adblock, Safe Browsing, Stop Tracking Scripts
- **Cosmetic & Annoyances:** Hide Cookie Prompts, Hide Popups, Hide App Banners, Hide Annoyances, Hide Article Comments, Block Social Buttons
- **Security & Resource Control:** Block Adult Sites, Block Mining, Block Custom Webfonts, Don't Load Images, Block JavaScript, Force HTTPS
- **Updates & Sync:** Automatic Background Updates (every 6 hours + manual **Update Filters Now**) and optional iCloud Key-Value Sync *(requires a paid Apple Developer team with iCloud Key-Value Storage enabled)*

### Popunder, Click-Hijack & In-Page Push Blocking
- **Main-world popunder shield (`popup_blocker.js`):** Blocks unsolicited `window.open` popunders, synthetic `<a>.click()` / `<form>.submit()` new-tab hijacks, rotating ad-SDK script injections, and closed-Shadow-DOM floating ad cards.
- **Invisible click-shield removal (`content.js` + `popup_blocker.js`):** Strips near-transparent (`opacity <= 0.15`) fullscreen clickjacking overlays and floating `"Ad"` / `"Sponsored"` popups before clicks get hijacked to ad tabs.

### YouTube Ad Blocking
- **Main-world payload sanitization (`youtube_adblock.js`):** Strips `adPlacements`, `playerAds`, `adSlots`, and sponsored feed wrappers from `ytInitialPlayerResponse`, `ytInitialData`, and InnerTube `fetch`/`JSON.parse` responses at `document_start`.
- **Network & cosmetic rules (`FilterRuleCatalog.swift`):** Blocks YouTube ad/tracking endpoints and hides companion banners, sidebar/feed sponsored cards, masthead promos, and player overlays while keeping skip controls functional.
- **Player auto-skip fallback (`content.js`):** Automatically mutes, fast-forwards/seeks past any in-stream ad that slips through, restores your original volume and playback speed afterward, and optionally dismisses anti-adblock enforcement dialogs.

### 32 Regional Language Filters
- English (`easylist.txt`) is always included.
- Searchable toggles for 31 additional regional filter lists (Arabic, Bulgarian, Chinese, Czech/Slovak, Danish, Dutch, Estonian, Finnish, French, German, Greek, Hebrew, Hungarian, Icelandic, Indonesian, Italian, Japanese, Korean, Latvian, Lithuanian, Norwegian, Persian, Polish, Romanian, Russian, Spanish/Portuguese, Swedish, Thai, Turkish, Ukrainian, Vietnamese).

### Custom Website Rules & Safari Toolbar Popup
- Per-domain rules in **Blocked**, **Paused**, or **Custom** mode (block images, JavaScript, or custom webfonts per site, plus custom CSS selectors or rules).
- Safari toolbar popup for one-click **Pause on this site**, **Block this site**, global **Master Power** toggle, active rule/selector counts, **Sync Rules**, and **Reload Tab**.

### Settings, Diagnostics & Backup
- System / Dark / Light appearance modes, optional Safari toolbar badge counter, auto-reload tab on rule change, JSON **Export / Import Configuration**, **Rule Diagnostics**, and a **Report Website** diagnostic generator.

---

## Architecture

```
kicktheAD/
├── kicktheAD/                       # Native macOS SwiftUI app
│   ├── KickTheADApp.swift           # App entry point & menu commands
│   ├── ContentView.swift            # NavigationSplitView shell & Liquid Glass toolbar
│   ├── Models/AdBlockModels.swift   # Config, regional lists, DNR & payload models
│   ├── Services/
│   │   ├── AdBlockStore.swift       # App Group persistence & state store
│   │   ├── FilterRuleCatalog.swift  # Rule compiler (DNR + cosmetic CSS)
│   │   ├── FilterUpdateService.swift# Async EasyList/EasyPrivacy/URLhaus fetcher
│   │   └── CloudSyncService.swift   # NSUbiquitousKeyValueStore sync
│   └── Views/                       # General, Regional, Custom, Support, Settings
└── kicktheAD Extension/             # Safari Web Extension (MV3)
    ├── SafariWebExtensionHandler.swift # Native messaging bridge via App Group
    └── Resources/
        ├── manifest.json
        ├── background.js            # DNR rule sync & Safari popup state
        ├── content.js               # Cosmetic CSS, overlay cleanup, YT ad skipper
        ├── popup_blocker.js         # MAIN-world popunder & click-shield blocker
        ├── youtube_adblock.js       # MAIN-world YouTube response sanitizer
        ├── anti_adblock.js          # Optional MAIN-world anti-adblock shim
        └── popup.{html,css,js}      # Safari toolbar popup UI
```

All configuration and compiled payloads live on-device in the shared App Group (`group.com.saicharan.kicktheAD`)—no telemetry, analytics, or external tracking SDKs are included.
