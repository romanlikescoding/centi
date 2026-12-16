<p align="center"><img src="assets/icon.png" width="128" alt="centi icon"></p>

<h1 align="center">centi</h1>

<p align="center">Perfect window alignment from the menu bar.</p>

centi is a tiny macOS menu bar app for people who want their windows lined up exactly. Resize a window however you like, then drop it dead center at that size. It also snaps windows to halves, corners, or full screen, and can show a click-through alignment grid over your screen.

It does nothing until you ask: no timers, no background polling, 0% CPU when idle.

<p align="center">
  <img src="assets/menu.png" width="275" alt="The centi menu">
  &nbsp;&nbsp;
  <img src="assets/settings.png" width="420" alt="The centi Settings window">
</p>

## Features

- **Center Window**: moves the focused window to the exact center of its screen, keeping its current size.
- **Halves and corners**: left/right half, the four quarters, and maximize.
- **Alignment grid**: a center crosshair with dashed quarter lines, drawn on every screen. Clicks pass straight through it.
- **Global shortcuts** for every action, changeable in Settings.
- **Works with multiple displays**: each action uses the screen the window is mostly on, and respects the menu bar and Dock.
- **Launch at Login**, from the menu.

## Default shortcuts

| Action | Shortcut |
|---|---|
| Center Window | ⌃⌥C |
| Left Half / Right Half | ⌃⌥← / ⌃⌥→ |
| Top Left / Top Right | ⌃⌥U / ⌃⌥I |
| Bottom Left / Bottom Right | ⌃⌥J / ⌃⌥K |
| Maximize | ⌃⌥↩ |
| Show Alignment Grid | ⌃⌥G |

To change one, open **Settings…** from the menu (⌘,), click its box, and press the new keys. Esc cancels, ⌫ removes the shortcut, and **Restore Defaults** brings the set above back. Shortcuts need ⌃ or ⌥ so they don't take over keys that apps use.

If another app already reserves a combo, centi marks it "In use by another app". Some apps share a combo without reserving it. centi can't detect that, so both apps would react. If two apps fight over a key, change it in one of them.

## Install

1. Download `centi.dmg` from the [latest release](https://github.com/romanlikescoding/centi/releases/latest), open it, and drag **centi** to **Applications**.
2. Open centi. Because it isn't signed by Apple yet, macOS will say it can't verify the app. Close the message, then go to **System Settings → Privacy & Security**, scroll down, and click **Open Anyway** next to the message about centi.
3. When asked, allow centi in **System Settings → Privacy & Security → Accessibility**. macOS requires this before any app can move other apps' windows.

The centi icon appears in your menu bar. Requires macOS 14 Sonoma or later, on Apple Silicon or Intel.

## Build from source

You need the Xcode Command Line Tools (`xcode-select --install`). Xcode itself is not required.

```sh
./build.sh test     # run the tests
./build.sh app      # build build/centi.app (universal: Apple Silicon + Intel)
./build.sh install  # build, copy to ~/Applications, and launch
./build.sh dmg      # build build/centi.dmg with the drag-to-Applications window (needs: pip3 install --user dmgbuild)
```

Builds are ad-hoc signed by default, so macOS asks for the Accessibility permission again after every rebuild. To avoid that, run `Tools/make-signing-cert.sh` once. It creates a local signing certificate in your login keychain, and `build.sh` uses it automatically.

## License

[MIT](LICENSE)
