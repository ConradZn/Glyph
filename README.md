<p align="center">
  <img src="assets/icon-1024.png?v=3d2" width="128" height="128" alt="Glyph Icon" />
</p>

<h1 align="center">Glyph</h1>

<p align="center">
  <strong>Modern macOS icon customizer — works with SIP Enabled AND full SSV System Mode.</strong><br/>
  Apps, folders, drives, SIP-safe Apple Dock Launchers, and direct <code>/System/Applications</code> &amp; Finder icon replacement.
</p>

<p align="center">
  <a href="https://conradzn.github.io/Glyph/">🌐 Website</a> ·
  <a href="https://github.com/ConradZn/Glyph/releases/latest">⬇️ Download v1.0</a> ·
  <a href="#-screenshots">📸 Screenshots</a> ·
  <a href="#-standard-mode-vs-ssv-system-mode">✨ Dual Mode</a> ·
  <a href="#-installation">📦 Install</a>
</p>

<p align="center">
  <img src="https://img.shields.io/badge/macOS-13%20%E2%80%93%2026%20Tahoe-27272A?style=flat-square&logo=apple&logoColor=white" alt="macOS 13-26 Tahoe" />
  <img src="https://img.shields.io/badge/SwiftUI-Zero%20Dependencies-3F3F46?style=flat-square&logo=swift&logoColor=white" alt="SwiftUI Zero Dependencies" />
  <img src="https://img.shields.io/badge/Languages-EN%20%C2%B7%20CS%20%C2%B7%20SK%20%C2%B7%20DE%20%C2%B7%20ES%20%C2%B7%20IT-7D2FF1?style=flat-square" alt="6 Languages" />
  <img src="https://img.shields.io/badge/Identity-PrismUI-A758FF?style=flat-square" alt="PrismUI Identity" />
  <img src="https://img.shields.io/badge/License-MIT-39D98A?style=flat-square" alt="MIT License" />
</p>

---

## 📸 Screenshots

<p align="center">
  <img src="docs/screenshots/apps.png?v=3d2" width="880" alt="Glyph — Apps & Auto macOS Squircle Editor" />
  <br/>
  <sub><strong>Apps Tab</strong> — Live search across <code>/Applications</code> &amp; <code>~/Applications</code>, drag-and-drop dropzone, Auto macOS Squircle Builder, and 1-click Restore Original.</sub>
</p>

<table>
  <tr>
    <td align="center" valign="top" width="50%">
      <img src="docs/screenshots/folders.png?v=3d2" width="100%" alt="Glyph — Folders, Drives & SIP-Safe Apple Dock Launchers" /><br/>
      <sub><strong>Folders &amp; Dock Launchers (SIP-Safe)</strong> — Customize any folder or drive and build native Dock launchers for Apple system apps without disabling SIP.</sub>
    </td>
    <td align="center" valign="top" width="50%">
      <img src="docs/screenshots/ssv.png?v=3d2" width="100%" alt="Glyph — SSV System Mode & SIP Status Check" /><br/>
      <sub><strong>System SSV Mode</strong> — Live SIP &amp; Authenticated Root detection, copyable Recovery commands, 1-click SSV mount, and direct <code>/System/Applications</code> &amp; Finder swaps.</sub>
    </td>
  </tr>
</table>

---

## ✨ Standard Mode vs. SSV System Mode

**Glyph** (the native SwiftUI successor to *MOIC-macOS-Icon-Changer*) gives you full control whether you keep **System Integrity Protection (SIP)** enabled or disabled:

| Capability | 🛡️ Standard Mode (SIP Enabled) | ⚡ SSV System Mode (SIP + Auth Root Disabled) |
| :--- | :---: | :---: |
| **`/Applications` & `~/Applications` apps** | ✅ Instant (`NSWorkspace`) | ✅ Instant |
| **Folders, files & external drives** | ✅ Instant | ✅ Instant |
| **Auto macOS Squircle Builder (`824/1024` HIG)** | ✅ Included | ✅ Included |
| **Apple System Apps in Dock** (Safari, Notes, Mail…) | ✅ SIP-safe native Dock Launchers | ✅ Direct `/System/Applications` `.icns` swap |
| **Finder Dock Icon (`finder.png` / `@2x`)** | — | ✅ Direct `Dock.app` swap (auto `128px` + `256px`) |
| **Automatic Original Icon Backups & Restore** | ✅ 1-click restore | ✅ Automatic `.icns` / PNG backups + restore |
| **Snapshot Commit (`bless --create-snapshot`)** | Not needed | ✅ Built-in 1-click commit + cache flush |
| **Requires Recovery Mode** | ❌ No — works out of the box | ✅ Yes (`csrutil disable` + `authenticated-root disable`) |

---

## 🚀 Key Features

### 1. Apps Tab & Auto macOS Squircle Builder
- **Instant App Discovery:** Automatically scans `/Applications` and `~/Applications` with real-time search filtering.
- **Universal Image Dropzone:** Drag & drop any **PNG, ICNS, JPG, TIFF, or SVG** directly onto the canvas (or pick via file browser).
- **Auto macOS Squircle Masking:** Toggle **Auto macOS Squircle** to automatically frame any square or non-standard image into Apple's exact `824/1024` HIG squircle geometry with soft elevation shadow and a subtle Liquid Glass edge rim — ready for **macOS 26 Tahoe**.
- **Non-Destructive Restore:** Every applied icon can be reverted to the original app icon in a single click.

