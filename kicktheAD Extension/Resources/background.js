// background.js
// Syncs compiled rules from the kicktheAD macOS app via native messaging
// and applies them using Safari's Declarative Net Request API.

const NATIVE_HOST = "com.saicharan.kicktheAD.kicktheAD";
const STORAGE_KEY = "kicktheAD_cached_payload";
const APPLIED_VERSION_KEY = "kicktheAD_applied_version_v2";
const SYNC_ALARM = "kicktheAD_sync_alarm";

let currentPayload = null;
let lastAppliedKey = null;
let lastNativeSyncAt = 0;
let activeSyncPromise = null;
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

function buildEffectiveRules(payload) {
    const maxRules =
        (browser.declarativeNetRequest &&
            (browser.declarativeNetRequest.MAX_NUMBER_OF_DYNAMIC_AND_SESSION_RULES ||
             browser.declarativeNetRequest.MAX_NUMBER_OF_DYNAMIC_RULES)) ||
        5000;

    const rawRules = Array.isArray(payload.rules) ? payload.rules : [];
    const baseRules = payload.masterEnabled
        ? rawRules.filter((r) => r && r.priority !== 900 && r.priority !== 1000)
        : [];

    const pausedDomains = Array.isArray(payload.pausedDomains) ? payload.pausedDomains : [];
    const blockedDomains = Array.isArray(payload.blockedDomains) ? payload.blockedDomains : [];

    const usedIDs = new Set();
    const sanitizedBase = [];
    let maxID = 0;

    for (const rule of baseRules) {
        const clean = sanitizeRule(rule);
        if (!usedIDs.has(clean.id)) {
            usedIDs.add(clean.id);
            if (clean.id > maxID) maxID = clean.id;
            sanitizedBase.push(clean);
        }
    }

    const customRules = [];
    let nextID = maxID + 1;

    if (payload.masterEnabled) {
        for (const domain of pausedDomains) {
            const normalized = normalizeDomain(domain);
            if (!normalized) continue;
            while (usedIDs.has(nextID)) nextID += 1;
            usedIDs.add(nextID);
            customRules.push({
                id: nextID++,
                priority: 1000,
                action: { type: "allowAllRequests" },
                condition: {
                    urlFilter: `||${normalized}^`,
                    resourceTypes: ["main_frame"]
                }
            });
        }
    }

    for (const domain of blockedDomains) {
        const normalized = normalizeDomain(domain);
        if (!normalized) continue;
        while (usedIDs.has(nextID)) nextID += 1;
        usedIDs.add(nextID);
        customRules.push({
            id: nextID++,
            priority: 900,
            action: { type: "block" },
            condition: {
                urlFilter: `||${normalized}^`,
                resourceTypes: ["main_frame", "sub_frame", "xmlhttprequest", "script", "image"]
            }
        });
    }

    const remainingBudget = Math.max(0, maxRules - customRules.length);
    return customRules.concat(sanitizedBase.slice(0, remainingBudget));
}

async function applyDeclarativeRules(payload) {
    if (!browser.declarativeNetRequest) return;
    try {
        const existing = await browser.declarativeNetRequest.getDynamicRules();
        const removeRuleIds = existing.map((r) => r.id);
        const addRules = buildEffectiveRules(payload);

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

function getPayloadKey(payload) {
    if (!payload) return "";
    const ver = payload.version ?? 0;
    const ruleCount = Array.isArray(payload.rules) ? payload.rules.length : 0;
    const pausedCount = Array.isArray(payload.pausedDomains) ? payload.pausedDomains.length : 0;
    const blockedCount = Array.isArray(payload.blockedDomains) ? payload.blockedDomains.length : 0;
    return `${ver}:${ruleCount}:${pausedCount}:${blockedCount}:${payload.masterEnabled ? 1 : 0}`;
}

async function getStoredAppliedKey() {
    if (lastAppliedKey !== null) return lastAppliedKey;
    try {
        const stored = await browser.storage.local.get(APPLIED_VERSION_KEY);
        if (stored && typeof stored[APPLIED_VERSION_KEY] === "string") {
            lastAppliedKey = stored[APPLIED_VERSION_KEY];
            return lastAppliedKey;
        }
    } catch (_) {}
    return "";
}

async function setStoredAppliedKey(key) {
    lastAppliedKey = key;
    try {
        await browser.storage.local.set({ [APPLIED_VERSION_KEY]: key });
    } catch (_) {}
}

async function performSync(force) {
    try {
        const response = await browser.runtime.sendNativeMessage(NATIVE_HOST, { action: "getConfig" });
        lastNativeSyncAt = Date.now();
        if (response && response.ok && response.payload) {
            const payload = response.payload;
            currentPayload = payload;
            await browser.storage.local.set({ [STORAGE_KEY]: payload });

            const appliedKey = await getStoredAppliedKey();
            const incomingKey = getPayloadKey(payload);
            if (force || incomingKey !== appliedKey) {
                await applyDeclarativeRules(payload);
                await setStoredAppliedKey(incomingKey);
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
            const appliedKey = await getStoredAppliedKey();
            const cachedKey = getPayloadKey(currentPayload);
            if (force || cachedKey !== appliedKey) {
                await applyDeclarativeRules(currentPayload);
                await setStoredAppliedKey(cachedKey);
            }
            await updateBadge(currentPayload);
        }
    }
    return currentPayload;
}

function syncFromNative(force = false) {
    if (activeSyncPromise) {
        if (!force) return activeSyncPromise;
        return activeSyncPromise.then(() => syncFromNative(true));
    }
    activeSyncPromise = performSync(force).finally(() => {
        activeSyncPromise = null;
    });
    return activeSyncPromise;
}

async function ensurePayload(refreshIfStale = false) {
    if (!currentPayload) {
        return syncFromNative(false);
    }
    if (refreshIfStale && Date.now() - lastNativeSyncAt > 2000) {
        return syncFromNative(false);
    }
    return currentPayload;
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
        const isTopFrame = !sender || sender.frameId === 0;
        return ensurePayload(isTopFrame).then((payload) => {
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
syncFromNative(false);
