// youtube_adblock.js
// Runs in the MAIN world at document_start on youtube.com to strip ad payloads
// from initial page data and YouTube InnerTube API responses before the player
// consumes them. Respects kicktheAD's enabled state via a CustomEvent from content.js.

(function () {
    "use strict";

    let enabled = true;

    document.addEventListener("kickthead-yt-config", (event) => {
        if (event && event.detail && typeof event.detail.enabled === "boolean") {
            enabled = event.detail.enabled;
        }
    });

    const AD_KEYS = [
        "adPlacements",
        "playerAds",
        "adSlots",
        "adBreakHeartbeatParams"
    ];

    const AD_RENDERER_KEYS = [
        "adSlotRenderer",
        "inFeedAdLayoutRenderer",
        "promotedSparklesWebRenderer",
        "promotedSparklesTextSearchRenderer",
        "promotedVideoRenderer",
        "displayAdRenderer",
        "companionAdRenderer",
        "companionSlotRenderer",
        "actionCompanionAdRenderer",
        "statementBannerRenderer",
        "brandVideoShelfRenderer",
        "brandVideoSingletonRenderer",
        "videoMastheadAdV3Renderer",
        "searchPyvRenderer",
        "bannerPromoRenderer",
        "primetimePromoRenderer"
    ];

    const FAST_CHECK_TOKENS = [
        "adPlacements",
        "playerAds",
        "adSlots",
        "adBreakHeartbeatParams",
        "adSlotRenderer",
        "inFeedAdLayoutRenderer",
        "promotedSparklesWebRenderer",
        "promotedVideoRenderer",
        "displayAdRenderer",
        "actionCompanionAdRenderer",
        "statementBannerRenderer"
    ];

    const INTERCEPT_URL_PATTERNS = [
        "/youtubei/v1/player",
        "/youtubei/v1/next",
        "/youtubei/v1/browse",
        "/youtubei/v1/search",
        "/youtubei/v1/reel/reel_item_watch"
    ];

    function hasAdToken(text) {
        if (typeof text !== "string" || text.length < 20) return false;
        for (let i = 0; i < FAST_CHECK_TOKENS.length; i++) {
            if (text.indexOf(FAST_CHECK_TOKENS[i]) !== -1) return true;
        }
        return false;
    }

    function isAdWrapperObject(item) {
        if (!item || typeof item !== "object") return false;
        for (let i = 0; i < AD_RENDERER_KEYS.length; i++) {
            if (Object.prototype.hasOwnProperty.call(item, AD_RENDERER_KEYS[i])) {
                return true;
            }
        }
        const richContent = item.richItemRenderer && item.richItemRenderer.content;
        if (richContent && typeof richContent === "object") {
            for (let i = 0; i < AD_RENDERER_KEYS.length; i++) {
                if (Object.prototype.hasOwnProperty.call(richContent, AD_RENDERER_KEYS[i])) {
                    return true;
                }
            }
        }
        const sectionContents = item.richSectionRenderer && item.richSectionRenderer.content;
        if (sectionContents && typeof sectionContents === "object") {
            for (let i = 0; i < AD_RENDERER_KEYS.length; i++) {
                if (Object.prototype.hasOwnProperty.call(sectionContents, AD_RENDERER_KEYS[i])) {
                    return true;
                }
            }
        }
        return false;
    }

    function pruneObject(root, seen, depth) {
        if (!root || typeof root !== "object" || depth > 18) return root;
        if (seen.has(root)) return root;
        seen.add(root);

        if (Array.isArray(root)) {
            let writeIdx = 0;
            for (let i = 0; i < root.length; i++) {
                const item = root[i];
                if (isAdWrapperObject(item)) continue;
                pruneObject(item, seen, depth + 1);
                root[writeIdx++] = item;
            }
            if (writeIdx !== root.length) {
                root.length = writeIdx;
            }
            return root;
        }

        for (let i = 0; i < AD_KEYS.length; i++) {
            const key = AD_KEYS[i];
            if (Object.prototype.hasOwnProperty.call(root, key)) {
                if (Array.isArray(root[key])) {
                    root[key] = [];
                } else {
                    delete root[key];
                }
            }
        }

        for (let i = 0; i < AD_RENDERER_KEYS.length; i++) {
            const key = AD_RENDERER_KEYS[i];
            if (Object.prototype.hasOwnProperty.call(root, key)) {
                delete root[key];
            }
        }

        const keys = Object.keys(root);
        for (let i = 0; i < keys.length; i++) {
            const value = root[keys[i]];
            if (value && typeof value === "object") {
                pruneObject(value, seen, depth + 1);
            }
        }
        return root;
    }

    function sanitize(data) {
        if (!enabled || !data || typeof data !== "object") return data;
        try {
            return pruneObject(data, new WeakSet(), 0);
        } catch (_) {
            return data;
        }
    }

    function hookWindowProperty(propName) {
        try {
            let currentValue = window[propName];
            if (currentValue && typeof currentValue === "object") {
                currentValue = sanitize(currentValue);
            }
            Object.defineProperty(window, propName, {
                configurable: true,
                enumerable: true,
                get() {
                    return currentValue;
                },
                set(nextValue) {
                    currentValue = sanitize(nextValue);
                }
            });
        } catch (_) {
            // Leave property untouched if non-configurable
        }
    }

    hookWindowProperty("ytInitialPlayerResponse");
    hookWindowProperty("ytInitialData");

    // Hook JSON.parse for inline/XHR YouTube payloads (fast-path skipped unless ad tokens exist)
    const nativeParse = JSON.parse;
    try {
        JSON.parse = function (text, reviver) {
            const parsed = nativeParse.call(this, text, reviver);
            if (enabled && hasAdToken(text)) {
                return sanitize(parsed);
            }
            return parsed;
        };
    } catch (_) {}

    // Hook fetch for YouTube InnerTube API calls
    try {
        const nativeFetch = window.fetch;
        if (typeof nativeFetch === "function") {
            window.fetch = async function (input, init) {
                const response = await nativeFetch.apply(this, arguments);
                if (!enabled || !response || !response.ok) return response;

                let url = "";
                try {
                    url = typeof input === "string"
                        ? input
                        : (input && typeof input.url === "string" ? input.url : "");
                } catch (_) {
                    return response;
                }

                let shouldIntercept = false;
                for (let i = 0; i < INTERCEPT_URL_PATTERNS.length; i++) {
                    if (url.indexOf(INTERCEPT_URL_PATTERNS[i]) !== -1) {
                        shouldIntercept = true;
                        break;
                    }
                }
                if (!shouldIntercept) return response;

                try {
                    const text = await response.clone().text();
                    if (!hasAdToken(text)) return response;
                    const data = sanitize(nativeParse(text));
                    const headers = new Headers(response.headers);
                    headers.delete("content-length");
                    headers.delete("content-encoding");
                    return new Response(JSON.stringify(data), {
                        status: response.status,
                        statusText: response.statusText,
                        headers
                    });
                } catch (_) {
                    return response;
                }
            };
        }
    } catch (_) {}
})();
