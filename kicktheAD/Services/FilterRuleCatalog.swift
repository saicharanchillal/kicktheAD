//
//  FilterRuleCatalog.swift
//  kicktheAD
//
//  Curated built-in filter lists and rule compiler for Safari Declarative Net Request
//  and cosmetic CSS element hiding.
//

import Foundation

enum FilterRuleCatalog {

    // MARK: - Core Ad Domains (Block Ads)

    static let adDomains: [String] = [
        "doubleclick.net", "googlesyndication.com", "googleadservices.com", "adservice.google.com",
        "pagead2.googlesyndication.com", "tpc.googlesyndication.com", "googletagservices.com",
        "adnxs.com", "advertising.com", "adsrvr.org", "adform.net", "adroll.com",
        "criteo.com", "criteo.net", "outbrain.com", "taboola.com", "mgid.com", "revcontent.com",
        "pubmatic.com", "rubiconproject.com", "openx.net", "casalemedia.com", "indexww.com",
        "smartadserver.com", "media.net", "yieldmo.com", "sharethrough.com", "triplelift.com",
        "sovrn.com", "lijit.com", "bidswitch.net", "33across.com", "teads.tv", "spotxchange.com",
        "amazon-adsystem.com", "aax.amazon-adsystem.com", "ads-twitter.com", "ads.yahoo.com",
        "ads.linkedin.com", "ads.pinterest.com", "ads.tiktok.com", "an.facebook.com",
        "popads.net", "popcash.net", "propellerads.com", "adsterra.com", "exoclick.com",
        "juicyads.com", "trafficjunky.net", "clickadu.com", "hilltopads.com", "monetag.com",
        "adcolony.com", "applovin.com", "unityads.unity3d.com", "vungle.com", "ironsrc.com",
        "chartboost.com", "mopub.com", "flurry.com", "inmobi.com", "smaato.net", "admob.com",
        "serving-sys.com", "flashtalking.com", "quantserve.com", "bluekai.com", "demdex.net",
        "krxd.net", "turn.com", "agkn.com", "adsymptotic.com", "contextweb.com", "gumgum.com",
        "kargo.com", "nativo.com", "undertone.com", "connatix.com", "primis.tech", "aniview.com",
        "exelator.com", "eyeota.net", "mathtag.com", "rlcdn.com", "tapad.com", "bidr.io",
        "adtechus.com", "atdmt.com", "advertising.microsoft.com", "bat.bing.com",
        "adblade.com", "adbrite.com", "adzerk.net", "buysellads.com", "carbonads.net",
        "directrev.com", "ezoic.net", "freestar.com", "mediavine.com", "playwire.com",
        "raptive.com", "adthrive.com", "snigelweb.com", "nitropay.com", "venatusmedia.com",
        "zergnet.com", "content.ad", "dianomi.com", "ligatus.com", "plista.com",
        "googleads.g.doubleclick.net", "static.doubleclick.net", "pubads.g.doubleclick.net",
        "securepubads.g.doubleclick.net", "ade.googlesyndication.com",
        "2mdn.net", "moatads.com", "innovid.com", "app-measurement.com",
        "ad-maven.com", "admaven.com", "adcash.com", "acscdn.com", "alwingulla.com",
        "notix.io", "richinfo.co", "tsyndicate.com", "realsrv.com", "magsrv.com",
        "trafficstars.com", "adspyglass.com", "a-ads.com", "popmyads.com",
        "onclickads.net", "onclkds.com", "onclickalgo.com", "deloplen.com",
        "propu.sh", "pushame.com", "dolohen.com", "tzegilo.com", "whoursie.com",
        "glizauab.net", "libtl.com", "nap5k.com", "pushwhy.com", "betteradsystem.com",
        "popunder.net", "popmonetizer.net", "adreactor.com", "bebi.com", "bidvertiser.com",
        "propellerclick.com", "onclasrv.com", "oclasrv.com", "unlockr.app",
        "enaightdecipie.com", "ukankingwithea.com", "werefilledwit.org", "dyetcannotc.org",
        "d7oc8z3lu6svo.cloudfront.net",
        "wingsmob.com", "grop.net", "publishadmitchew.com", "portalfluently.com",
        "mamshirt.com", "sowve.com", "cloudpiko.com", "nresystems.com"
    ]

    static let adURLPatterns: [String] = [
        "/pagead/", "/adsense/", "/doubleclick/", "/adserver/", "/banner_ads/",
        "/sponsored-content/", "/prebid.", "/gpt/pubads_impl", "/googlesyndication",
        "/show_ads.", "/ad_banner", "/ads.js", "/ad-manager",
        "?lzcod=", "&lzcod=", "/afu.php", "/popunder.", "/popunder/",
        "/popads.", "/admaven", "/ad-maven", "/inpage_push", "/inpage-push",
        "/inpagepush", "/vignette.min.js", "/sfp.js"
    ]

    // First-party YouTube/Google ad endpoints (no thirdParty restriction, no trailing '^' after path prefix).
    static let youtubeAdURLFilters: [String] = [
        "||youtube.com/api/stats/ads",
        "||youtube.com/pagead/",
        "||youtube.com/ptracking",
        "||youtube.com/get_midroll_info",
        "||youtube.com/youtubei/v1/player/ad_break",
        "||youtube.com/api/stats/qoe?*adformat",
        "||youtube.com/error_204?*adformat",
        "||s.youtube.com/api/stats/ads",
        "||www.youtube.com/api/stats/ads",
        "||www.youtube.com/pagead/",
        "||m.youtube.com/api/stats/ads",
        "||m.youtube.com/pagead/",
        "||music.youtube.com/api/stats/ads",
        "||music.youtube.com/pagead/",
        "||google.com/pagead/",
        "||www.google.com/pagead/",
        "||static.doubleclick.net/instream/ad_status.js"
    ]

