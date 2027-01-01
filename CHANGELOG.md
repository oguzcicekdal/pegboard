# Changelog

Versions follow [Semantic Versioning](https://semver.org).

## 1.4.0 - 2027-01-01

- Works right after installing, with no permissions: open history with a double tap or ⌃⌘V, pick an item and paste it with ⌘V
- Automatic paste is now optional. Turn it on in Settings, in the history window or from the menu bar menu; only then does Pegboard ask for the Accessibility permission
- New welcome window that shows how to open history

## 1.3.0 - 2027-01-01

- Double-click Pegboard in the disk image to install it: it copies itself to Applications, opens and ejects the disk image
- Install or update with one command in Terminal
- Welcome window that guides you through the Accessibility permission and lets you choose the language
- The disk image window explains what to do if macOS blocks the app

## 1.2.0 - 2027-01-01

- History is encrypted on disk with a key kept in your Mac's Keychain. Existing history is encrypted the first time you open this version, and the unencrypted files are deleted
- Delete all history, including pinned items, from the menu bar menu
- Storage limit for unpinned items, 500 MB by default (100 MB to 5 GB)
- Automatic paste is cancelled if another app comes to the front; the item stays on the clipboard
- Pausing recording now lasts after you reopen the app, and the menu bar icon is dimmed while paused
- New disk image window that shows how to install

## 1.1.0 - 2027-01-01

- Choose apps whose copies are never saved

## 1.0.1 - 2027-01-01

- App icon
- Disk image (.dmg) for installing without building from source, for Apple silicon and Intel

## 1.0.0 - 2027-01-01

First release.

- Clipboard history for text, images and files, with search and pinning
- Open history with a double tap of ⌘ or with ⌃⌘V, and paste with Return
- Pin and delete items from the keyboard, with hover buttons, or from the right-click menu
- Customizable shortcuts with conflict checks
- Adjustable history size, from 30 to 1,000 items
- English and Turkish interface
- Skips items that password managers mark as concealed
