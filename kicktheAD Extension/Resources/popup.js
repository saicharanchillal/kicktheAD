// popup.js
// Quick controls for the active website inside the Safari toolbar popup.

const powerBtn = document.getElementById("powerBtn");
const siteDomainEl = document.getElementById("siteDomain");
const siteStatusEl = document.getElementById("siteStatus");
const statusDot = document.getElementById("statusDot");
const pauseSiteBtn = document.getElementById("pauseSiteBtn");
const blockSiteBtn = document.getElementById("blockSiteBtn");
const clearSiteBtn = document.getElementById("clearSiteBtn");
const ruleCountEl = document.getElementById("ruleCount");
const cssCountEl = document.getElementById("cssCount");
const syncBtn = document.getElementById("syncBtn");
const reloadBtn = document.getElementById("reloadBtn");

let activeTab = null;
let currentHostname = "";
let currentState = {
    masterEnabled: true,
    siteMode: "protected",
    reloadTabsOnChange: false
};

function extractHostname(urlString) {
    try {
        const parsed = new URL(urlString);
        if (parsed.protocol === "http:" || parsed.protocol === "https:") {
            return parsed.hostname.replace(/^www\./i, "").toLowerCase();
        }
    } catch (_) {}
    return "";
}

function renderState(state) {
    currentState = state;

    powerBtn.classList.toggle("active", Boolean(state.masterEnabled));
    ruleCountEl.textContent = String(state.networkRules ?? 0);
    cssCountEl.textContent = String(state.cssSelectors ?? 0);

    if (!currentHostname) {
        siteDomainEl.textContent = "Safari Page";
        siteStatusEl.textContent = state.masterEnabled ? "Protection active" : "Protection paused";
        statusDot.className = "status-dot " + (state.masterEnabled ? "protected" : "off");
        pauseSiteBtn.disabled = true;
        blockSiteBtn.disabled = true;
        clearSiteBtn.classList.add("hidden");
        return;
    }

    siteDomainEl.textContent = currentHostname;
    pauseSiteBtn.disabled = false;
    blockSiteBtn.disabled = false;

    if (state.siteMode === "blocked") {
        siteStatusEl.textContent = "Blocked by custom rule";
        statusDot.className = "status-dot blocked";
        pauseSiteBtn.textContent = "Pause instead";
        blockSiteBtn.classList.add("hidden");
        clearSiteBtn.classList.remove("hidden");
    } else if (state.siteMode === "paused") {
        siteStatusEl.textContent = "Paused on this site";
        statusDot.className = "status-dot paused";
        pauseSiteBtn.textContent = "Resume on this site";
        blockSiteBtn.classList.remove("hidden");
        clearSiteBtn.classList.remove("hidden");
    } else if (!state.masterEnabled) {
        siteStatusEl.textContent = "Global protection paused";
        statusDot.className = "status-dot off";
        pauseSiteBtn.textContent = "Pause on this site";
        blockSiteBtn.classList.remove("hidden");
        clearSiteBtn.classList.add("hidden");
    } else {
        siteStatusEl.textContent = state.siteMode === "custom" ? "Custom rules active" : "Protected";
        statusDot.className = "status-dot protected";
        pauseSiteBtn.textContent = "Pause on this site";
        blockSiteBtn.classList.remove("hidden");
        clearSiteBtn.classList.add("hidden");
    }
}

async function refresh() {
    try {
        const tabs = await browser.tabs.query({ active: true, currentWindow: true });
        activeTab = tabs && tabs[0] ? tabs[0] : null;
        currentHostname = activeTab && activeTab.url ? extractHostname(activeTab.url) : "";

        const state = await browser.runtime.sendMessage({
            action: "getPopupState",
            hostname: currentHostname
        });
        if (state && state.ok) {
            renderState(state);
        }
    } catch (err) {
        console.error("kicktheAD popup refresh error", err);
    }
}

async function maybeReloadTab() {
    if (currentState.reloadTabsOnChange && activeTab && activeTab.id !== undefined) {
        await browser.tabs.reload(activeTab.id);
    }
}

powerBtn.addEventListener("click", async () => {
    const next = !currentState.masterEnabled;
    await browser.runtime.sendMessage({ action: "setMasterEnabled", enabled: next });
    await refresh();
    await maybeReloadTab();
});

pauseSiteBtn.addEventListener("click", async () => {
    if (!currentHostname) return;
    const mode = currentState.siteMode === "paused" ? "clear" : "paused";
    await browser.runtime.sendMessage({ action: "setSiteRule", domain: currentHostname, mode });
    await refresh();
    await maybeReloadTab();
});

blockSiteBtn.addEventListener("click", async () => {
    if (!currentHostname) return;
    await browser.runtime.sendMessage({ action: "setSiteRule", domain: currentHostname, mode: "blocked" });
    await refresh();
    await maybeReloadTab();
});

clearSiteBtn.addEventListener("click", async () => {
    if (!currentHostname) return;
    await browser.runtime.sendMessage({ action: "setSiteRule", domain: currentHostname, mode: "clear" });
    await refresh();
    await maybeReloadTab();
});

syncBtn.addEventListener("click", async () => {
    syncBtn.textContent = "Syncing…";
    await browser.runtime.sendMessage({ action: "forceSync" });
    await refresh();
    syncBtn.textContent = "Sync Rules";
});

reloadBtn.addEventListener("click", async () => {
    if (activeTab && activeTab.id !== undefined) {
        await browser.tabs.reload(activeTab.id);
        window.close();
    }
});

refresh();