    // MARK: - Tracking & Analytics Domains (Stop Tracking Scripts)

    static let trackingDomains: [String] = [
        "google-analytics.com", "googletagmanager.com", "analytics.google.com", "stats.g.doubleclick.net",
        "connect.facebook.net", "pixel.facebook.com", "analytics.tiktok.com", "px.ads.linkedin.com",
        "snap.licdn.com", "analytics.twitter.com", "t.co", "ct.pinterest.com",
        "scorecardresearch.com", "sb.scorecardresearch.com", "chartbeat.com", "chartbeat.net",
        "hotjar.com", "static.hotjar.com", "fullstory.com", "mouseflow.com", "crazyegg.com",
        "luckyorange.com", "inspectlet.com", "clarity.ms", "logrocket.com", "smartlook.com",
        "segment.io", "segment.com", "cdn.segment.com", "mixpanel.com", "amplitude.com",
        "heapanalytics.com", "kissmetrics.com", "omtrdc.net", "2o7.net", "everesttech.net",
        "newrelic.com", "nr-data.net", "bam.nr-data.net", "bugsnag.com",
        "branch.io", "app.link", "adjust.com", "appsflyer.com", "kochava.com", "singular.net",
        "braze.com", "iterable.com", "onesignal.com", "pushengage.com", "moengage.com",
        "fingerprintjs.com", "fpjs.io", "iovation.com", "threatmetrix.com",
        "tiqcdn.com", "ensighten.com", "tealiumiq.com", "liveramp.com", "crwdcntrl.net",
        "lotame.com", "semasio.net", "zeotap.com", "id5-sync.com", "criteo.com",
        "pippio.com", "narrativ.com", "skimresources.com", "viglink.com", "redirectingat.com",
        "parsely.com", "quantcast.com", "comscore.com", "nielsen.com", "imrworldwide.com",
        "yadro.ru", "mc.yandex.ru", "counter.yadro.ru", "statcounter.com", "histats.com",
        "piwik.pro", "matomo.cloud", "clicktale.net", "decibelinsight.net",
        "openfpcdn.io", "m1.openfpcdn.io", "fpjs.dev"
    ]

    // MARK: - Safe Browsing (Known Malware / Phishing / Scam Patterns)

    static let malwareDomains: [String] = [
        "malware-traffic-analysis.net", "coin-hive.com", "coinhive.com",
        "download-free-software-now.com", "your-computer-is-infected.com",
        "windows-defender-alert.com", "apple-security-warning.com",
        "free-gift-card-winner.com", "claim-crypto-airdrop.com",
        "metamask-verify-wallet.com", "ledger-live-restore.com",
        "tracking-redirect-spam.xyz", "push-notification-scam.com",
        "fake-update-browser.com", "flash-player-update-now.com",
        "secure-login-verify-account.com", "paypal-resolution-alert.com",
        "best-prize-survey-2026.com", "win-iphone-today.xyz",
        "urgent-account-suspended.com", "virus-scan-alert.net",
        "pc-cleaner-warning.com", "mac-optimizer-alert.com",
        "cryptowallet-sync-help.com", "airdrop-claim-portal.xyz"
    ]

    // MARK: - Adult Sites (Block Adult Sites)

    static let adultDomains: [String] = [
        "pornhub.com", "xvideos.com", "xnxx.com", "xhamster.com", "redtube.com",
        "youporn.com", "tube8.com", "spankbang.com", "eporner.com", "beeg.com",
        "tnaflix.com", "txxx.com", "hclips.com", "upornia.com", "vjav.com",
        "chaturbate.com", "stripchat.com", "bongacams.com", "cam4.com", "camsoda.com",
        "livejasmin.com", "myfreecams.com", "onlyfans.com", "fansly.com", "manyvids.com",
        "brazzers.com", "bangbros.com", "naughtyamerica.com", "realitykings.com",
        "hentaihaven.xxx", "nhentai.net", "rule34.xxx", "e-hentai.org", "literotica.com",
        "fetlife.com", "adultfriendfinder.com", "ashleymadison.com", "sex.com", "porn.com"
    ]

    // MARK: - Social Media Tracking / Buttons (Block Social Buttons)

    static let socialDomains: [String] = [
        "addthis.com", "addthisedge.com", "sharethis.com", "w.sharethis.com",
        "platform.twitter.com", "syndication.twitter.com", "platform.linkedin.com",
        "assets.pinterest.com", "widgets.pinterest.com", "apis.google.com",
        "buttons.github.io", "platform-api.sharethis.com", "connect.facebook.net",
        "static.xx.fbcdn.net", "platform.instagram.com", "embed.reddit.com",
        "s7.addthis.com", "badge.stumbleupon.com", "vk.com/js/api/openapi.js",
        "connect.ok.ru", "w.soundcloud.com/player/api.js", "platform.stumbleupon.com"
    ]

    // MARK: - Crypto Mining (Block Mining)

