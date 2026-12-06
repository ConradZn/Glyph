<p align="center">
  <img src="assets/icon-1024.png" width="128" height="128" alt="Glyph Icon" />
</p>

<h1 align="center">Glyph</h1>

<p align="center">
  <strong>Modern macOS icon customizer — works with SIP Enabled AND full SSV System Mode.</strong><br/>
  Apps, folders, drives, SIP-safe Apple Dock Launchers, and direct `/System/Applications` &amp; Finder icon replacement.
</p>

<p align="center">
  <a href="https://conradzn.github.io/Glyph/">🌐 Website</a> ·
  <a href="https://github.com/ConradZn/Glyph/releases/latest">⬇️ Download v1.0</a> ·
  <a href="#two-modes-zero-compromises">✨ Dual Mode (SIP On &amp; Off)</a>
</p>

---

## ✨ Two Modes, Zero Compromises

**Glyph** (the successor to *MOIC-macOS-Icon-Changer*) is a native SwiftUI obsidian macOS application built to customize any icon on macOS 13 through **macOS 26 Tahoe**:

### 1. Standard Mode — Works with Full SIP Enabled
- **All Apps in `/Applications` & `~/Applications`:** Search, drag & drop any PNG, ICNS, JPG, TIFF, or SVG, apply instantly, and restore original icons in one click.
- **Auto macOS Squircle Builder:** Automatically masks any image into a clean macOS squircle icon with authentic shadow and subtle glass rim (toggleable on/off).
- **Folders, Files & External Drives:** Customize any folder or drive icon safely with instant restore.
- **SIP-Safe Dock Launchers for Apple System Apps:** Create lightweight native `.app` launchers in `~/Applications/Glyph Launchers/` with your custom icon for Safari, Notes, Messages, Mail, Calculator, etc. — drag them straight to your Dock without disabling SIP.

### 2. SSV System Mode — Direct System & Finder Icons (SIP Disabled)
Automatically unlocks when **SIP** and **Authenticated Root** are disabled (`csrutil disable` + `csrutil authenticated-root disable` in Recovery Mode):
- **Live SIP & Authenticated Root Status Check** with copyable Recovery Mode instructions.
- **1-Click SSV Root Mount** (`/tmp/glyph_mount`).
- **Direct `/System/Applications` Icon Replacement** with automatic backups of original `.icns` files.
- **Finder Dock Icon Replacement** (`Dock.app/Contents/Resources/finder.png` + `finder@2x.png`, auto-generated at 128×128 & 256×256 from any image).
- **Automated Snapshot Commit & Cache Flush** (`bless --create-snapshot`, IconServices cache cleanup & Dock restart).

---

## 🌍 6 Languages Built-In

Instant switching between **Czech (`CS`), English (`EN`), Slovak (`SK`), German (`DE`), Spanish (`ES`), and Italian (`IT`)**.

---

## 📦 Installation

1. Download **`Glyph-v1.0.dmg`** (or `.zip`) from the [Releases page](https://github.com/ConradZn/Glyph/releases/latest).
2. Drag **`Glyph.app`** into `/Applications` and launch it.

---

## 🛠️ Building from Source

Requires macOS 13+ and Xcode Command Line Tools (`swift` 5.9+):

```bash
git clone https://github.com/ConradZn/Glyph.git
cd Glyph
./build_app.sh
open build/Glyph.app
```

## ✦ PrismUI — ConradZn Identity

**Glyph** is crafted with **PrismUI** — ConradZn's signature visual identity for native macOS utilities (obsidian Bento dashboards, Tahoe Liquid Glass violet icons with the `✦` mark, floating pill navigation, and zero-dependency SwiftUI).

Part of the **PrismUI macOS Suite**:
- **[Aera](https://github.com/ConradZn/Aera)** — Zero-delay double-tap-to-drag for macOS & OpenCore touchpads
- **[LenSMC](https://github.com/ConradZn/LenSMC)** — `LenSMC.kext` & Lenovo companion app with 65+ model detection and localized HUD
- **[Glyph](https://github.com/ConradZn/Glyph)** — Native macOS icon customizer (SIP-safe & full SSV System Mode)

---

<p align="center">
  <a href="https://buymeacoffee.com/ieu8wenfjg"><img src="https://img.shields.io/badge/Buy%20Me%20a%20Coffee-Support%20ConradZn-9E3CE8?style=for-the-badge&logo=buy-me-a-coffee&logoColor=white" alt="Buy Me a Coffee" /></a>
</p>

<p align="center">
  Built with <strong>PrismUI</strong> (ConradZn Identity) · Developed by <a href="https://github.com/ConradZn">ConradZn</a>
</p>
