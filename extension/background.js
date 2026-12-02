const HOST = "app.aiguillage.host";
const ask = (msg) => new Promise((res, rej) =>
  chrome.runtime.sendNativeMessage(HOST, msg, (r) =>
    chrome.runtime.lastError ? rej(chrome.runtime.lastError.message) : res(r)));

// Profile this extension runs in: manual choice, otherwise the signed-in Chrome account email.
let meCache = null;
async function myProfile() {
  const { profileDir } = await chrome.storage.local.get("profileDir");
  if (profileDir) return profileDir;
  if (meCache) return meCache;
  const info = await chrome.identity.getProfileUserInfo({ accountStatus: "ANY" });
  if (!info.email) return null;
  const { profiles } = await ask({ type: "profiles" });
  meCache = profiles.find((p) => p.email.toLowerCase() === info.email.toLowerCase())?.dir ?? null;
  return meCache;
}
chrome.storage.onChanged.addListener(() => { meCache = null; });

// Where should this URL go? → target profile, or null to stay here.
async function target(url) {
  const [route, me] = await Promise.all([ask({ type: "route", url }), myProfile()]);
  return route.matched && me && route.profile !== me ? route.profile : null;
}

const recent = new Map(); // loop guard: URL → time of last redirect
const recentlySent = (url) => Date.now() - (recent.get(url) ?? 0) < 10000;
async function send(url, profile) {
  recent.set(url, Date.now());
  return (await ask({ type: "open", url, profile })).ok;
}

// 1) Link opened in a NEW tab: act as soon as it is created, before anything loads.
chrome.webNavigation.onCreatedNavigationTarget.addListener(async (d) => {
  if (!/^https?:/.test(d.url) || recentlySent(d.url)) return;
  try {
    const p = await target(d.url);
    if (p && (await send(d.url, p))) await chrome.tabs.remove(d.tabId);
  } catch (e) { console.warn("Aiguillage:", e); }
});

// 2) Link clicked in the current tab: the decision is prepared as soon as navigation starts,
//    then applied at commit, once we know it really was a link click.
const pending = new Map(); // tabId → { url, promise }
chrome.webNavigation.onBeforeNavigate.addListener((d) => {
  if (d.frameId !== 0 || !/^https?:/.test(d.url)) return;
  pending.set(d.tabId, { url: d.url, promise: target(d.url).catch(() => null) });
});

chrome.webNavigation.onCommitted.addListener(async (d) => {
  if (d.frameId !== 0) return;
  const job = pending.get(d.tabId);
  pending.delete(d.tabId);
  if (!job || d.transitionType !== "link" || recentlySent(job.url)) return; // not a typed URL, nor a bookmark
  try {
    const p = await job.promise;
    if (!p || !(await send(job.url, p))) return;
    const tab = await chrome.tabs.get(d.tabId);
    if (tab.openerTabId !== undefined) await chrome.tabs.remove(d.tabId);
    else await chrome.tabs.goBack(d.tabId).catch(() => chrome.tabs.remove(d.tabId));
  } catch (e) { console.warn("Aiguillage:", e); }
});