    static let miningDomains: [String] = [
        "coinhive.com", "coin-hive.com", "cnhv.co", "authedmine.com",
        "crypto-loot.com", "cryptoloot.pro", "jsecoin.com", "mineralt.io",
        "webmine.cz", "webminepool.com", "minero.cc", "monerominer.rocks",
        "deepminer.net", "coinerra.com", "ppoi.org", "papoto.com",
        "coinimp.com", "hostingcloud.racing", "hostingcloud.science",
        "ad-miner.com", "browsermine.com", "coinblind.com", "crypto-webminer.com",
        "hashforcash.us", "kisshentai.net/content/js/c.js", "lmodr.biz",
        "minecrunch.co", "minemytraffic.com", "minr.pw", "monero-miner.net",
        "mutuza.win", "nerohut.com", "perfekt.cc", "projectpoi.com",
        "reasedoper.pw", "rocks.io", "sparechange.io", "statdynamic.com",
        "webminerpool.com", "xmrpool.eu", "xmrig.com"
    ]

    // MARK: - Anti-Adblock Domains (Bypass Anti-Adblock)

    static let antiAdblockDomains: [String] = [
        "admiral.com", "getadmiral.com", "blockthrough.com", "btloader.com",
        "adblockanalytics.com", "antiadblocksystems.com", "antiblock.org",
        "pagefair.com", "pagefair.net", "fuckadblock.com", "blockadblock.com",
        "detectadblock.com", "fundingchoicesmessages.google.com", "acceptableads.com"
    ]

    // MARK: - Regional Language Domains

    static let regionalDomains: [String: [String]] = [
        "ar": ["adserver.arabia.com", "ads.mawdoo3.com", "arabclicks.com", "jubna.com", "speakol.com", "mediazad.com"],
        "bg": ["adwise.bg", "easyads.bg", "ads.dir.bg", "ad.abv.bg", "httpool.bg"],
        "zh": ["pos.baidu.com", "cpro.baidu.com", "hm.baidu.com", "tanx.com", "alimama.com", "union.sogou.com", "e.qq.com", "ads.sina.com.cn", "ad.163.com", "adx.toutiao.com"],
        "cs": ["ssp.seznam.cz", "im.cz", "adtrack.cz", "bbn.sk", "cz.adocean.pl", "sk.adocean.pl"],
        "da": ["adform.dk", "ads.ekstrabladet.dk", "ad.jp.dk", "banner.bt.dk"],
        "nl": ["adfactor.nl", "ad.nu.nl", "ads.telegraaf.nl", "ad.ad.nl", "sanomamedia.nl"],
        "et": ["ads.delfi.ee", "ad.postimees.ee", "ee.adocean.pl"],
        "fi": ["ads.sanoma.fi", "ad.iltalehti.fi", "relevant-digital.com", "ads.almamedia.fi"],
        "fr": ["smartadserver.fr", "regie.lemonde.fr", "ads.lefigaro.fr", "regiepublicitaire.com", "quantum-advertising.com", "sirdata.com"],
        "de": ["adition.com", "yieldlab.net", "stroeer.de", "ivwbox.de", "ioam.de", "adcell.de", "affilinet.de", "emsmobile.de", "plista.de"],
        "el": ["ad.protothema.gr", "ads.in.gr", "adman.gr", "tailwind.gr"],
        "he": ["ads.ynet.co.il", "ad.walla.co.il", "ads.mako.co.il", "total-media.co.il"],
        "hu": ["ad.index.hu", "hu.adocean.pl", "ad.origo.hu", "adverticum.net"],
        "is": ["ads.mbl.is", "ads.visir.is"],
        "id": ["ads.kompas.com", "ad.detik.com", "ad.tribunnews.com", "accesstrade.co.id", "geniee.jp"],
        "it": ["ad.corriere.it", "ads.repubblica.it", "manzoni.it", "4wmarketplace.com", "shinystat.com", "adv.ilsole24ore.com"],
        "ja": ["microad.jp", "i-mobile.co.jp", "nend.net", "geniee.jp", "fluct.jp", "adingo.jp", "im-apps.net", "shinobi.jp", "yads.c.yimg.jp", "a8.net"],
        "ko": ["adfit.kakao.com", "t1.daumcdn.net/kas", "ads.naver.com", "ssl.pstatic.net/tveta", "realclick.co.kr", "mobon.net", "widerplanet.com"],
        "lv": ["ads.delfi.lv", "lv.adocean.pl", "tvnet.lv/ads"],
        "lt": ["ads.delfi.lt", "lt.adocean.pl", "15min.lt/ads"],
        "no": ["ad.vg.no", "ads.dagbladet.no", "ads.aftenposten.no", "cxense.com"],
        "fa": ["yektanet.com", "tapsell.ir", "sabavision.com", "mediaad.org", "anetwork.ir"],
        "pl": ["hit.gemius.pl", "adocean.pl", "ad.wp.pl", "ads.onet.pl", "ad.interia.pl", "salesmanago.pl"],
        "ro": ["ad.evz.ro", "ro.adocean.pl", "profitshare.ro", "2performant.com"],
        "ru": ["an.yandex.ru", "ads.adfox.ru", "ad.mail.ru", "top-fwz1.mail.ru", "ads.vk.com", "begun.ru", "marketgid.com", "adriver.ru", "soloway.ru"],
        "es-pt": ["ads.elpais.com", "ads.elmundo.es", "ad.uol.com.br", "ads.globo.com", "antvenio.com", "hi-media.es", "sunmedia.tv"],
        "sv": ["ads.aftonbladet.se", "ad.dn.se", "ad.expressen.se", "ad.svd.se"],
        "th": ["ads.sanook.com", "ads.kapook.com", "bumq.com", "innity.com"],
        "tr": ["ad.hurriyet.com.tr", "ads.milliyet.com.tr", "reklamstore.com", "admatic.com.tr", "virgul.com", "medyanet.com.tr"],
        "uk": ["ad.ukr.net", "ads.korrespondent.net", "admixer.net", "recoco.it"],
        "vi": ["admicro.vn", "eclick.vn", "adtima.vn", "adnetwork.vn", "ants.vn", "yomedia.vn"]
    ]

