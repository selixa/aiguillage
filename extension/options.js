const HOST = "app.aiguillage.host";
const ask = (m) => new Promise((res, rej) => chrome.runtime.sendNativeMessage(HOST, m, (r) =>
  chrome.runtime.lastError ? rej(chrome.runtime.lastError.message) : res(r)));
const t = (k, ...a) => chrome.i18n.getMessage(k, a);
document.getElementById("title").textContent = t("optTitle");
(async () => {
  const sel = document.getElementById("p"), st = document.getElementById("s");
  try {
    const { profiles } = await ask({ type: "profiles" });
    const { profileDir } = await chrome.storage.local.get("profileDir");
    const info = await chrome.identity.getProfileUserInfo({ accountStatus: "ANY" });
    const auto = profiles.find((p) => info.email && p.email.toLowerCase() === info.email.toLowerCase());
    sel.add(new Option(auto ? t("optAuto", auto.name) : t("optAutoNone"), ""));
    profiles.forEach((p) => sel.add(new Option(p.email ? `${p.name} (${p.email})` : p.name, p.dir)));
    sel.value = profileDir ?? "";
    sel.onchange = async () => {
      if (sel.value) await chrome.storage.local.set({ profileDir: sel.value });
      else await chrome.storage.local.remove("profileDir");
      st.textContent = t("optSaved");
    };
    if (!auto && !profileDir) st.textContent = t("optPick");
  } catch (e) { st.textContent = t("optNoBridge", String(e)); }
})();
