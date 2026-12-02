# Chrome Web Store listing

Everything to paste into the developer dashboard. Visuals are in this folder.

## Package

`scripts/package-extension.sh` builds `build/aiguillage-extension.zip` (the dev-only `key` is
removed). The store ID (`homopjnnngpcphnkljcjnnpokmokdjim`) is already in
`Chrome.extensionIDs` (`Sources/AiguillageCore/Chrome.swift`); the app must be rebuilt with it, otherwise
the native host refuses the store version.

## Store listing

- **Name**: Aiguillage
- **Category**: Productivity
- **Language**: English (default) and French
- **Summary** (max 132 chars):
  - EN: Open links in the right Chrome profile, based on URL rules you define. Companion of the Aiguillage macOS app.
  - FR: Ouvre chaque lien dans le bon profil Chrome, selon tes règles d'URL. Compagnon de l'app macOS Aiguillage.
- **Privacy policy URL**: https://github.com/selixa/aiguillage/blob/main/PRIVACY.md
- **Homepage / support URL**: https://github.com/selixa/aiguillage
- **Graphics**: icon `extension/icons/icon-128.png`, small promo tile `store/promo-tile-440x280.png`,
  screenshot `store/screenshot-1-1280x800.png` (illustration; add real screenshots of the rules
  window and the menu if possible).

### Detailed description (EN)

Aiguillage sends every link to the right Chrome profile.

You use several Chrome profiles (work, personal, clients) and links keep opening in the wrong
one. Write simple rules such as "URLs starting with example.com open in my Work profile" and
forget about it.

This extension handles links you click inside Chrome. It is the companion of the free,
open-source Aiguillage app for macOS, which handles links clicked in every other app (Mail,
Slack, Notes…) once set as your default browser. **The app is required**: the extension
asks it which profile a link belongs to.

How it works
• Links and new tabs opened from a link are checked against your rules.
• If a rule points to another profile, the link opens there and the original tab is closed.
• No matching rule: nothing happens, the link stays where you are.
• URLs you type yourself are never redirected.

Privacy: no account, no tracking, no data leaves your Mac. Everything stays between Chrome and
the app installed on your computer.

Open source (MIT): https://github.com/selixa/aiguillage

### Description détaillée (FR)

Aiguillage envoie chaque lien dans le bon profil Chrome.

Tu utilises plusieurs profils Chrome (pro, perso, clients) et les liens s'ouvrent toujours dans
le mauvais ? Écris des règles simples du type « les URL qui commencent par example.com
s'ouvrent dans mon profil Pro » et n'y pense plus.

Cette extension gère les liens cliqués dans Chrome. Elle accompagne l'app macOS gratuite et
open source Aiguillage, qui gère les liens cliqués dans toutes les autres apps (Mail, Slack,
Notes…) une fois définie comme navigateur par défaut. **L'app est indispensable** : l'extension
lui demande à quel profil appartient un lien.

Fonctionnement
• Les liens et les nouveaux onglets ouverts depuis un lien sont comparés à tes règles.
• Si une règle désigne un autre profil, le lien s'y ouvre et l'onglet d'origine est fermé.
• Aucune règle ne correspond : rien ne bouge, le lien reste où tu es.
• Les URL que tu tapes toi-même ne sont jamais redirigées.

Confidentialité : pas de compte, pas de suivi, aucune donnée ne quitte ton Mac. Tout reste
entre Chrome et l'app installée sur ton ordinateur.

Open source (MIT) : https://github.com/selixa/aiguillage

## Privacy practices tab

- **Single purpose**: Open links in the Chrome profile defined by the user's Aiguillage rules.
- **Permission justifications**
  - `nativeMessaging`: talk to the Aiguillage macOS app on the same computer, which holds the
    user's rules and opens links in the right profile.
  - `webNavigation`: detect link clicks and tabs opened from links so they can be checked
    against the rules.
  - `storage`: remember the profile the user picked manually in the options page.
  - `identity` and `identity.email`: read the email of the account signed in to the current
    profile, only to find out which profile the extension runs in.
- **Host permissions**: none.
- **Remote code**: no. All code is in the package.
- **Data usage**: the extension handles web history (URLs of clicked links) and the account
  email, both processed locally and sent only to the companion app on the same computer. Tick
  none of the "sell / use for unrelated purposes / creditworthiness" statements.

## Notes for the reviewer

The extension needs the companion macOS app (https://github.com/selixa/aiguillage) to do
anything: without it, the native messaging call fails and the extension silently does nothing,
and the options page shows that the bridge is unreachable. To test: install the app
(`./build.sh install`), add a rule, then click a matching link from another profile.