    // MARK: - Cosmetic CSS Selectors

    static let adSelectors: [String] = [
        "ins.adsbygoogle", ".adsbygoogle", "[id^=\"google_ads_\"]", "[id^=\"div-gpt-ad\"]",
        ".ad-banner", ".ad-container", ".ad-slot", ".ad-wrapper", ".ad-unit", ".ad-box",
        ".advertisement", ".advert-container", ".sponsored-ad", ".sponsored-content",
        ".taboola-widget", "#taboola-below-article-thumbnails", ".OUTBRAIN", "[data-widget-id^=\"outbrain\"]",
        ".mgid-widget", ".revcontent-widget", ".native-ad", ".leaderboard-ad", ".sidebar-ad",
        ".dfp-ad", "[data-ad-slot]", "[data-ad-unit]", "[data-testid=\"ad\"]",
        "iframe[src*=\"doubleclick.net\"]", "iframe[src*=\"googlesyndication.com\"]",
        "iframe[src*=\"amazon-adsystem.com\"]", "iframe[id^=\"google_ads_iframe\"]",
        ".pum-overlay:has(.pum-redeem-label)", "iframe.jjfyuls",
        "[class*=\"inpage-push\"]", "[id*=\"inpage-push\"]"
    ]

    static let cookieSelectors: [String] = [
        "#onetrust-consent-sdk", "#onetrust-banner-sdk", ".onetrust-pc-dark-filter",
        "#CybotCookiebotDialog", "#CybotCookiebotDialogBodyUnderlay",
        "#qc-cmp2-container", ".qc-cmp2-container",
        "#didomi-host", ".didomi-popup-backdrop",
        "#truste-consent-track", ".truste_overlay", ".truste_box_overlay",
        ".osano-cm-window", ".osano-cm-dialog",
        ".cky-consent-container", ".cky-overlay",
        "#cookie-law-info-bar", ".cookie-law-info-bar",
        "#cookie-banner", ".cookie-banner", "#cookie-notice", ".cookie-notice",
        "#cookie-consent", ".cookie-consent", ".cookie-popup", "#cookie-popup",
        "#gdpr-banner", ".gdpr-banner", ".cc-window", ".cc-banner",
        ".klaro .cookie-notice", "#sp_message_container_main", "[id^=\"sp_message_container_\"]",
        "[aria-label*=\"cookie\" i][role=\"dialog\"]", "[aria-label*=\"consent\" i][role=\"dialog\"]",
        ".fc-consent-root", ".cmp-wrapper", "#usercentrics-root"
    ]

    static let popupSelectors: [String] = [
        ".newsletter-popup", "#newsletter-popup", ".newsletter-modal", "#newsletter-modal",
        ".subscribe-modal", ".subscription-popup", ".email-signup-modal",
        ".exit-intent-popup", ".exit-intent-modal", ".promo-popup", ".promo-modal",
        ".lead-capture-modal", ".popup-overlay", ".modal-backdrop.newsletter",
        ".klaviyo-form", "[class*=\"kl-private-reset-css\"]",
        ".om-holder", ".Campaign--popup", ".mailmunch-forms-widget",
        ".sumome-react-wysiwyg-popup-animation-group", ".privy-popup-container",
        ".optinmonster-overlay", ".mc-modal", "#mc_embed_signup_popup"
    ]

    static let appBannerSelectors: [String] = [
        ".smartbanner", "#smartbanner", ".smart-app-banner", ".app-banner", "#app-banner",
        ".open-in-app", ".get-the-app", ".download-app-banner", ".mobile-app-banner",
        ".branch-banner-is-active", "#branch-banner", "#branch-banner-iframe",
        ".app-install-banner", "[data-testid=\"open-in-app-banner\"]",
        ".upsell-app-banner", ".ios-app-banner", ".promo-app-banner"
    ]

    static let annoyanceSelectors: [String] = [
        ".intercom-lightweight-app", "#intercom-container", "#drift-widget", "#drift-frame-controller",
        "#hubspot-messages-iframe-container", "#tidio-chat", ".zEWidget-launcher",
        "#launcher[title*=\"help\" i]", ".freshworks-container", "#crisp-chatbox",
        ".push-notification-prompt", ".webpush-prompt", ".onesignal-slidedown-container",
        "#onesignal-slidedown-container", ".survey-banner", ".feedback-widget",
        ".sticky-promo-bar", ".floating-promo", ".site-announcement-bar",
        ".notification-bar-floating", ".quora-modal-signup"
    ]

    static let commentSelectors: [String] = [
        "#disqus_thread", ".disqus-comment-count", "#comments", ".comments-area",
        ".comments-section", "#comment-section", ".article-comments", "#article-comments",
        ".fb-comments", "[data-testid=\"comments\"]", ".spot-im-frame-inpage",
        "#livefyre-comments", ".coral-talk-stream", ".comment-respond", "#respond",
        ".discussion-section", ".user-comments", ".post-comments", "#post-comments"
    ]

