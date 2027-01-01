<div align="center">

<img src="Resources/icon.png" width="128" alt="Pegboard">

# Pegboard

**Free, open-source, lightweight clipboard manager for macOS. Private and offline.**

### Install with one line

Open **Terminal**, paste this and press Return. That's it: no permissions, no settings.

```sh
curl -fsSL https://raw.githubusercontent.com/oguzcicekdal/pegboard/main/install.sh | sh
```

<sub>Prefer a regular download? It takes [a few more steps](#with-the-disk-image).</sub>

<a href="https://github.com/oguzcicekdal/pegboard/releases/download/v1.4.0/Pegboard-1.4.0.dmg"><img src="Resources/download.png" height="40" alt="Download for macOS"></a>

macOS 13 or later · Apple silicon and Intel

[![Version](https://img.shields.io/github/v/release/oguzcicekdal/pegboard?label=version&color=ffcc00)](https://github.com/oguzcicekdal/pegboard/releases/latest)
![macOS 13+](https://img.shields.io/badge/macOS-13%2B-1a1a1a)
[![MIT license](https://img.shields.io/github/license/oguzcicekdal/pegboard?label=license&color=1a1a1a)](LICENSE)
[![Downloads](https://img.shields.io/github/downloads/oguzcicekdal/pegboard/total?label=downloads&color=1a1a1a)](https://github.com/oguzcicekdal/pegboard/releases)
[![Tests](https://github.com/oguzcicekdal/pegboard/actions/workflows/tests.yml/badge.svg)](https://github.com/oguzcicekdal/pegboard/actions/workflows/tests.yml)

**English** · [Türkçe](README.tr.md)

<img src="Resources/demo.gif" width="760" alt="Double-tap Command to open history, type to search, press Return to paste">

</div>

A small clipboard history app for macOS. It lives in the menu bar, keeps what you copy, and pastes it back from the keyboard.

- Keeps text, images and files: the last 300 items by default (30 to 1,000), plus anything you pin
- Search that ignores case and accents
- Skips items that password managers mark as concealed, and anything copied from apps you choose
- Customizable shortcuts
- English and Turkish interface
- Encrypted history, stored only on your Mac; the app makes no network requests

<img src="Resources/screenshot.png" width="520" alt="Pegboard history window with text, a link, an image and files">

## Install

Requires macOS 13 or later, on Apple silicon or Intel.

### With one command

Use the line [at the top](#install-with-one-line). It downloads the latest version, checks its signature, installs it and opens it, without the macOS warning described below. Run the same line again to update. You can read [the script](install.sh) first.

### With the disk image

1. [Download Pegboard](https://github.com/oguzcicekdal/pegboard/releases/download/v1.4.0/Pegboard-1.4.0.dmg).
2. Open the file and double-click **Pegboard**.
3. The app is not notarized by Apple, so macOS blocks it the first time. Click **Done**. Then go to **System Settings > Privacy & Security**, scroll to the bottom and click **Open Anyway**.

   <img src="Resources/open-anyway.png" width="600" alt="Click Done, then click Open Anyway at the bottom of Privacy & Security">

4. Click **Install**. Pegboard copies itself to Applications, opens and ejects the disk image. You can also drag it to **Applications** yourself; in that case the warning also has a **Move to Trash** button, so be sure to click **Done**.

To update, quit Pegboard, then download the new version and install it the same way. Your history and settings are kept. macOS may ask you to click **Open Anyway** again.

### Homebrew

```sh
brew tap oguzcicekdal/pegboard https://github.com/oguzcicekdal/pegboard
brew trust --cask oguzcicekdal/pegboard/pegboard
brew install --cask oguzcicekdal/pegboard/pegboard
```

Then open Pegboard from Applications and follow step 3 above. To update, run `brew upgrade --cask pegboard`.

## Use

Pegboard runs in the menu bar and has no Dock icon. Press ⌘ twice, or ⌃⌘V, pick an item with Return and paste it with ⌘V.

**Paste automatically (optional):** Pegboard can press ⌘V for you. Click **Auto-paste…** in the history window or **Turn On…** in Settings, and allow Pegboard under **Accessibility**. macOS requires this permission for apps that press keys for you.

## Shortcuts

| Action | Default |
|---|---|
| Show or hide history | Double ⌘, or ⌃⌘V |
| Copy selected item, or paste it if automatic paste is on | Return |
| Do the same with one of the first nine items | ⌘1–9 |
| Pin or unpin | ⌘P |
| Delete | ⌘⌫ |
| Open settings (from history) | ⌘, |
| Close | Esc |

To pin or delete with the mouse, hover over an item or right-click it.

You can change the shortcuts for showing history, quick pick, pin and delete in **Settings…** in the menu bar menu. The language, history size and storage limit settings are there too.

<img src="Resources/settings.png" width="440" alt="Pegboard settings window">

## Privacy

History is stored in `~/Library/Application Support/Pegboard`, encrypted with AES-GCM. The key is kept in your Mac's Keychain. Version 1.1.0 and earlier stored history unencrypted; the first time you open a newer version, it encrypts that history and deletes the old files. Backups made before then, such as Time Machine, may still contain them.

To stop saving from certain apps, such as a banking app, add them under **Don't save copies from** in Settings. From the menu bar menu you can pause recording, clear unpinned items or delete all history.

## Versions

See [CHANGELOG.md](CHANGELOG.md) for what changed in each version.

## Build from source

Requires the Xcode Command Line Tools (`xcode-select --install`).

`./build.sh install` builds the app and installs it to `~/Applications`.

## License

Licensed under the MIT license; see [LICENSE](LICENSE).
