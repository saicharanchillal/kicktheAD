// popup_blocker.js
// Runs in the MAIN world at document_start across all frames to neutralize
// popunders, synthetic new-tab click hijacking, transparent click shields,
// rotating ad-SDK script injections, and closed-Shadow-DOM floating ad cards.

(function () {
    "use strict";

    let enabled = true;

    document.addEventListener("kickthead-popup-config", (event) => {
        if (event && event.detail && typeof event.detail.enabled === "boolean") {
            enabled = event.detail.enabled;
        }
    });

    const AD_URL_RE = new RegExp(
        [
            "([?&]lzcod=)",
            "(\\/afu\\.php\\b)",
            "(\\/popunder[./])",
            "(\\/popads\\.)",
            "(\\/inpage[-_]?push)",
            "(\\/vignette\\.min\\.js)",
            "(\\/sfp\\.js(?:$|[?#]))",
            "(^|\\/\\/|\\.)(ad-maven|admaven|adcash|acscdn|alwingulla|monetag|propellerads|propellerclick|propu\\.sh|adsterra|clickadu|hilltopads|exoclick|popads|popcash|popmyads|trafficstars|trafficjunky|juicyads|tsyndicate|realsrv|magsrv|adspyglass|a-ads|enaightdecipie|ukankingwithea|werefilledwit|dyetcannotc|deloplen|onclkds|onclickads|onclickalgo|libtl\\.com|nap5k\\.com|richinfo\\.co|notix\\.io|pushame\\.com|dolohen\\.com|tzegilo\\.com|whoursie\\.com|glizauab\\.net|pushwhy\\.com|betteradsystem|popunder\\.net|popmonetizer|unlockr\\.app|onclasrv\\.com|oclasrv\\.com|wingsmob\\.com|grop\\.net|publishadmitchew\\.com|portalfluently\\.com|mamshirt\\.com|sowve\\.com|cloudpiko\\.com|nresystems\\.com|doubleclick\\.net|googlesyndication\\.com|googleadservices\\.com|outbrain\\.com|taboola\\.com|mgid\\.com|revcontent\\.com)"
        ].join("|"),
        "i"
    );

    const ROTATING_AD_SCRIPT_PATH_RE = /^\/\d{1,2}\/[a-f0-9]{32}$/i;
    const AUTH_OR_PAYMENT_RE = /(accounts\.google\.|appleid\.apple\.|login\.microsoftonline\.|login\.live\.|github\.com\/login|oauth|signin|sso\.|paypal\.com|checkout\.stripe\.com|stripe\.com|razorpay\.com|pay\.google\.com)/i;
    const TRUSTED_IFRAME_RE = /(recaptcha|hcaptcha|challenges\.cloudflare\.com|stripe\.com|paypal\.com|accounts\.google\.|appleid\.apple\.|youtube\.com|youtu\.be|vimeo\.com|github\.com)/i;
    const AD_CTA_RE = /\b(play now|start now|install now|download now|claim now|watch now|continue|open app)\b/i;

    let lastAction = {
        time: 0,
        target: null,
        anchor: null,
        anchorHref: "",
        anchorTarget: "",
        isRealNavAnchor: false,
        isClose: false,
        isAdContainer: false,
        isInteractive: false
    };

    const shadowRootsByHost = new WeakMap();
    const trackedShadowHosts = new Set();

    function safeClassString(el) {
        if (!el) return "";
        if (typeof el.className === "string") return el.className;
        if (el.className && typeof el.className.baseVal === "string") return el.className.baseVal;
        return "";
    }

    function resolveURL(raw) {
        if (!raw || typeof raw !== "string") return "";
        try {
            return new URL(raw, window.location.href).href;
        } catch (_) {
            return raw;
        }
    }

    function isSameOrigin(urlString) {
        if (!urlString || urlString === "about:blank") return false;
        try {
            const parsed = new URL(urlString, window.location.href);
            return parsed.origin === window.location.origin;
        } catch (_) {
            return false;
        }
    }

    function isAdURL(urlString) {
        if (!urlString || typeof urlString !== "string") return false;
        if (AD_URL_RE.test(urlString)) return true;
        if (!isSameOrigin(urlString)) {
            try {
                const parsed = new URL(resolveURL(urlString));
                if (ROTATING_AD_SCRIPT_PATH_RE.test(parsed.pathname || "")) {
                    return true;
                }
            } catch (_) {}
        }
        return false;
    }

    function isAuthURL(urlString) {
        if (!urlString || typeof urlString !== "string") return false;
        return AUTH_OR_PAYMENT_RE.test(urlString);
    }

    function createDummyWindow(urlString) {
        const stubLocation = {
            href: urlString || "about:blank",
            assign: function () {},
            replace: function () {}
        };
        return {
            closed: false,
            close: function () { this.closed = true; },
            focus: function () {},
            blur: function () {},
            postMessage: function () {},
            opener: null,
            location: stubLocation,
            document: {
                open: function () { return this; },
                write: function () {},
                close: function () {}
            }
        };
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

    function isTransparentOverlay(el) {
        if (!el || el.nodeType !== 1) return false;
        const tag = el.tagName;
        if (tag === "HTML" || tag === "BODY" || tag === "MAIN" || tag === "NAV" || tag === "HEADER") return false;
        try {
            const cs = window.getComputedStyle(el);
            if (cs.position !== "fixed" && cs.position !== "absolute") return false;
            const z = parseInt(cs.zIndex, 10);
            if (!Number.isFinite(z) || z < 999) return false;
            const rect = el.getBoundingClientRect();
            const coversWide = rect.width >= window.innerWidth * 0.35 && rect.height >= window.innerHeight * 0.35;
            if (!coversWide) return false;

            const textLen = (el.textContent || "").trim().length;
            if (textLen > 0 || el.querySelector("video, canvas, form, input, img, svg")) return false;

            const opacity = parseFloat(cs.opacity);
            const nearZeroOpacity = Number.isFinite(opacity) && opacity <= 0.15;
            if (nearZeroOpacity || isNearTransparentBackground(cs.backgroundColor || "")) {
                return true;
            }

            // Empty viewport-covering clickjack shield wrapping (or being) a _blank link
            if (tag === "A" && (el.getAttribute("target") || "").toLowerCase() === "_blank") {
                return true;
            }
            if (el.querySelector && el.querySelector("a[target='_blank']")) {
                return true;
            }
        } catch (_) {}
        return false;
    }

    function isAdContainerElement(startEl) {
        let el = startEl;
        let steps = 0;
        while (el && el.nodeType === 1 && steps < 7) {
            const tag = el.tagName;
            if (tag === "HTML" || tag === "BODY") break;
            const cls = safeClassString(el);
            if (cls.includes("pum-overlay") || cls.includes("pum-modal") || cls.includes("jjfyuls")) {
                return el;
            }
            if (el.getAttribute && el.getAttribute("data-kickthead-ad") === "1") {
                return el;
            }
            if (isTransparentOverlay(el)) {
                return el;
            }
            try {
                const cs = window.getComputedStyle(el);
                const z = parseInt(cs.zIndex, 10);
                if (cs.position === "fixed" && Number.isFinite(z) && z >= 999) {
                    const rect = el.getBoundingClientRect();
                    if (rect.width > 120 && rect.width < 760 && rect.height > 60 && rect.height < 560) {
                        if (!el.querySelector("input[type='password'], input[type='email'], video")) {
                            const txt = (el.textContent || "").trim();
                            if (txt.length > 0 && txt.length < 450 && (hasStandaloneAdBadge(el) || AD_CTA_RE.test(txt))) {
                                return el;
                            }
                        }
                    }
                }
            } catch (_) {}
            el = el.parentElement;
            steps += 1;
        }
        return null;
    }

    function isCloseControl(startEl) {
        let el = startEl;
        let steps = 0;
        while (el && el.nodeType === 1 && steps < 4) {
            const tag = el.tagName;
            if (tag === "HTML" || tag === "BODY") break;
            const aria = el.getAttribute ? (el.getAttribute("aria-label") || "") : "";
            const title = el.getAttribute ? (el.getAttribute("title") || "") : "";
            const id = el.id || "";
            const cls = safeClassString(el);
            if (/\b(close|dismiss)\b|pum-close/i.test(`${aria} ${title} ${id} ${cls}`)) {
                return true;
            }
            const text = (el.textContent || "").trim();
            if (text.length > 0 && text.length <= 5 && /^[×✕✖xX]$/.test(text)) {
                return true;
            }
            el = el.parentElement;
            steps += 1;
        }
        return false;
    }

    function isInteractiveElement(startEl) {
        let el = startEl;
        let steps = 0;
        while (el && el.nodeType === 1 && steps < 5) {
            const tag = el.tagName;
            if (tag === "A" || tag === "BUTTON" || tag === "INPUT" || tag === "SELECT" || tag === "SUMMARY") {
                return true;
            }
            if (el.getAttribute) {
                const role = el.getAttribute("role");
                if (role === "button" || role === "link" || role === "menuitem") return true;
            }
            el = el.parentElement;
            steps += 1;
        }
        return false;
    }

    function removeOverlayElement(el) {
        if (!el) return;
        try {
            el.setAttribute("data-kickthead-ad", "1");
            el.style.setProperty("display", "none", "important");
            el.style.setProperty("pointer-events", "none", "important");
            el.remove();
        } catch (_) {}
    }

    function recordUserAction(event) {
        const target = event.target;
        const anchor = target && typeof target.closest === "function" ? target.closest("a[href]") : null;
        const rawAnchorHref = anchor ? (anchor.getAttribute("href") || "").trim() : "";
        const isRealNavAnchor = Boolean(
            anchor &&
            rawAnchorHref &&
            rawAnchorHref !== "#" &&
            !/^javascript:/i.test(rawAnchorHref)
        );
        const adContainer = isAdContainerElement(target);
        lastAction = {
            time: Date.now(),
            target,
            anchor,
            anchorHref: anchor ? resolveURL(rawAnchorHref || anchor.href) : "",
            anchorTarget: anchor ? (anchor.getAttribute("target") || "").toLowerCase() : "",
            isRealNavAnchor,
            isClose: isCloseControl(target),
            isAdContainer: Boolean(adContainer),
            isInteractive: isInteractiveElement(target)
        };

        if (!enabled) return;

        // If a fullscreen invisible clickjack shield intercepts pointerdown/mousedown,
        // strip it immediately so the subsequent click lands on the real page link underneath.
        if ((event.type === "pointerdown" || event.type === "mousedown") && adContainer && isTransparentOverlay(adContainer)) {
            event.preventDefault();
            event.stopImmediatePropagation();
            removeOverlayElement(adContainer);
            return;
        }

        // Neutralize real <a target="_blank"> clicks inside floating ad cards, transparent
        // clickjack shields, or close buttons that wrap an ad redirect link.
        if (event.type === "click" || event.type === "auxclick") {
            if (adContainer) {
                event.preventDefault();
                event.stopImmediatePropagation();
                removeOverlayElement(adContainer);
                return;
            }
            if (anchor) {
                const href = lastAction.anchorHref;
                if (isAdURL(href) || (lastAction.isClose && !isSameOrigin(href))) {
                    event.preventDefault();
                    event.stopImmediatePropagation();
                }
            }
        }
    }

    window.addEventListener("pointerdown", recordUserAction, true);
    window.addEventListener("mousedown", recordUserAction, true);
    window.addEventListener("click", recordUserAction, true);
    window.addEventListener("auxclick", recordUserAction, true);

    function shouldBlockNavigation(rawURL, options) {
        if (!enabled) return false;
        const opts = options || {};
        const resolved = resolveURL(rawURL);

        if (isAdURL(resolved)) return true;
        if (isAuthURL(resolved)) return false;

        const now = Date.now();
        const hasRecentGesture = now - lastAction.time <= 1200;

        if (!hasRecentGesture) return true;
        if (lastAction.isClose || lastAction.isAdContainer) return true;

        const sameOrigin = isSameOrigin(resolved);

        // If user clicked a real <a href="..."> link and a script tries to hijack that click
        // to open a different external domain (regardless of target="_blank" or not), block it.
        if (lastAction.isRealNavAnchor && lastAction.anchor !== opts.anchorElement) {
            if (!sameOrigin && resolved !== lastAction.anchorHref) {
                return true;
            }
            if (lastAction.anchorTarget !== "_blank" && !sameOrigin) {
                return true;
            }
            if (opts.anchorElement && !sameOrigin) {
                return true;
            }
        }

        // Non-interactive background click opening a cross-origin tab is a classic popunder.
        if (!lastAction.isInteractive && !sameOrigin) {
            return true;
        }

        // Detached/programmatic <a target="_blank">.click() opening external URL
        if (opts.isDetachedAnchor && !sameOrigin) {
            return true;
        }

        if ((!rawURL || rawURL === "about:blank") && !sameOrigin) {
            return true;
        }

        return false;
    }

    function patchWindowOpen(win) {
        if (!win) return;
        try {
            const nativeOpen = win.open;
            if (typeof nativeOpen === "function" && !nativeOpen.__kicktheadPatched) {
                const guardedOpen = function (url, target, features) {
                    if (shouldBlockNavigation(url, {})) {
                        return createDummyWindow(resolveURL(url));
                    }
                    return nativeOpen.apply(this, arguments);
                };
                guardedOpen.__kicktheadPatched = true;
                win.open = guardedOpen;
            }
        } catch (_) {}
    }

    // 1. Guard window.open
    patchWindowOpen(window);

    // 2. Guard synthetic HTMLAnchorElement.prototype.click() popunders
    try {
        const nativeAnchorClick = HTMLAnchorElement.prototype.click;
        HTMLAnchorElement.prototype.click = function () {
            const href = this.getAttribute("href") || this.href || "";
            if (
                !this.hasAttribute("download") &&
                !/^(blob:|data:|mailto:|tel:|#)/i.test(href)
            ) {
                const target = (this.getAttribute("target") || "").toLowerCase();
                if (target === "_blank" || !this.isConnected) {
                    if (shouldBlockNavigation(href, {
                        anchorElement: this,
                        isDetachedAnchor: !this.isConnected
                    })) {
                        return;
                    }
                }
            }
            return nativeAnchorClick.apply(this, arguments);
        };
    } catch (_) {}

    // 3. Guard synthetic dispatchEvent(MouseEvent) on anchor elements
    try {
        const nativeDispatchEvent = EventTarget.prototype.dispatchEvent;
        EventTarget.prototype.dispatchEvent = function (event) {
            if (
                enabled &&
                this instanceof HTMLAnchorElement &&
                event &&
                (event.type === "click" || event.type === "mousedown" || event.type === "mouseup")
            ) {
                const href = this.getAttribute("href") || this.href || "";
                if (
                    !this.hasAttribute("download") &&
                    !/^(blob:|data:|mailto:|tel:|#)/i.test(href)
                ) {
                    const target = (this.getAttribute("target") || "").toLowerCase();
                    if (target === "_blank" || !this.isConnected) {
                        if (shouldBlockNavigation(href, {
                            anchorElement: this,
                            isDetachedAnchor: !this.isConnected
                        })) {
                            return false;
                        }
                    }
                }
            }
            return nativeDispatchEvent.apply(this, arguments);
        };
    } catch (_) {}

    // 4. Guard programmatic <form target="_blank">.submit() popunders
    try {
        const nativeFormSubmit = HTMLFormElement.prototype.submit;
        HTMLFormElement.prototype.submit = function () {
            const target = (this.getAttribute("target") || "").toLowerCase();
            if (target === "_blank" || !this.isConnected) {
                const action = this.getAttribute("action") || this.action || "";
                if (shouldBlockNavigation(action, { isDetachedAnchor: !this.isConnected })) {
                    return;
                }
            }
            return nativeFormSubmit.apply(this, arguments);
        };
    } catch (_) {}

    // 5. Intercept rotating ad-SDK <script> / ad <iframe> DOM injections before Safari fetches them
    function shouldBlockInsertedElement(node) {
        if (!enabled || !node || node.nodeType !== 1) return false;
        const tag = node.tagName;
        if (tag === "SCRIPT") {
            const src = node.getAttribute("src") || node.src || "";
            if (isAdURL(src)) {
                try {
                    node.type = "javascript/blocked";
                    node.removeAttribute("src");
                } catch (_) {}
                return true;
            }
        } else if (tag === "IFRAME") {
            const src = node.getAttribute("src") || node.src || "";
            const cls = safeClassString(node);
            if (isAdURL(src) || cls.includes("jjfyuls")) {
                return true;
            }
            if (!TRUSTED_IFRAME_RE.test(src)) {
                try {
                    if (node.style && node.style.position === "fixed" && parseInt(node.style.zIndex, 10) >= 999999) {
                        return true;
                    }
                } catch (_) {}
            }
        }
        return false;
    }

    function guardInsertedIframe(node) {
        if (!node || node.nodeType !== 1 || node.tagName !== "IFRAME") return;
        try {
            if (node.contentWindow) patchWindowOpen(node.contentWindow);
        } catch (_) {}
    }

    try {
        const nativeAppendChild = Node.prototype.appendChild;
        Node.prototype.appendChild = function (node) {
            if (shouldBlockInsertedElement(node)) {
                return node;
            }
            const res = nativeAppendChild.apply(this, arguments);
            guardInsertedIframe(node);
            return res;
        };

        const nativeInsertBefore = Node.prototype.insertBefore;
        Node.prototype.insertBefore = function (node, ref) {
            if (shouldBlockInsertedElement(node)) {
                return node;
            }
            const res = nativeInsertBefore.apply(this, arguments);
            guardInsertedIframe(node);
            return res;
        };
    } catch (_) {}

    // 6. Track Shadow DOM hosts (including mode: "closed") to catch hidden in-page push ad cards
    try {
        const nativeAttachShadow = Element.prototype.attachShadow;
        if (typeof nativeAttachShadow === "function") {
            Element.prototype.attachShadow = function (init) {
                const root = nativeAttachShadow.apply(this, arguments);
                try {
                    shadowRootsByHost.set(this, root);
                    trackedShadowHosts.add(this);
                } catch (_) {}
                return root;
            };
        }
    } catch (_) {}

    function sweepShadowAdHosts() {
        if (!enabled || trackedShadowHosts.size === 0) return;
        for (const host of trackedShadowHosts) {
            if (!host.isConnected) {
                trackedShadowHosts.delete(host);
                continue;
            }
            const root = shadowRootsByHost.get(host);
            if (!root) continue;
            try {
                const text = (root.textContent || "").trim();
                if (!text || text.length > 500) continue;
                const cs = window.getComputedStyle(host);
                const z = parseInt(cs.zIndex, 10);
                const isFloating = cs.position === "fixed" || (Number.isFinite(z) && z >= 9999);
                if (isFloating && (hasStandaloneAdBadge(root) || AD_CTA_RE.test(text))) {
                    host.style.setProperty("display", "none", "important");
                    host.remove();
                    trackedShadowHosts.delete(host);
                }
            } catch (_) {}
        }
    }

    setInterval(sweepShadowAdHosts, 500);
})();