    static let socialSelectors: [String] = [
        ".share-buttons", ".social-share", ".social-buttons", ".sharing-buttons",
        ".addthis_inline_share_toolbox", ".addthis-smartlayers", ".at-share-dock",
        ".sharethis-inline-share-buttons", ".st-sticky-share-buttons",
        ".sharedaddy", ".sd-sharing-enabled", ".social-widgets", ".follow-us-widget",
        ".twitter-follow-button", ".fb-like", ".fb-share-button", ".pinterest-save",
        ".floating-share-bar", ".sticky-social-bar"
    ]

    static let antiAdblockSelectors: [String] = [
        ".adblock-notice", "#adblock-notice", ".adblock-modal", "#adblock-modal",
        ".adblock-overlay", ".adblock-wall", "#adblock-wall", ".anti-adblock",
        ".fc-ab-root", ".admiral-overlay", "[class*=\"adblock-detect\"]"
    ]

    // Dedicated YouTube cosmetic hiding selectors (intentionally excludes skip buttons so
    // the player auto-skipper and user can always skip any ad that slips through).
    static let youtubeAdSelectors: [String] = [
        "#player-ads", "#masthead-ad",
        "ytd-ad-slot-renderer", "ytd-companion-slot-renderer", "ytd-action-companion-ad-renderer",
        "ytd-in-feed-ad-layout-renderer", "ytd-promoted-sparkles-web-renderer",
        "ytd-promoted-sparkles-text-search-renderer", "ytd-promoted-video-renderer",
        "ytd-display-ad-renderer", "ytd-banner-promo-renderer", "ytd-banner-promo-renderer-background",
        "ytd-statement-banner-renderer", "ytd-brand-video-shelf-renderer",
        "ytd-brand-video-singleton-renderer", "ytd-video-masthead-ad-v3-renderer",
        "ytd-video-masthead-ad-advertiser-info-renderer", "ytd-primetime-promo-renderer",
        "ytd-search-pyv-renderer", "ytd-merch-shelf-renderer", "ytd-mealbar-promo-renderer",
        "ytd-engagement-panel-section-list-renderer[target-id=\"engagement-panel-ads\"]",
        "ytd-rich-item-renderer:has(ytd-ad-slot-renderer)",
        "ytd-rich-item-renderer:has(ytd-in-feed-ad-layout-renderer)",
        "ytd-rich-section-renderer:has(ytd-statement-banner-renderer)",
        "ytd-rich-section-renderer:has(ytd-brand-video-shelf-renderer)",
        "ytd-rich-section-renderer:has(ytd-ad-slot-renderer)",
        "ytd-item-section-renderer:has(ytd-ad-slot-renderer)",
        "ytd-item-section-renderer:has(ytd-promoted-sparkles-web-renderer)",
        "ytd-reel-shelf-renderer:has(ytd-ad-slot-renderer)",
        "ytm-promoted-sparkles-web-renderer", "ytm-promoted-video-renderer",
        "ytm-companion-ad-renderer", "ytm-ad-slot-renderer",
        ".ytp-ad-overlay-container", ".ytp-ad-overlay-slot", ".ytp-ad-text-overlay",
        ".ytp-ad-image-overlay", ".ytp-featured-product", ".ytp-suggested-action",
        ".ytp-ad-action-interstitial", ".ytp-ad-overlay-ad-info-button-container",
        ".ytp-ad-hover-text-button", ".ytp-ad-visit-advertiser-button",
        ".ytp-ad-player-overlay-flyout-cta",
        ".ytp-ad-player-overlay-layout__ad-info-container",
        ".ytp-ad-player-overlay-layout__player-card-container"
    ]

    static let youtubeAntiAdblockSelectors: [String] = [
        "ytd-enforcement-message-view-model",
        "tp-yt-paper-dialog:has(ytd-enforcement-message-view-model)",
        "ytd-popup-container:has(ytd-enforcement-message-view-model)"
    ]

    static let regionalSelectors: [String: [String]] = [
        "zh": [".adsbygoogle-noablate", ".baidu-ad", ".tanx-ad", "[id^=\"BAIDU_SSP\"]"],
        "ru": [".yandex-rtb", "[id^=\"yandex_rtb_\"]", ".adfox-banner", ".begun-ad"],
        "de": [".stroeer-ad", ".werbung-box", ".anzeige-banner"],
        "fr": [".pub-container", ".publicite-banner", ".bloc-pub"],
        "es-pt": [".publicidad-banner", ".anuncio-container"],
        "it": [".pubblicita-box", ".adv-container"],
        "ja": [".imobile_ad", ".nend_ad", ".microad-ad"],
        "ko": [".kakao_ad_area", ".naver-ad-area"]
    ]

    // MARK: - Rule Compiler

