// anti_adblock.js
// Lightweight, safe anti-adblock detection bypass injected into MAIN world
// only when the user enables "Bypass Anti-Adblock".

(function () {
    "use strict";

    const safeDefines = [
        ["canRunAds", true],
        ["isAdBlockActive", false],
        ["adblockDetected", false],
        ["adBlockDetected", false],
        ["hasAdblock", false]
    ];

    for (const [prop, value] of safeDefines) {
        try {
            Object.defineProperty(window, prop, {
                get: () => value,
                set: () => {},
                configurable: true
            });
        } catch (_) {}
    }

    // Minimal no-op stubs for legacy adblock detector scripts
    if (typeof window.FuckAdBlock === "undefined") {
        const noop = function () { return this; };
        window.FuckAdBlock = function () {};
        window.FuckAdBlock.prototype = {
            onDetected: noop,
            onNotDetected: function (fn) {
                if (typeof fn === "function") {
                    setTimeout(fn, 10);
                }
                return this;
            },
            check: noop,
            emitEvent: noop,
            clearEvent: noop,
            setOption: noop
        };
        window.fuckAdBlock = new window.FuckAdBlock();
        window.blockAdBlock = window.fuckAdBlock;
    }
})();
