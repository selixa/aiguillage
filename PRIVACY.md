# Privacy policy

*Last updated: 2026-12-02*

Aiguillage (the macOS app and its Chrome extension) does not collect, store, transmit or sell
any personal data. There is no account, no server, no analytics and no telemetry.

## What the extension reads

- **URLs of links you click** (and of tabs opened from a link). The extension sends each URL
  to the Aiguillage app installed on your own Mac, through Chrome Native Messaging, to check
  whether one of your rules sends it to another Chrome profile. The URL never leaves your
  computer.
- **The email address of the Google account signed in to the current Chrome profile**, only to
  work out which profile the extension is running in. It is compared locally with the profile
  list and is neither stored nor sent anywhere.

## What is stored, and where

- The profile you may choose manually in the extension options is stored in Chrome's local
  extension storage (`chrome.storage.local`) on your device.
- Your rules and the cached list of Chrome profiles are stored by the app in
  `~/Library/Application Support/Aiguillage/` on your Mac.

None of this is shared with the developer or any third party.

## Permissions

See [`store/listing.md`](store/listing.md) for why each Chrome permission is requested.

## Contact

Open an issue at <https://github.com/selixa/aiguillage/issues>.