    /// Compiles an `AdBlockConfig` + optional remote cache into Safari `declarativeNetRequest` rules
    /// and combined cosmetic CSS selectors.
    static func compile(
        config: AdBlockConfig,
        remoteCache: RemoteFilterCache = .empty
    ) -> CompiledExtensionPayload {
        var rules: [DNRRule] = []
        var nextID = 1
        var categoryCounts: [String: Int] = [:]

        let pausedDomains = config.customRules
            .filter { $0.mode == .paused }
            .map(\.domain)
            .sorted()

        let blockedDomains = config.customRules
            .filter { $0.mode == .blocked }
            .map(\.domain)
            .sorted()

        // Safari guarantees at least 5,000 dynamic DNR rules across all versions; cap bulk
        // remote additions below this budget so essential built-in, YouTube, and HTTPS rules
        // are never dropped.
        let maxTotalRules = 4800

        func addDomainRule(
            domain: String,
            priority: Int,
            action: String = "block",
            resourceTypes: [String]? = nil,
            excludedInitiators: [String]? = pausedDomains.isEmpty ? nil : pausedDomains,
            domainType: String? = nil,
            category: String
        ) {
            let trimmed = domain.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            guard !trimmed.isEmpty, nextID <= maxTotalRules else { return }
            let urlFilter: String
            if trimmed.hasPrefix("/") {
                urlFilter = trimmed
            } else if trimmed.contains("/") {
                urlFilter = "||\(trimmed)"
            } else {
                urlFilter = "||\(trimmed)^"
            }
            rules.append(
                DNRRule(
                    id: nextID,
                    priority: priority,
                    action: DNRRuleAction(type: action),
                    condition: DNRRuleCondition(
                        urlFilter: urlFilter,
                        resourceTypes: resourceTypes,
                        excludedInitiatorDomains: action == "allowAllRequests" ? nil : excludedInitiators,
                        domainType: domainType
                    )
                )
            )
            nextID += 1
            categoryCounts[category, default: 0] += 1
        }

        func addURLFilterRule(
            urlFilter: String,
            priority: Int,
            resourceTypes: [String]? = nil,
            excludedInitiators: [String]? = pausedDomains.isEmpty ? nil : pausedDomains,
            domainType: String? = nil,
            category: String
        ) {
            let trimmed = urlFilter.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty, nextID <= maxTotalRules else { return }
            rules.append(
                DNRRule(
                    id: nextID,
                    priority: priority,
                    action: DNRRuleAction(type: "block"),
                    condition: DNRRuleCondition(
                        urlFilter: trimmed,
                        resourceTypes: resourceTypes,
                        excludedInitiatorDomains: excludedInitiators,
                        domainType: domainType
                    )
                )
            )
            nextID += 1
            categoryCounts[category, default: 0] += 1
        }

        // Priority 1000: Paused sites allow all requests (only when master is enabled; when disabled, rules are empty anyway).
        for domain in pausedDomains {
            rules.append(
                DNRRule(
                    id: nextID,
                    priority: 1000,
                    action: DNRRuleAction(type: "allowAllRequests"),
                    condition: DNRRuleCondition(
                        urlFilter: "||\(domain)^",
                        resourceTypes: ["main_frame"]
                    )
                )
            )
            nextID += 1
            categoryCounts["Custom Paused", default: 0] += 1
        }

        // Priority 900: Explicitly blocked websites.
        for domain in blockedDomains {
            rules.append(
                DNRRule(
                    id: nextID,
                    priority: 900,
                    action: DNRRuleAction(type: "block"),
                    condition: DNRRuleCondition(
                        urlFilter: "||\(domain)^",
                        resourceTypes: ["main_frame", "sub_frame", "xmlhttprequest", "script", "image"]
                    )
                )
            )
            nextID += 1
            categoryCounts["Custom Blocked", default: 0] += 1
        }

        // Priority 800: Per-site custom resource toggles (images / JS / fonts).
        var customSiteCSSList: [CustomSiteCSS] = []
        for rule in config.customRules {
            if rule.mode == .custom {
                var typesToBlock: [String] = []
                if rule.blockImages { typesToBlock.append("image") }
                if rule.blockJavaScript { typesToBlock.append("script") }
                if rule.blockFonts { typesToBlock.append("font") }
                if !typesToBlock.isEmpty && nextID <= maxTotalRules {
                    rules.append(
                        DNRRule(
                            id: nextID,
                            priority: 800,
                            action: DNRRuleAction(type: "block"),
                            condition: DNRRuleCondition(
                                resourceTypes: typesToBlock,
                                initiatorDomains: [rule.domain]
                            )
                        )
                    )
                    nextID += 1
                    categoryCounts["Custom Rules", default: 0] += 1
                }
                let rawCSS = rule.customCSS.trimmingCharacters(in: .whitespacesAndNewlines)
                if !rawCSS.isEmpty {
                    let normalizedCSS = rawCSS.contains("{")
                        ? rawCSS
                        : "\(rawCSS) { display: none !important; }"
                    customSiteCSSList.append(CustomSiteCSS(domain: rule.domain, css: normalizedCSS, mode: rule.mode.rawValue))
                }
            }
        }

        var cssSelectors: [String] = []
        var youtubeCSSSelectors: [String] = []
        var youtubeBypassCSSSelectors: [String] = []

        if config.masterEnabled {
            let subresourceTypes = ["script", "image", "sub_frame", "xmlhttprequest", "ping", "media", "other", "stylesheet"]

            // Force HTTPS
            if config.isEnabled(.forceHTTPS) && nextID <= maxTotalRules {
                var excluded = pausedDomains
                excluded.append(contentsOf: ["localhost", "127.0.0.1"])
                rules.append(
                    DNRRule(
                        id: nextID,
                        priority: 50,
                        action: DNRRuleAction(type: "upgradeScheme"),
                        condition: DNRRuleCondition(
                            urlFilter: "http://*",
                            resourceTypes: ["main_frame", "sub_frame", "script", "image", "stylesheet", "xmlhttprequest"],
                            excludedRequestDomains: excluded
                        )
                    )
                )
                nextID += 1
                categoryCounts[GeneralOption.forceHTTPS.title, default: 0] += 1
            }

            // Global Resource-Type Toggles (placed before bulk domain lists so they are never truncated)
            if config.isEnabled(.blockCustomWebfonts) && nextID <= maxTotalRules {
                rules.append(
                    DNRRule(
                        id: nextID,
                        priority: 80,
                        action: DNRRuleAction(type: "block"),
                        condition: DNRRuleCondition(
                            resourceTypes: ["font"],
                            excludedInitiatorDomains: pausedDomains.isEmpty ? nil : pausedDomains
                        )
                    )
                )
                nextID += 1
                categoryCounts[GeneralOption.blockCustomWebfonts.title, default: 0] += 1
            }

            if config.isEnabled(.dontLoadImages) && nextID <= maxTotalRules {
                rules.append(
                    DNRRule(
                        id: nextID,
                        priority: 80,
                        action: DNRRuleAction(type: "block"),
                        condition: DNRRuleCondition(
                            resourceTypes: ["image"],
                            excludedInitiatorDomains: pausedDomains.isEmpty ? nil : pausedDomains
                        )
                    )
                )
                nextID += 1
                categoryCounts[GeneralOption.dontLoadImages.title, default: 0] += 1
            }

            if config.isEnabled(.blockJavaScript) && nextID <= maxTotalRules {
                rules.append(
                    DNRRule(
                        id: nextID,
                        priority: 80,
                        action: DNRRuleAction(type: "block"),
                        condition: DNRRuleCondition(
                            resourceTypes: ["script"],
                            excludedInitiatorDomains: pausedDomains.isEmpty ? nil : pausedDomains
                        )
                    )
                )
                nextID += 1
                categoryCounts[GeneralOption.blockJavaScript.title, default: 0] += 1
            }

            // Block Ads (includes English always)
            if config.isEnabled(.blockAds) {
                for pattern in adURLPatterns {
                    addURLFilterRule(urlFilter: pattern, priority: 90, resourceTypes: subresourceTypes, category: GeneralOption.blockAds.title)
                }
                for filter in youtubeAdURLFilters {
                    addURLFilterRule(urlFilter: filter, priority: 120, resourceTypes: subresourceTypes, category: GeneralOption.blockAds.title)
                }
                let builtInAds = Set(adDomains)
                for domain in builtInAds.sorted() {
                    addDomainRule(domain: domain, priority: 100, resourceTypes: subresourceTypes, domainType: "thirdParty", category: GeneralOption.blockAds.title)
                }
                var remoteOnly = Set<String>()
                if let remoteAds = remoteCache.domainsByKey["ads"] {
                    remoteOnly.formUnion(remoteAds.prefix(1500))
                }
                if let remoteEnglish = remoteCache.domainsByKey["lang_en"] {
                    remoteOnly.formUnion(remoteEnglish.prefix(1000))
                }
                remoteOnly.subtract(builtInAds)
                for domain in remoteOnly.sorted() {
                    addDomainRule(domain: domain, priority: 100, resourceTypes: subresourceTypes, domainType: "thirdParty", category: GeneralOption.blockAds.title)
                }
                cssSelectors.append(contentsOf: adSelectors)
                youtubeCSSSelectors.append(contentsOf: youtubeAdSelectors)
            }

            // Bypass Anti-Adblock
            if config.isEnabled(.bypassAntiAdblock) {
                for domain in antiAdblockDomains {
                    addDomainRule(domain: domain, priority: 110, resourceTypes: ["script", "xmlhttprequest", "sub_frame"], category: GeneralOption.bypassAntiAdblock.title)
                }
                cssSelectors.append(contentsOf: antiAdblockSelectors)
                youtubeBypassCSSSelectors.append(contentsOf: youtubeAntiAdblockSelectors)
            }

            // Safe Browsing
            if config.isEnabled(.safeBrowsing) {
                let builtInMalware = Set(malwareDomains)
                for domain in builtInMalware.sorted() {
                    addDomainRule(domain: domain, priority: 300, resourceTypes: ["main_frame", "sub_frame", "script", "xmlhttprequest"], category: GeneralOption.safeBrowsing.title)
                }
                var remoteOnly = Set<String>()
                if let remote = remoteCache.domainsByKey["malware"] {
                    remoteOnly.formUnion(remote.prefix(700))
                }
                remoteOnly.subtract(builtInMalware)
                for domain in remoteOnly.sorted() {
                    addDomainRule(domain: domain, priority: 300, resourceTypes: ["main_frame", "sub_frame", "script", "xmlhttprequest"], category: GeneralOption.safeBrowsing.title)
                }
            }

            // Stop Tracking Scripts
            if config.isEnabled(.stopTrackingScripts) {
                let builtInTracking = Set(trackingDomains)
                for domain in builtInTracking.sorted() {
                    addDomainRule(domain: domain, priority: 105, resourceTypes: ["script", "xmlhttprequest", "ping", "image", "sub_frame"], domainType: "thirdParty", category: GeneralOption.stopTrackingScripts.title)
                }
                var remoteOnly = Set<String>()
                if let remote = remoteCache.domainsByKey["tracking"] {
                    remoteOnly.formUnion(remote.prefix(1100))
                }
                remoteOnly.subtract(builtInTracking)
                for domain in remoteOnly.sorted() {
                    addDomainRule(domain: domain, priority: 105, resourceTypes: ["script", "xmlhttprequest", "ping", "image", "sub_frame"], domainType: "thirdParty", category: GeneralOption.stopTrackingScripts.title)
                }
            }

            // Block Adult Sites
            if config.isEnabled(.blockAdultSites) {
                for domain in adultDomains {
                    addDomainRule(domain: domain, priority: 350, resourceTypes: ["main_frame", "sub_frame", "script", "image", "media"], excludedInitiators: pausedDomains.isEmpty ? nil : pausedDomains, category: GeneralOption.blockAdultSites.title)
                }
            }

            // Block Social Buttons
            if config.isEnabled(.blockSocialButtons) {
                for domain in socialDomains {
                    addDomainRule(domain: domain, priority: 100, resourceTypes: ["script", "sub_frame", "image", "stylesheet"], domainType: "thirdParty", category: GeneralOption.blockSocialButtons.title)
                }
                cssSelectors.append(contentsOf: socialSelectors)
            }

            // Block Mining
            if config.isEnabled(.blockMining) {
                for domain in miningDomains {
                    addDomainRule(domain: domain, priority: 250, resourceTypes: ["script", "websocket", "xmlhttprequest", "sub_frame"], category: GeneralOption.blockMining.title)
                }
            }

            // Cosmetic CSS Categories
            if config.isEnabled(.hideCookiePrompts) {
                cssSelectors.append(contentsOf: cookieSelectors)
                categoryCounts[GeneralOption.hideCookiePrompts.title] = cookieSelectors.count
            }
            if config.isEnabled(.hidePopups) {
                cssSelectors.append(contentsOf: popupSelectors)
                categoryCounts[GeneralOption.hidePopups.title] = popupSelectors.count
            }
            if config.isEnabled(.hideAppBanners) {
                cssSelectors.append(contentsOf: appBannerSelectors)
                categoryCounts[GeneralOption.hideAppBanners.title] = appBannerSelectors.count
            }
            if config.isEnabled(.hideAnnoyances) {
                cssSelectors.append(contentsOf: annoyanceSelectors)
                categoryCounts[GeneralOption.hideAnnoyances.title] = annoyanceSelectors.count
            }
            if config.isEnabled(.hideArticleComments) {
                cssSelectors.append(contentsOf: commentSelectors)
                categoryCounts[GeneralOption.hideArticleComments.title] = commentSelectors.count
            }

            // Regional Language Filters
            for languageID in config.enabledLanguageIDs.sorted() {
                let langName = RegionalLanguage.all.first(where: { $0.id == languageID })?.name ?? languageID
                var domains = Set(regionalDomains[languageID] ?? [])
                if let remote = remoteCache.domainsByKey["lang_\(languageID)"] {
                    domains.formUnion(remote.prefix(400))
                }
                for domain in domains.sorted() {
                    addDomainRule(domain: domain, priority: 95, resourceTypes: subresourceTypes, domainType: "thirdParty", category: "Regional: \(langName)")
                }
                if let selectors = regionalSelectors[languageID] {
                    cssSelectors.append(contentsOf: selectors)
                }
            }
        }

        // Deduplicate selectors while preserving order; emit separate CSS rule blocks so
        // an unsupported selector in one bucket never invalidates the others.
        func buildCSSBlock(_ selectors: [String]) -> String {
            guard !selectors.isEmpty else { return "" }
            return "\(selectors.joined(separator: ",\n")) { display: none !important; visibility: hidden !important; opacity: 0 !important; pointer-events: none !important; }"
        }

        var seen = Set<String>()
        let uniqueGeneralSelectors = cssSelectors.filter { seen.insert($0).inserted }
        let uniqueYouTubeSelectors = youtubeCSSSelectors.filter { seen.insert($0).inserted }
        let uniqueYouTubeBypassSelectors = youtubeBypassCSSSelectors.filter { seen.insert($0).inserted }

        let cssBlocks = [
            buildCSSBlock(uniqueGeneralSelectors),
            buildCSSBlock(uniqueYouTubeSelectors),
            buildCSSBlock(uniqueYouTubeBypassSelectors)
        ].filter { !$0.isEmpty }
        let globalCSS = cssBlocks.joined(separator: "\n")

        let stats = FilterStats(
            totalNetworkRules: rules.count,
            totalCSSSelectors: uniqueGeneralSelectors.count + uniqueYouTubeSelectors.count + uniqueYouTubeBypassSelectors.count,
            categoryCounts: categoryCounts,
            lastUpdated: config.lastUpdated ?? (remoteCache.lastUpdated == .distantPast ? nil : remoteCache.lastUpdated)
        )

        return CompiledExtensionPayload(
            version: config.configVersion,
            masterEnabled: config.masterEnabled,
            blockAds: config.masterEnabled && config.isEnabled(.blockAds),
            bypassAntiAdblock: config.masterEnabled && config.isEnabled(.bypassAntiAdblock),
            hideCookiePrompts: config.masterEnabled && config.isEnabled(.hideCookiePrompts),
            hidePopups: config.masterEnabled && config.isEnabled(.hidePopups),
            showBadgeCount: config.showBadgeCount,
            reloadTabsOnChange: config.reloadTabsOnChange,
            pausedDomains: pausedDomains,
            blockedDomains: blockedDomains,
            customSiteCSS: customSiteCSSList,
            globalCSS: globalCSS,
            rules: rules,
            stats: stats
        )
    }
}
