<p align="center"><img src="assets/logo.png" width="128" alt="Aiguillage logo"></p>

# Aiguillage

Send every link to the right Chrome profile.

*Aiguillage* (French for a railway switch) is a small macOS menu bar app plus a Chrome extension.
You write rules such as "URLs starting with `alan.com` open in my Work profile", and links
land in the right profile, whether you click them in Mail, Slack or another Chrome profile.

## How it works

- **The app** registers as a web browser. Set it as your default browser and it receives every
  link clicked outside Chrome, matches it against your rules and opens it in the matching
  Chrome profile. Links with no matching rule go to a default profile.
- **The extension** handles links clicked *inside* Chrome. It asks the app which profile a URL
  belongs to, and if it is not the current one, reopens the link there. It only acts on link
  clicks and new tabs opened from links, never on URLs you type, and never when no rule matches.
- The two talk through Chrome Native Messaging (`AiguillageHost`, bundled in the app).

Rules are matched on prefixes (`www.` and the scheme are ignored, matches end on a path
boundary so `alan.com` does not match `alan.com.evil.io`). The first matching rule wins.

## Requirements

macOS 13+, Google Chrome, Swift 5.9+ toolchain to build from source.

## Build and install

```sh
./build.sh            # builds build/Aiguillage.app
./build.sh install    # also copies it to /Applications
swift test            # matching engine tests
```

Then, from the menu bar icon:

1. Open **Rules…** and follow the setup prompt: allow access to the Chrome folder (so profiles
   can be listed) and set Aiguillage as the default browser.
2. Add your rules. Shortcut: after a link no rule handled, the menu offers
   "Add https://host/ to…" with a profile picker.
3. For links inside Chrome, choose **Chrome extension…** to reveal the extension folder, then in
   each profile open `chrome://extensions`, enable Developer mode and "Load unpacked".
   The extension finds its profile from the signed-in account email, or you can pick it in
   the extension options.

The app and extension are available in English and French.

## Layout

| Path | Content |
|---|---|
| `Sources/AiguillageCore` | Rule model, matching, config storage, Chrome profile access |
| `Sources/Aiguillage` | Menu bar app (SwiftUI) |
| `Sources/AiguillageHost` | Native Messaging host used by the extension |
| `extension/` | Chrome extension (Manifest V3) |
| `Resources/` | `Info.plist`, app icon and translations |
| `assets/` | Logo (`logo.svg`) and `make-icons.sh` to regenerate every icon |

## Notes

- The extension manifest contains a fixed `key` so its ID is stable (the native host manifest
  allows this ID). Remove the `key` field when uploading to the Chrome Web Store, and update
  `Chrome.extensionID` with the ID the store assigns.
- Config lives in `~/Library/Application Support/Aiguillage/`.

## License

[MIT](LICENSE)