### 2. Folders, Drives & SIP-Safe Apple Dock Launchers
- **Custom Folders & External Volumes:** Pick any folder, file, or mounted external drive and apply a custom icon with full SIP enabled.
- **SIP-Safe Dock Launchers for Apple Apps:** Want custom icons for **Safari, Notes, Messages, Mail, Calculator, Calendar, Activity Monitor, or App Store** without turning off SIP? Glyph generates a lightweight native `.app` launcher inside `~/Applications/Glyph Launchers/` wearing your custom icon that opens the real Apple app instantaneously — just drag it to your Dock.

### 3. SSV System Mode (Direct System Apps & Finder)
When **SIP** and **Authenticated Root** are disabled, Glyph automatically unlocks full SSV write tooling:
- **Live `csrutil` Status Badges:** Displays real-time **SIP** and **Authenticated Root** state right in the top bar and System SSV tab, plus a 1-click **Copy Commands** helper for Recovery Mode.
- **1-Click SSV Root Mount:** Mounts the live system volume read-write at `/tmp/glyph_mount` cleanly.
- **Direct `/System/Applications` Replacement:** Replaces target `.icns` resources inside `/System/Applications/*.app` while preserving automatic backups.
- **Finder Dock Icon Swapper:** Automatically generates Retina `finder@2x.png` (`256×256`) and `finder.png` (`128×128`) into `Dock.app/Contents/Resources/` from any image.
- **Snapshot Commit & Cache Flush:** Runs `bless --create-snapshot`, clears macOS IconServices caches, and restarts the Dock so changes persist across reboots.

### 4. Multi-Language & Utilities
- **6 Built-In Languages:** Instant runtime switcher for **English (`EN`)**, **Czech (`CS`)**, **Slovak (`SK`)**, **German (`DE`)**, **Spanish (`ES`)**, and **Italian (`IT`)**.
- **Dock & Icon Cache Controls:** One-click Dock restart and backup folder access from Settings.
- **Zero External Dependencies:** Pure native SwiftUI & AppKit (~2 MB app bundle, instant startup, zero background daemon).

---

## 🧭 Optional: Enabling SSV System Mode (macOS Big Sur – 26 Tahoe)

> **Note:** You do **not** need this for `/Applications` apps, folders, drives, or SIP-safe Apple Dock Launchers. Only follow these steps if you want direct `/System/Applications` or Finder Dock icon swaps.

1. Boot into **macOS Recovery** (Apple Silicon: hold Power button; Intel / OpenCore: select Recovery in OpenCore boot picker).
2. Open **Utilities → Terminal** and run:
   ```bash
   csrutil disable
   csrutil authenticated-root disable
   ```
3. Reboot normally into macOS and open **Glyph → System SSV**.
4. Click **Mount System Volume (SSV)**, apply your custom system/Finder icons, then click **Commit Snapshot & Reboot** (`bless --create-snapshot`).

---

## 📦 Installation

### Download Pre-Built Release
1. Download **`Glyph-v1.0.dmg`** (or **`Glyph-v1.0.zip`**) from the [latest GitHub Release](https://github.com/ConradZn/Glyph/releases/latest).
2. Drag **`Glyph.app`** into `/Applications`.
3. Open **Glyph** (if Gatekeeper prompts on an ad-hoc signed build, right-click → **Open** or allow it in **System Settings → Privacy & Security**).

### Build from Source
Requires macOS 13+ and Xcode Command Line Tools (`swift`):

```bash
git clone https://github.com/ConradZn/Glyph.git
cd Glyph
chmod +x build_app.sh
./build_app.sh
open build/Glyph.app
```

---

## ❓ FAQ & Safety

- **Will macOS updates overwrite my custom icons?**
  - Icons set in Standard Mode on third-party apps remain until that app updates itself; **Glyph Launchers** in `~/Applications/Glyph Launchers/` survive both app and macOS updates untouched.
  - Icons modified in SSV System Mode persist across reboots via APFS snapshots, and are reset to Apple defaults when you install a full macOS system update (you can re-apply them anytime).
- **What happened to `MOIC-macOS-Icon-Changer`?**
  - **Glyph** is the complete native SwiftUI evolution of `MOIC` — keeping all SSV `/System/Applications` + Finder capabilities while adding full SIP-enabled support, Auto macOS Squircle masking, Dock Launchers, backups, and PrismUI polish.

---

## ✦ PrismUI — ConradZn Identity

**Glyph** is crafted with **PrismUI** — ConradZn's signature visual identity for native macOS utilities (minimalist dark Bento dashboards, bespoke 3D macOS graphite & brushed chrome icons, floating pill navigation, and zero-dependency SwiftUI).

Part of the **PrismUI macOS Suite**:
- **[Aera](https://github.com/ConradZn/Aera)** — Zero-delay double-tap-to-drag for macOS & OpenCore touchpads
- **[LenSMC](https://github.com/ConradZn/LenSMC)** — `LenSMC.kext` & Lenovo companion app with 65+ model detection and localized HUD
- **[Glyph](https://github.com/ConradZn/Glyph)** — Native macOS icon customizer (SIP-safe & full SSV System Mode)

---

## License

[MIT](LICENSE)

<p align="center">
  <a href="https://buymeacoffee.com/ieu8wenfjg"><img src="https://img.shields.io/badge/Buy%20Me%20a%20Coffee-Support%20ConradZn-D4D4D8?style=for-the-badge&logo=buy-me-a-coffee&logoColor=09090B" alt="Buy Me a Coffee" /></a>
</p>

<p align="center">
  Built with <strong>PrismUI</strong> (ConradZn Identity) · Developed by <a href="https://github.com/ConradZn">ConradZn</a>
</p>
