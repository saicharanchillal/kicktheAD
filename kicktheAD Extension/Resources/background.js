// background.js
// Syncs compiled rules from the kicktheAD macOS app via native messaging
// and applies them using Safari's Declarative Net Request API.

const NATIVE_HOST = "com.saicharan.kicktheAD.kicktheAD";
const STORAGE_KEY = "kicktheAD_cached_payload";
const SYNC_ALARM = "kicktheAD_sync_alarm";

let currentPayload = null;
let lastAppliedVersion = -1;
let sessionBlockedCount = 0;

function normalizeDomain(raw) {
    if (!raw) return "";
    let d = raw.trim().toLowerCase();
    d = d.replace(/^https?:\/\//, "").replace(/^www\./, "");
    const slash = d.indexOf("/");
    if (slash !== -1) d = d.slice(0, slash);
    const colon = d.indexOf(":");
    if (colon !== -1) d = d.slice(0, colon);
    return d.replace(/^\.+|\.+$/g, "");
}

function hostMatchesDomain(hostname, domain) {
    const host = normalizeDomain(hostname);
    const target = normalizeDomain(domain);
    if (!host || !target) return false;
    return host === target || host.endsWith("." + target);
}

function sanitizeRule(rule) {
    const condition = {};
    if (rule.condition) {
        for (const [key, value] of Object.entries(rule.condition)) {
            if (value !== null && value !== undefined) {
                if (Array.isArray(value) && value.length === 0) continue;
                condition[key] = value;
            }
        }
    }
    return {
        id: rule.id,
        priority: rule.priority || 1,
        action: { type: rule.action.type },
        condition
    };
}

async function applyDeclarativeRules(payload) {
    if (!browser.declarativeNetRequest) return;
    try {
        const existing = await browser.declarativeNetRequest.getDynamicRules();
        const removeRuleIds = existing.map((r) => r.id);

        const rawRules = Array.isArray(payload.rules) ? payload.rules : [];
        const addRules = rawRules.slice(0, 29000).map(sanitizeRule);

        // Safari handles moderate batches smoothly; clear first then add in chunks,
        // isolating any rejected chunk so a single bad rule cannot drop the whole ruleset.
        if (removeRuleIds.length > 0 && addRules.length > 1000) {
            await browser.declarativeNetRequest.updateDynamicRules({ removeRuleIds });
            const chunkSize = 500;
            for (let i = 0; i < addRules.length; i += chunkSize) {
                const chunk = addRules.slice(i, i + chunkSize);
                try {
                    await browser.declarativeNetRequest.updateDynamicRules({ addRules: chunk });
                } catch (chunkErr) {
                    console.warn("kicktheAD: retrying rule chunk individually", chunkErr);
                    for (const rule of chunk) {
                        try {
                            await browser.declarativeNetRequest.updateDynamicRules({ addRules: [rule] });
                        } catch (singleErr) {
                            console.warn("kicktheAD: skipped invalid rule", rule.id, singleErr);
                        }
                    }
                }
            }
        } else {
            try {
                await browser.declarativeNetRequest.updateDynamicRules({
                    removeRuleIds,
                    addRules
                });
            } catch (batchErr) {
                console.warn("kicktheAD: batch update failed, applying rules individually", batchErr);
                await browser.declarativeNetRequest.updateDynamicRules({ removeRuleIds });
                for (const rule of addRules) {
                    try {
                        await browser.declarativeNetRequest.updateDynamicRules({ addRules: [rule] });
                    } catch (singleErr) {
                        console.warn("kicktheAD: skipped invalid rule", rule.id, singleErr);
                    }
                }
            }
        }
    } catch (err) {
        console.error("kicktheAD: failed to update declarative rules", err);
    }
}

async function updateBadge(payload) {
    if (!browser.action) return;
    try {
        if (!payload || !payload.masterEnabled) {
            await browser.action.setBadgeText({ text: "OFF" });
            await browser.action.setBadgeBackgroundColor({ color: "#6e6e73" });
            return;
        }
        if (payload.showBadgeCount === false) {
            await browser.action.setBadgeText({ text: "" });
            return;
        }
        const count = sessionBlockedCount > 0
            ? String(sessionBlockedCount)
            : (payload.stats && payload.stats.totalNetworkRules ? String(payload.stats.totalNetworkRules) : "");
        const display = count.length > 4 ? `${Math.floor(Number(count) / 1000)}k` : count;
        await browser.action.setBadgeText({ text: display });
        await browser.action.setBadgeBackgroundColor({ color: "#ff141f" });
    } catch (err) {
        console.warn("kicktheAD: badge update skipped", err);
    }
}

async function syncFromNative(force = false) {
    try {
        const response = await browser.runtime.sendNativeMessage(NATIVE_HOST, { action: "getConfig" });
        if (response && response.ok && response.payload) {
            const payload = response.payload;
            currentPayload = payload;
            await browser.storage.local.set({ [STORAGE_KEY]: payload });

            if (force || payload.version !== lastAppliedVersion) {
                lastAppliedVersion = payload.version ?? 0;
                await applyDeclarativeRules(payload);
            }
            await updateBadge(payload);
            return payload;
        }
    } catch (err) {
        console.warn("kicktheAD: native sync failed, falling back to cache", err);
    }

    if (!currentPayload) {
        const stored = await browser.storage.local.get(STORAGE_KEY);
        if (stored && stored[STORAGE_KEY]) {
            currentPayload = stored[STORAGE_KEY];
            await applyDeclarativeRules(currentPayload);
            await updateBadge(currentPayload);
        }
    }
    return currentPayload;
}

async function ensurePayload() {
    if (currentPayload) return currentPayload;
    return syncFromNative(false);
}

function getSiteStatus(payload, hostname) {
    if (!payload) return { mode: "protected", isPaused: false, isBlocked: false, customCSS: "" };
    const paused = (payload.pausedDomains || []).some((d) => hostMatchesDomain(hostname, d));
    const blocked = (payload.blockedDomains || []).some((d) => hostMatchesDomain(hostname, d));
    const customMatch = (payload.customSiteCSS || []).find((entry) => hostMatchesDomain(hostname, entry.domain));

    if (blocked) {
        return { mode: "blocked", isPaused: false, isBlocked: true, customCSS: "" };
    }
    if (paused) {
        return { mode: "paused", isPaused: true, isBlocked: false, customCSS: "" };
    }
    return {
        mode: customMatch ? "custom" : "protected",
        isPaused: false,
        isBlocked: false,
        customCSS: customMatch ? customMatch.css : ""
    };
}

// Optional blocked request counter (supported in Safari 16+)
if (browser.declarativeNetRequest && browser.declarativeNetRequest.onRuleMatchedDebug) {
    try {
        browser.declarativeNetRequest.onRuleMatchedDebug.addListener(() => {
            sessionBlockedCount += 1;
            if (currentPayload) updateBadge(currentPayload);
        });
    } catch (_) {
        // Ignore if not available in this Safari context
    }
}

// Lifecycle & periodic sync
browser.runtime.onInstalled.addListener(() => {
    browser.alarms.create(SYNC_ALARM, { periodInMinutes: 1 });
    syncFromNative(true);
});

browser.runtime.onStartup.addListener(() => {
    browser.alarms.create(SYNC_ALARM, { periodInMinutes: 1 });
    syncFromNative(true);
});

browser.alarms.onAlarm.addListener((alarm) => {
    if (alarm.name === SYNC_ALARM) {
        syncFromNative(false);
    }
});

// Keep config reasonably fresh when user switches tabs
browser.tabs.onActivated.addListener(() => {
    syncFromNative(false);
});

// Message handling for content scripts & toolbar popup
browser.runtime.onMessage.addListener((request, sender) => {
    if (!request || !request.action) return Promise.resolve({ ok: false });

    if (request.action === "getPageConfig") {
        return ensurePayload().then((payload) => {
            const hostname = request.hostname || "";
            const site = getSiteStatus(payload, hostname);
            const active = Boolean(payload && payload.masterEnabled && !site.isPaused && !site.isBlocked);
            const combinedCSS = [
                active && payload.globalCSS ? payload.globalCSS : "",
                active && site.customCSS ? site.customCSS : ""
            ].filter(Boolean).join("\n");

            return {
                ok: true,
                enabled: active,
                blockAds: Boolean(active && payload.blockAds !== false),
                isPaused: site.isPaused,
                isBlocked: site.isBlocked,
                css: combinedCSS,
                bypassAntiAdblock: Boolean(active && payload.bypassAntiAdblock),
                hideCookiePrompts: Boolean(active && payload.hideCookiePrompts),
                hidePopups: Boolean(active && payload.hidePopups)
            };
        });
    }

    if (request.action === "getPopupState") {
        return syncFromNative(false).then((payload) => {
            const hostname = normalizeDomain(request.hostname || "");
            const site = getSiteStatus(payload, hostname);
            return {
                ok: true,
                masterEnabled: Boolean(payload ? payload.masterEnabled : true),
                hostname,
                siteMode: site.mode,
                networkRules: payload && payload.stats ? (payload.stats.totalNetworkRules || 0) : 0,
                cssSelectors: payload && payload.stats ? (payload.stats.totalCSSSelectors || 0) : 0,
                blockedThisSession: sessionBlockedCount,
                reloadTabsOnChange: Boolean(payload && payload.reloadTabsOnChange)
            };
        });
    }

    if (request.action === "setMasterEnabled") {
        const enabled = Boolean(request.enabled);
        return browser.runtime
            .sendNativeMessage(NATIVE_HOST, { action: "setMasterEnabled", enabled })
            .catch(() => null)
            .then(async () => {
                if (currentPayload) {
                    currentPayload.masterEnabled = enabled;
                    currentPayload.version = (currentPayload.version || 0) + 1;
                    await browser.storage.local.set({ [STORAGE_KEY]: currentPayload });
                    await updateBadge(currentPayload);
                }
                return syncFromNative(true);
            })
            .then((payload) => ({ ok: true, masterEnabled: Boolean(payload && payload.masterEnabled) }));
    }

    if (request.action === "setSiteRule") {
        const domain = normalizeDomain(request.domain || "");
        const mode = request.mode || "clear";
        return browser.runtime
            .sendNativeMessage(NATIVE_HOST, { action: "setSiteRule", domain, mode })
            .catch(() => null)
            .then(async () => {
                const payload = await syncFromNative(true);
                return {
                    ok: true,
                    domain,
                    mode,
                    reloadTabsOnChange: Boolean(payload && payload.reloadTabsOnChange)
                };
            });
    }

    if (request.action === "forceSync") {
        return syncFromNative(true).then((payload) => ({
            ok: true,
            networkRules: payload && payload.stats ? (payload.stats.totalNetworkRules || 0) : 0
        }));
    }

    return Promise.resolve({ ok: false });
});

// Initial sync on load
syncFromNative(true);
