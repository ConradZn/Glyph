<p align="center">
  <picture><source media="(prefers-color-scheme: dark)" srcset="assets/icon-macos-dark.png?v=15" /><img src="assets/icon-macos-light.png?v=15" width="128" height="128" alt="Glyph Icon" /></picture>
</p>

<h1 align="center">Glyph</h1>

<p align="center">
  <strong>macOS icon customizer for both SIP-enabled systems and SSV System Mode.</strong><br/>
  Apps, folders, drives, SIP-safe Apple Dock Launchers, and direct <code>/System/Applications</code> &amp; Finder icon swaps.
</p>

<p align="center">
  <a href="https://conradzn.github.io/Glyph/">Website</a> ·
  <a href="https://github.com/ConradZn/Glyph/releases/latest">Download</a> ·
  <a href="#screenshots">Screenshots</a> ·
  <a href="#modes">Dual Mode</a> ·
  <a href="#installation">Install</a>
</p>

<p align="center">
  <img src="https://img.shields.io/badge/macOS-13%E2%80%9326%20Tahoe-18181B?style=flat-square&logo=apple&logoColor=white" alt="macOS 13–26 Tahoe" />
  <img src="https://img.shields.io/badge/SwiftUI-Standalone-27272A?style=flat-square&logo=swift&logoColor=white" alt="SwiftUI Standalone" />
  <img src="https://img.shields.io/badge/Languages-EN%20%C2%B7%20CS%20%C2%B7%20SK%20%C2%B7%20DE%20%C2%B7%20ES%20%C2%B7%20IT-3F3F46?style=flat-square" alt="6 Languages" />
  <img src="https://img.shields.io/badge/License-MIT-27272A?style=flat-square" alt="MIT License" />
</p>

---

## Screenshots

<p align="center">
  <img src="docs/screenshots/apps.png?v=21" width="880" alt="Glyph Apps and Squircle Editor" />
  <br/>
  <sub><strong>Apps</strong> — Live search across <code>/Applications</code> &amp; <code>~/Applications</code>, drag-and-drop framing, HIG squircle masking, and one-click restore.</sub>
</p>

<table>
  <tr>
    <td align="center" valign="top" width="50%">
      <img src="docs/screenshots/folders.png?v=21" width="100%" alt="Glyph Folders and Dock Launchers" /><br/>
      <sub><strong>Folders &amp; Dock Launchers</strong> — Customize folders or external drives and create SIP-safe launchers for Apple apps.</sub>
    </td>
    <td align="center" valign="top" width="50%">
      <img src="docs/screenshots/ssv.png?v=21" width="100%" alt="Glyph SSV System Mode" /><br/>
      <sub><strong>System SSV</strong> — Live SIP / Authenticated Root status, 1-click mount, and direct <code>/System/Applications</code> &amp; Finder swaps.</sub>
    </td>
  </tr>
</table>

---

## Modes

Successor to *MOIC-macOS-Icon-Changer*, Glyph adapts automatically to your system's SIP state:

| Capability | Standard Mode (SIP On) | SSV System Mode (SIP + Auth Root Off) |
| :--- | :---: | :---: |
| **`/Applications` & `~/Applications`** | Instant (`NSWorkspace`) | Instant |
| **Folders, files & external drives** | Instant | Instant |
| **Auto macOS Squircle (`824/1024` HIG)** | Included | Included |
| **Apple system apps** (Safari, Notes, Mail…) | SIP-safe Dock Launchers | Direct `/System/Applications` `.icns` swap |
| **Finder Dock icon (`finder.png` / `@2x`)** | — | Direct `Dock.app` swap (`128px` + `256px`) |
| **Backups & restore** | One-click restore | Automatic `.icns` / PNG backups + restore |
| **Snapshot commit (`bless`)** | Not required | Built-in commit + cache flush |

---

## Key Features

- **Auto macOS Squircle** — Frames any `PNG`, `ICNS`, `JPG`, `TIFF`, or `SVG` into Apple's `824/1024` HIG geometry with subtle elevation shadow.
- **SIP-Safe Dock Launchers** — Generates lightweight `.app` wrappers in `~/Applications/Glyph Launchers/` for Safari, Notes, Mail, Messages, and other Apple apps without disabling SIP.
- **Bulk Icon Pack Replace (SSV)** — Drop or select a folder of English-named icons (e.g. a macOS 27 icon pack) to automatically match `/System/Applications`, `/System/Applications/Utilities`, Safari, Finder, and `/Applications`, review/tweak matches, and apply the entire batch in a single admin prompt.
- **SSV System Tooling** — Live `csrutil` checks, copyable Recovery commands, clean mount at `/tmp/glyph_mount`, Sequoia `Assets.car`-safe custom icons without breaking app signatures, automatic backups, and `bless --create-snapshot` + IconServices flush.
- **Compact & localized** — Standalone SwiftUI/AppKit binary (~2 MB, no background daemon) in `EN`, `CS`, `SK`, `DE`, `ES`, and `IT`.

---

## Installation

1. Download **`Glyph-v1.0.dmg`** from [Releases](https://github.com/ConradZn/Glyph/releases/latest) and move **Glyph.app** into `/Applications`.
2. Open **Glyph** (for ad-hoc signed builds, right-click → **Open** or approve in *System Settings → Privacy & Security*).

### Optional: SSV System Mode
Only needed for direct `/System/Applications` or Finder icon replacement. In **macOS Recovery → Terminal**, run:

```bash
csrutil disable && csrutil authenticated-root disable
```

Reboot, open **Glyph → System SSV**, mount the volume, apply your icons, and click **Commit Snapshot & Reboot**.

### Build from Source

```bash
git clone https://github.com/ConradZn/Glyph.git
cd Glyph
chmod +x build_app.sh
./build_app.sh
open build/Glyph.app
```

---

## FAQ

- **Do updates reset custom icons?** Third-party app icons reset when that app updates; **Glyph Launchers** in `~/Applications/Glyph Launchers/` survive both app and macOS updates. SSV edits persist across reboots via APFS snapshots and reset after full macOS system updates.
- **What happened to `MOIC-macOS-Icon-Changer`?** Glyph replaces it as a native SwiftUI rewrite, keeping full SSV support while adding SIP-safe mode, squircle framing, and automatic backups.

---

## License

[MIT](LICENSE)

<p align="center">
  <a href="https://buymeacoffee.com/ieu8wenfjg"><picture><source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/ConradZn/ConradZn/main/assets/bmc-readme-banner-dark.png?v=15" /><img src="https://raw.githubusercontent.com/ConradZn/ConradZn/main/assets/bmc-readme-banner-light.png?v=15" width="760" alt="Support ConradZn on Buy Me a Coffee" /></picture></a>
</p>

<p align="center">
  <a href="https://github.com/ConradZn">ConradZn</a> · MIT License
</p>
