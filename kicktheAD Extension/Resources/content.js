// content.js
// Applies cosmetic CSS hiding rules, scroll-lock cleanup, YouTube video ad skipping
// and DOM cleanup, and optional anti-adblock bypass shim according to the active
// kicktheAD configuration.

(function () {
    "use strict";

    const STYLE_ID = "kickthead-cosmetic-styles";
    const hostname = (window.location.hostname || "").toLowerCase();
    const isYouTube = hostname === "youtube.com" || hostname.endsWith(".youtube.com");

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
            if (!hostname) return;

            const response = await browser.runtime.sendMessage({
                action: "getPageConfig",
                hostname
            });

            if (!response || !response.ok || !response.enabled) {
                notifyYouTubeScript(false);
                return;
            }

            const ytBlockActive = Boolean(isYouTube && response.blockAds);
            notifyYouTubeScript(ytBlockActive);

            if (response.css) {
                injectCSS(response.css);
            }

            if (response.bypassAntiAdblock && window.top === window.self) {
                injectAntiAdblockShim();
            }

            if (ytBlockActive && window.top === window.self) {
                startYouTubeProtection(response.css || "", Boolean(response.bypassAntiAdblock));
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
