<img src="Resources/icon.png" width="128" alt="Pegboard icon">

# Pegboard

[![Tests](https://github.com/oguzcicekdal/pegboard/actions/workflows/tests.yml/badge.svg)](https://github.com/oguzcicekdal/pegboard/actions/workflows/tests.yml)

A small clipboard history app for macOS. It lives in the menu bar, keeps what you copy, and pastes it back from the keyboard.

- Keeps text, images and files: the last 300 items by default (30 to 1,000), plus anything you pin
- Search that ignores case and accents
- Skips items that password managers mark as concealed, and anything copied from apps you choose
- Customizable shortcuts
- English and Turkish interface
- Stores history only on your Mac; the app makes no network requests

<img src="Resources/screenshot.png" width="520" alt="Pegboard history window with text, a link, an image and files">

## Install

Requires macOS 13 or later, on Apple silicon or Intel.

1. Download the `.dmg` file from the [latest release](https://github.com/oguzcicekdal/pegboard/releases/latest).
2. Open it and drag **Pegboard** to **Applications**.
3. Open Pegboard. The app is not notarized by Apple, so macOS blocks it the first time. Go to **System Settings > Privacy & Security**, scroll down and click **Open Anyway**.
4. Allow Pegboard in **System Settings > Privacy & Security > Accessibility**. This lets it open with a double tap and paste automatically.

Pegboard runs in the menu bar and has no Dock icon. Without the Accessibility permission, open history with ⌃⌘V and paste the selected item with ⌘V.

To update, quit Pegboard and replace the app in Applications with the new version.

## Shortcuts

| Action | Default |
|---|---|
| Show or hide history | Double ⌘, or ⌃⌘V |
| Paste selected item | Return |
| Paste one of the first nine items | ⌘1–9 |
| Pin or unpin | ⌘P |
| Delete | ⌘⌫ |
| Open settings (from history) | ⌘, |
| Close | Esc |

To pin or delete with the mouse, hover over an item or right-click it.

You can change the shortcuts for showing history, quick pick, pin and delete in **Settings…** in the menu bar menu. The language and history size settings are there too.

<img src="Resources/settings.png" width="440" alt="Pegboard settings window">

## Privacy

History is stored unencrypted in `~/Library/Application Support/Pegboard`, in files only your user account can read. To stop saving from certain apps, such as a banking app, add them under **Don't save copies from** in Settings. You can pause recording or clear unpinned items from the menu bar menu.

## Versions

See [CHANGELOG.md](CHANGELOG.md) for what changed in each version.

## Build from source

Requires the Xcode Command Line Tools (`xcode-select --install`).

`./build.sh install` builds the app and installs it to `~/Applications`.

## License

Licensed under the MIT license; see [LICENSE](LICENSE).
