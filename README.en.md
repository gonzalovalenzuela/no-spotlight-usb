<p align="right"><a href="README.md">Español</a> · <b>English</b></p>

![No Spotlight USB: eject your USB drives without Spotlight blocking them](docs/portada-en.png)

# No Spotlight USB: stop Spotlight from blocking USB drives on Mac

[![Latest version](https://img.shields.io/github/v/release/gonzalovalenzuela/no-spotlight-usb?label=version&color=6b46e5)](https://github.com/gonzalovalenzuela/no-spotlight-usb/releases/latest)
![macOS 13 or later](https://img.shields.io/badge/macOS-13%20or%20later-6b46e5)
![Apple Silicon and Intel](https://img.shields.io/badge/Apple%20Silicon-and%20Intel-6b46e5)
[![GPL-3.0 license](https://img.shields.io/badge/license-GPL--3.0-6b46e5)](LICENSE)

**Your Mac won't eject a USB stick, microSD card or external drive because it is "in use"?** Spotlight is often the cause: the `mds_stores` process indexes the drive and keeps it busy.

No Spotlight USB automatically keeps your Mac from indexing your USB drive or SD card. You connect the drive, the app marks it so Spotlight does not index it, and later you eject it without forcing anything.

### [Download the latest version](https://github.com/gonzalovalenzuela/no-spotlight-usb/releases/latest)

## What it does

| | |
|---|---|
| **Disables Spotlight on USB drives** | Marks every USB drive or SD card when you connect it. |
| **Respects your disks** | Drag to the list the ones Spotlight should index. |
| **Ejects and explains** | If the disk is busy, it says which program is using it, when macOS reports it, and lets you force it. |
| **Cleans up macOS files** | Deletes `.DS_Store` and `._*` when ejecting, ideal for 3D printers, cameras and Raspberry Pi. |
| **Deletes the old index** | Removes the index Spotlight left on the drive. |
| **Notifies you** | When it marks a disk and when you can remove it. |

Available in English and Spanish. It collects no data and only connects to the internet if you turn on the check for new versions.

## Screenshots

<table>
  <tr>
    <th>Window</th>
    <th>Menu bar</th>
  </tr>
  <tr>
    <td><img src="docs/ventana-en.png" width="420" alt="No Spotlight USB window with excluded disks and connected USB drives"></td>
    <td valign="top"><img src="docs/menu-en.png" width="321" alt="No Spotlight USB menu in the Mac menu bar"></td>
  </tr>
</table>

## Installation

1. Download the `.zip` of the [latest version](https://github.com/gonzalovalenzuela/no-spotlight-usb/releases/latest) and unzip it.
2. Move **No Spotlight USB** to Applications.
3. Remove the macOS block. The app is not notarized by Apple; do this only if you trust the code:

   ```bash
   xattr -dr com.apple.quarantine "/Applications/No Spotlight USB.app"
   ```

4. Open it and drag to the list the disks Spotlight **should** index. **Do this before enabling it:** any other USB disk will be marked. While the list is empty, no disk is marked.
5. Turn on **Enable**. If macOS asks for access to removable volumes, allow it.

## Options

All of them are off by default:

- **Open at login:** keeps the app in the menu bar, without showing the window.
- **Ask about new disks:** asks whether to mark or exclude each new drive. With no answer in 2 minutes, it leaves it untouched.
- **Notify when a disk is marked** and **Notify when a disk is ejected:** show a notification.
- **Clean up macOS files when ejecting:** permanently deletes `.DS_Store` and `._*` files, which may contain tags and other metadata. It does not affect APFS or HFS+ disks, or the disk's trash.
- **Check for new versions:** checks GitHub once a day while the app is open. It does not download anything.

**Delete Index…** appears on marked drives that still have an index. macOS asks for administrator permission.

## FAQ

### Why can't I eject a USB drive on my Mac?

Because a program has files open on it. It can be an app, a Terminal window located in that folder, or Spotlight indexing it with the `mds` and `mds_stores` processes.

### How do I disable Spotlight on a single USB drive?

With an empty file named `.metadata_never_index` at the root of the disk. This app creates it for you on every drive you connect.

### Does it change my files?

No. It only adds that hidden file. The cleanup is optional and only deletes files created by macOS.

### Does it need to stay open?

No. A background agent marks the drives even if you quit the app.

### I connected a drive and it was still busy the first time

Spotlight may start indexing it before the file exists. It takes effect the next time you connect it.

### How do I index a disk again?

Drag it to the excluded list, choose **Delete** when the app asks, and reconnect it.

### I formatted an excluded disk

Its identifier (UUID) changed: drag it to the list again.

## Updating

Quit the app, replace it, remove the block and open it again. The list and the options are kept. macOS may ask again for access to removable volumes.

- **From 1.1.0:** turn off the switch before replacing the app and turn it on afterwards.
- **From 1.0:** the app imports the excluded list the first time it opens. Turning on the switch replaces the previous agent; you can then delete the old app from `~/Applications`.

## Uninstalling

Turn off the switch and **Open at login**, and quit the app. Then delete it, along with its list:

```bash
rm -r ~/Library/Application\ Support/No\ Spotlight\ USB
```

The `.metadata_never_index` files already created stay on each drive.

## Building

Requires the Xcode command line tools (`xcode-select --install`). The app is created in `build/`.

```bash
./compilar.sh
```

The list is stored in `~/Library/Application Support/No Spotlight USB/excluidos.json`, and the result of the last agent run in `~/Library/Logs/no-spotlight-usb.log`.

## License

[GPL-3.0](LICENSE). If you distribute a modified version, you must also provide its code under the same license.
