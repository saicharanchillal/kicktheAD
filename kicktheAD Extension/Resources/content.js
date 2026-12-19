// content.js
// Applies cosmetic CSS hiding rules, scroll-lock cleanup, YouTube video ad skipping
// and DOM cleanup, floating ad-overlay / clickjack removal, and optional anti-adblock
// bypass shim according to the active kicktheAD configuration.

(function () {
    "use strict";

    const STYLE_ID = "kickthead-cosmetic-styles";

    function getEffectiveHostname() {
        const direct = (window.location.hostname || "").toLowerCase();
        if (direct) return direct;
        if (window.self !== window.top && document.referrer) {
            try {
                return (new URL(document.referrer).hostname || "").toLowerCase();
            } catch (_) {}
        }
        return "";
    }

    const hostname = getEffectiveHostname();
    const isYouTube = hostname === "youtube.com" || hostname.endsWith(".youtube.com");

    const TRUSTED_IFRAME_RE = /(recaptcha|hcaptcha|challenges\.cloudflare\.com|stripe\.com|paypal\.com|accounts\.google\.|appleid\.apple\.|youtube\.com|youtu\.be|vimeo\.com|github\.com)/i;
    const AD_IFRAME_SRC_RE = /([?&]lzcod=|\/afu\.php\b|\/inpage[-_]?push|\/sfp\.js|ad-maven|admaven|adcash|acscdn|monetag|propellerads|adsterra|clickadu|hilltopads|exoclick|popads|popcash|enaightdecipie|ukankingwithea|werefilledwit|dyetcannotc|wingsmob\.com|grop\.net|publishadmitchew\.com|portalfluently\.com|doubleclick\.net|googlesyndication\.com|unlockr\.app)/i;
    const AD_CTA_RE = /\b(play now|start now|install now|download now|claim now|watch now|open app)\b/i;

    function injectCSS(cssText) {
        if (!cssText) return;
        const existing = document.getElementById(STYLE_ID);
        if (existing) {
            if (existing.textContent !== cssText) existing.textContent = cssText;
            return;
        }
        const style = document.createElement("style");
        style.id = STYLE_ID;
        style.type = "text/css";
        style.textContent = cssText;
        (document.head || document.documentElement).appendChild(style);
    }

    function injectAntiAdblockShim() {
        try {
            const script = document.createElement("script");
            script.src = browser.runtime.getURL("anti_adblock.js");
            script.async = false;
            script.onload = () => script.remove();
            (document.head || document.documentElement).appendChild(script);
        } catch (_) {
            // Silently ignore on restricted pages
        }
    }

    function restoreScrollLock() {
        const html = document.documentElement;
        const body = document.body;
        if (html) {
            const cs = window.getComputedStyle(html);
            if (cs.overflow === "hidden" || cs.overflowY === "hidden") {
                html.style.setProperty("overflow", "auto", "important");
                html.style.setProperty("overflow-y", "auto", "important");
            }
        }
        if (body) {
            const cs = window.getComputedStyle(body);
            if (cs.overflow === "hidden" || cs.overflowY === "hidden") {
                body.style.setProperty("overflow", "auto", "important");
                body.style.setProperty("overflow-y", "auto", "important");
            }
            if (cs.position === "fixed") {
                body.style.setProperty("position", "static", "important");
            }
        }
    }

    function notifyYouTubeScript(enabled) {
        if (!isYouTube) return;
        try {
            document.dispatchEvent(new CustomEvent("kickthead-yt-config", {
                detail: { enabled: Boolean(enabled) }
            }));
        } catch (_) {}
    }

    function notifyPopupBlocker(enabled) {
        try {
            document.dispatchEvent(new CustomEvent("kickthead-popup-config", {
                detail: { enabled: Boolean(enabled) }
            }));
        } catch (_) {}
    }

    function isNearTransparentBackground(bg) {
        if (!bg || bg === "transparent") return true;
        const m = bg.match(/rgba?\([^,]+,[^,]+,[^,]+,\s*([0-9.]+)\s*\)/i) ||
                  bg.match(/hsla?\([^,]+,[^,]+,[^,]+,\s*([0-9.]+)\s*\)/i);
        if (m) {
            const alpha = parseFloat(m[1]);
            if (Number.isFinite(alpha) && alpha <= 0.15) return true;
        }
        return false;
    }

    function hasStandaloneAdBadge(root) {
        if (!root || typeof root.querySelectorAll !== "function") return false;
        const nodes = root.querySelectorAll("span, div, p, small, label, a, strong, b");
        const limit = Math.min(nodes.length, 40);
        for (let i = 0; i < limit; i++) {
            const el = nodes[i];
            if (el.children && el.children.length > 1) continue;
            const text = (el.textContent || "").trim();
            if (text === "Ad" || text === "AD" || text === "Ads" || /^Sponsored$/i.test(text) || /^Advertisement$/i.test(text)) {
                return true;
            }
        }
        return false;
    }

    function removeAdNode(el) {
        if (!el || !el.isConnected) return;
        try {
            el.setAttribute("data-kickthead-ad", "1");
            el.style.setProperty("display", "none", "important");
            el.style.setProperty("pointer-events", "none", "important");
            el.remove();
        } catch (_) {}
    }

    function inspectTopCandidate(el) {
        if (!el || el.nodeType !== 1 || !el.isConnected) return;
        const tag = el.tagName;
        if (tag === "HTML" || tag === "BODY" || tag === "HEAD" || tag === "SCRIPT" || tag === "STYLE" || tag === "LINK") return;
        if (tag === "HEADER" || tag === "NAV" || tag === "FOOTER" || tag === "MAIN" || tag === "ARTICLE") return;

        const cls = typeof el.className === "string" ? el.className : "";
        if (tag === "IFRAME" && cls.includes("jjfyuls")) {
            removeAdNode(el);
            return;
        }
        if (cls.includes("pum-overlay") && el.querySelector(".pum-redeem-label, .pum-confirm")) {
            removeAdNode(el);
            return;
        }

        let cs;
        try {
            cs = window.getComputedStyle(el);
        } catch (_) {
            return;
        }

        const isFixedOrAbs = cs.position === "fixed" || cs.position === "absolute";
        if (!isFixedOrAbs) return;

        const z = parseInt(cs.zIndex, 10);
        const hasHighZ = Number.isFinite(z) && z >= 999;

        if (tag === "IFRAME") {
            const src = el.getAttribute("src") || el.src || "";
            if (AD_IFRAME_SRC_RE.test(src)) {
                removeAdNode(el);
                return;
            }
            if (cs.position === "fixed" && Number.isFinite(z) && z >= 99999 && !TRUSTED_IFRAME_RE.test(src)) {
                const rect = el.getBoundingClientRect();
                if (z >= 2147480000 || !src || src === "about:blank" || el.hasAttribute("srcdoc")) {
                    if (rect.width >= 150 && rect.height >= 60) {
                        removeAdNode(el);
                        return;
                    }
                }
            }
            return;
        }

        if (!hasHighZ) return;

        const rect = el.getBoundingClientRect();
        if (rect.width <= 0 || rect.height <= 0) return;

        // Transparent / near-transparent fullscreen clickjacking shield (e.g. opacity: .01 + _blank <a>)
        const coversWide = rect.width >= window.innerWidth * 0.35 && rect.height >= window.innerHeight * 0.35;
        if (coversWide) {
            const textLen = (el.textContent || "").trim().length;
            if (textLen === 0 && !el.querySelector("video, canvas, form, input, img, svg")) {
                const opacity = parseFloat(cs.opacity);
                const nearZeroOpacity = Number.isFinite(opacity) && opacity <= 0.15;
                if (nearZeroOpacity || isNearTransparentBackground(cs.backgroundColor || "")) {
                    removeAdNode(el);
                    return;
                }
                if ((tag === "A" && (el.getAttribute("target") || "").toLowerCase() === "_blank") ||
                    el.querySelector("a[target='_blank']")) {
                    removeAdNode(el);
                    return;
                }
            }
        }

        // Floating In-Page Push / Ad card (regular DOM or open Shadow DOM)
        if (cs.position === "fixed" && !el.querySelector("input[type='password'], input[type='email'], video, table")) {
            const inspectRoot = el.shadowRoot || el;
            const text = (inspectRoot.textContent || "").trim();
            if (text.length > 0 && text.length < 480) {
                const isCardSized = rect.width >= 140 && rect.width <= 760 && rect.height >= 60 && rect.height <= 560;
                const hasBadge = hasStandaloneAdBadge(inspectRoot);
                if (hasBadge && (isCardSized || z >= 99999)) {
                    removeAdNode(el);
                    return;
                }
                if (z >= 2147480000 && isCardSized && AD_CTA_RE.test(text)) {
                    removeAdNode(el);
                }
            }
        }
    }

    function startTopFrameOverlayProtection() {
        window.addEventListener("message", (event) => {
            if (!event || !event.data || event.data.__kickthead !== "hideAdFrame") return;
            const frames = document.querySelectorAll("iframe");
            for (const frame of frames) {
                if (frame.contentWindow === event.source) {
                    const parent = frame.parentElement;
                    removeAdNode(frame);
                    if (parent && parent !== document.body && parent !== document.documentElement) {
                        try {
                            const pcs = window.getComputedStyle(parent);
                            if (pcs.position === "fixed" && parent.children.length === 0 && (parent.textContent || "").trim() === "") {
                                removeAdNode(parent);
                            }
                        } catch (_) {}
                    }
                    break;
                }
            }
        });

        function sweepOverlays() {
            const body = document.body;
            const html = document.documentElement;
            if (body) {
                for (const child of Array.from(body.children)) {
                    inspectTopCandidate(child);
                }
            }
            if (html) {
                for (const child of Array.from(html.children)) {
                    if (child !== body) inspectTopCandidate(child);
                }
            }
            const extraOverlays = document.querySelectorAll("iframe[style*='fixed'], iframe.jjfyuls, .pum-overlay, div[style*='z-index: 214748']");
            for (const node of extraOverlays) {
                inspectTopCandidate(node);
            }
        }

        let sweepQueued = false;
        function scheduleOverlaySweep() {
            if (sweepQueued) return;
            sweepQueued = true;
            requestAnimationFrame(() => {
                sweepQueued = false;
                sweepOverlays();
            });
        }

        const observer = new MutationObserver((mutations) => {
            for (const mutation of mutations) {
                for (const added of mutation.addedNodes) {
                    if (added && added.nodeType === 1) {
                        inspectTopCandidate(added);
                    }
                }
            }
            scheduleOverlaySweep();
        });
        observer.observe(document.documentElement, {
            childList: true,
            subtree: true
        });

        setInterval(sweepOverlays, 500);
        sweepOverlays();
    }

    function startChildFrameAdCheck() {
        function checkFrame() {
            const body = document.body;
            if (!body) return;
            if (body.querySelector("input[type='password'], input[type='email'], video")) return;
            const text = (body.textContent || "").trim();
            if (!text || text.length > 500) return;

            if (hasStandaloneAdBadge(body) && (AD_CTA_RE.test(text) || body.querySelector("button, [aria-label*='close' i], [class*='close' i]"))) {
                document.documentElement.style.setProperty("display", "none", "important");
                try {
                    window.parent.postMessage({ __kickthead: "hideAdFrame" }, "*");
                } catch (_) {}
                try {
                    if (window.top !== window.parent) {
                        window.top.postMessage({ __kickthead: "hideAdFrame" }, "*");
                    }
                } catch (_) {}
            }
        }

        const observer = new MutationObserver(checkFrame);
        observer.observe(document.documentElement, { childList: true, subtree: true });
        if (document.readyState === "loading") {
            document.addEventListener("DOMContentLoaded", checkFrame, { once: true });
        } else {
            checkFrame();
        }
    }

    function startYouTubeProtection(cssText, bypassAntiAdblock) {
        const AD_SLOT_SELECTORS = [
            "ytd-ad-slot-renderer",
            "ytd-companion-slot-renderer",
            "ytd-action-companion-ad-renderer",
            "ytd-in-feed-ad-layout-renderer",
            "ytd-promoted-sparkles-web-renderer",
            "ytd-promoted-sparkles-text-search-renderer",
            "ytd-promoted-video-renderer",
            "ytd-display-ad-renderer",
            "ytd-banner-promo-renderer",
            "ytd-statement-banner-renderer",
            "ytd-brand-video-shelf-renderer",
            "ytd-video-masthead-ad-v3-renderer",
            "ytd-primetime-promo-renderer",
            "ytd-search-pyv-renderer",
            "#player-ads",
            "#masthead-ad"
        ].join(",");

        const SKIP_BUTTON_SELECTORS = [
            ".ytp-skip-ad-button",
            ".ytp-ad-skip-button",
            ".ytp-ad-skip-button-modern",
            ".ytp-ad-skip-button-slot button",
            "button[id^=\"skip-button\"]"
        ].join(",");

        let savedMuted = null;
        let savedPlaybackRate = null;
        let handlingAd = false;

        function clickElement(el) {
            if (!el) return;
            try {
                el.click();
            } catch (_) {}
        }

        function handlePlayerAds() {
            const player = document.querySelector(".html5-video-player");
            const video = document.querySelector("video.html5-main-video") || document.querySelector("video");
            const adShowing = Boolean(
                player && (player.classList.contains("ad-showing") || player.classList.contains("ad-interrupting"))
            );

            // Close overlay ad banners inside the player
            const overlayClose = document.querySelector(".ytp-ad-overlay-close-button");
            if (overlayClose) clickElement(overlayClose);

            if (adShowing) {
                if (video) {
                    if (!handlingAd) {
                        handlingAd = true;
                        savedMuted = video.muted;
                        savedPlaybackRate = video.playbackRate;
                    }
                    if (!video.muted) video.muted = true;
                    if (Number.isFinite(video.duration) && video.duration > 0 && video.currentTime < video.duration - 0.1) {
                        try {
                            video.currentTime = video.duration;
                        } catch (_) {}
                    }
                    if (video.playbackRate < 16) {
                        try {
                            video.playbackRate = 16;
                        } catch (_) {}
                    }
                }

                const skipButtons = document.querySelectorAll(SKIP_BUTTON_SELECTORS);
                for (const btn of skipButtons) {
                    clickElement(btn);
                }
            } else if (handlingAd) {
                handlingAd = false;
                if (video) {
                    if (savedMuted !== null) video.muted = savedMuted;
                    if (savedPlaybackRate !== null) video.playbackRate = savedPlaybackRate;
                }
                savedMuted = null;
                savedPlaybackRate = null;
            }
        }

        function hideSponsoredSlots() {
            const nodes = document.querySelectorAll(AD_SLOT_SELECTORS);
            for (const node of nodes) {
                const container = node.closest("ytd-rich-item-renderer, ytd-rich-section-renderer, ytd-item-section-renderer") || node;
                if (container.style.display !== "none") {
                    container.style.setProperty("display", "none", "important");
                }
            }
        }

        function dismissAntiAdblockModal() {
            if (!bypassAntiAdblock) return;
            const enforcement = document.querySelector("ytd-enforcement-message-view-model");
            if (!enforcement) return;

            const dialog = enforcement.closest("tp-yt-paper-dialog, ytd-popup-container");
            if (dialog) dialog.remove();

            const backdrops = document.querySelectorAll("tp-yt-iron-overlay-backdrop");
            for (const bd of backdrops) bd.remove();

            restoreScrollLock();

            const video = document.querySelector("video.html5-main-video") || document.querySelector("video");
            if (video && video.paused) {
                video.play().catch(() => {});
            }
        }

        function runSweep() {
            if (cssText && !document.getElementById(STYLE_ID)) {
                injectCSS(cssText);
            }
            handlePlayerAds();
            hideSponsoredSlots();
            dismissAntiAdblockModal();
        }

        let sweepQueued = false;
        function scheduleSweep() {
            if (sweepQueued) return;
            sweepQueued = true;
            requestAnimationFrame(() => {
                sweepQueued = false;
                runSweep();
            });
        }

        const observer = new MutationObserver(scheduleSweep);
        observer.observe(document.documentElement, {
            childList: true,
            subtree: true,
            attributes: true,
            attributeFilter: ["class"]
        });

        // Fast fallback tick during ad transitions + SPA route change hook
        setInterval(runSweep, 250);
        document.addEventListener("yt-navigate-finish", scheduleSweep);
        runSweep();
    }

    async function applyPageProtection() {
        try {
            const response = await browser.runtime.sendMessage({
                action: "getPageConfig",
                hostname
            });

            if (!response || !response.ok || !response.enabled) {
                notifyYouTubeScript(false);
                notifyPopupBlocker(false);
                return;
            }

            const adsActive = Boolean(response.blockAds);
            const ytBlockActive = Boolean(isYouTube && adsActive);
            notifyYouTubeScript(ytBlockActive);
            notifyPopupBlocker(adsActive);

            if (response.css) {
                injectCSS(response.css);
            }

            if (response.bypassAntiAdblock && window.top === window.self) {
                injectAntiAdblockShim();
            }

            if (ytBlockActive && window.top === window.self) {
                startYouTubeProtection(response.css || "", Boolean(response.bypassAntiAdblock));
            }

            if (adsActive && !isYouTube) {
                if (window.top === window.self) {
                    startTopFrameOverlayProtection();
                } else {
                    startChildFrameAdCheck();
                }
            }

            if ((response.hideCookiePrompts || response.hidePopups) && window.top === window.self) {
                if (document.readyState === "loading") {
                    document.addEventListener("DOMContentLoaded", () => {
                        setTimeout(restoreScrollLock, 600);
                        setTimeout(restoreScrollLock, 1800);
                    }, { once: true });
                } else {
                    setTimeout(restoreScrollLock, 600);
                    setTimeout(restoreScrollLock, 1800);
                }
            }
        } catch (_) {
            // Extension context may be reloading
        }
    }

    applyPageProtection();
})();
