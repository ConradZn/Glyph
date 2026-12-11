import SwiftUI
import AppKit
import UniformTypeIdentifiers

enum GlyphTab: String, CaseIterable, Identifiable {
    case apps
    case folders
    case systemSSV
    case settings

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .apps: return "square.grid.2x2.fill"
        case .folders: return "folder.badge.gearshape"
        case .systemSSV: return "lock.shield.fill"
        case .settings: return "slider.horizontal.3"
        }
    }

    func title(_ t: GlyphL10n) -> String {
        switch self {
        case .apps: return t.tabApps
        case .folders: return t.tabFolders
        case .systemSSV: return t.tabSystemSSV
        case .settings: return t.tabSettings
        }
    }
}

struct MainGlyphView: View {
    @ObservedObject var engine: GlyphIconEngine
    @State private var selectedTab: GlyphTab
    @State private var searchText: String = ""

    init(engine: GlyphIconEngine, initialTab: GlyphTab = .apps) {
        self.engine = engine
        _selectedTab = State(initialValue: initialTab)
    }
    @State private var selectedApp: InstalledAppItem?
    @State private var selectedSystemApp: InstalledAppItem?
    @State private var stagedImage: NSImage?
    @State private var selectedFolderURL: URL?
    @State private var isDropTargeted = false
    @State private var copiedCmds = false

    private var t: GlyphL10n { engine.l10n }

    private var filteredUserApps: [InstalledAppItem] {
        let q = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty else { return engine.userApps }
        return engine.userApps.filter { $0.name.localizedCaseInsensitiveContains(q) }
    }

    var body: some View {
        ZStack {
            GlyphPalette.obsidian.ignoresSafeArea()

            RadialGradient(
                colors: [GlyphPalette.prismCyan.opacity(0.095), Color.clear],
                center: .bottomLeading,
                startRadius: 10,
                endRadius: 520
            )
            .ignoresSafeArea()

            RadialGradient(
                colors: [GlyphPalette.prismMist.opacity(0.045), Color.clear],
                center: .bottom,
                startRadius: 8,
                endRadius: 380
            )
            .ignoresSafeArea()

            RadialGradient(
                colors: [GlyphPalette.prismPeach.opacity(0.095), Color.clear],
                center: .bottomTrailing,
                startRadius: 10,
                endRadius: 520
            )
            .ignoresSafeArea()

            VStack(spacing: 0) {
                topNavBar
                    .padding(.top, 28)
                    .padding(.horizontal, 20)
                    .padding(.bottom, 12)

                if !engine.statusMessage.isEmpty {
                    HStack(spacing: 8) {
                        Image(systemName: engine.statusIsError ? "exclamationmark.triangle.fill" : "checkmark.circle.fill")
                            .foregroundColor(engine.statusIsError ? GlyphPalette.rose : GlyphPalette.emerald)
                        Text(engine.statusMessage)
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(GlyphPalette.textPrimary)
                        Spacer()
                        Button { engine.statusMessage = "" } label: {
                            Image(systemName: "xmark")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundColor(GlyphPalette.textSecondary)
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill((engine.statusIsError ? GlyphPalette.rose : GlyphPalette.emerald).opacity(0.13))
                            .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder((engine.statusIsError ? GlyphPalette.rose : GlyphPalette.emerald).opacity(0.35), lineWidth: 1))
                    )
                    .padding(.horizontal, 20)
                    .padding(.bottom, 10)
                }

                Group {
                    switch selectedTab {
                    case .apps:
                        appsTab
                    case .folders:
                        ScrollView(.vertical, showsIndicators: false) { foldersTab.padding(.bottom, 22) }
                    case .systemSSV:
                        ScrollView(.vertical, showsIndicators: false) { systemSSVTab.padding(.bottom, 22) }
                    case .settings:
                        ScrollView(.vertical, showsIndicators: false) { settingsTab.padding(.bottom, 22) }
                    }
                }
                .padding(.horizontal, 20)
            }
        }
        .frame(minWidth: 920, minHeight: 620)
        .preferredColorScheme(.dark)
        .onAppear {
            if selectedApp == nil { selectedApp = engine.userApps.first }
            if selectedSystemApp == nil { selectedSystemApp = engine.systemApps.first }
        }
    }

    // MARK: - Top Floating Pill Bar (Single-Line, Zero Wrapping)

    private var topNavBar: some View {
        HStack(spacing: 12) {
            HStack(spacing: 9) {
                GlyphIconView(size: 30)
                VStack(alignment: .leading, spacing: 0) {
                    Text("Glyph")
                        .font(.system(size: 14.5, weight: .bold))
                        .foregroundColor(GlyphPalette.textPrimary)
                        .lineLimit(1)
                    Text("developed by ConradZn")
                        .font(.system(size: 9.5, weight: .medium))
                        .foregroundColor(GlyphPalette.lilac.opacity(0.88))
                        .lineLimit(1)
                }
            }
            .fixedSize(horizontal: true, vertical: false)

            Spacer(minLength: 8)

            HStack(spacing: 3) {
                ForEach(GlyphTab.allCases) { tab in
                    let isSelected = (selectedTab == tab)
                    Button {
                        withAnimation(.spring(response: 0.25, dampingFraction: 0.85)) { selectedTab = tab }
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: tab.icon)
                                .font(.system(size: 11, weight: .semibold))
                            Text(tab.title(t))
                                .font(.system(size: 12, weight: isSelected ? .semibold : .medium))
                                .lineLimit(1)
                        }
                        .fixedSize(horizontal: true, vertical: false)
                        .foregroundColor(isSelected ? GlyphPalette.obsidian : GlyphPalette.textSecondary)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .background(
                            Capsule(style: .continuous)
                                .fill(isSelected ? AnyShapeStyle(LinearGradient(colors: [Color.white, GlyphPalette.violet], startPoint: .leading, endPoint: .trailing)) : AnyShapeStyle(Color.clear))
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(4)
            .background(Capsule().fill(GlyphPalette.surface).overlay(Capsule().strokeBorder(GlyphPalette.border, lineWidth: 1)))
            .fixedSize(horizontal: true, vertical: false)

            Spacer(minLength: 8)

            HStack(spacing: 8) {
                GlyphStatusBadge(
                    text: engine.canUseSSV ? t.sipDisabled : t.sipEnabled,
                    color: engine.canUseSSV ? GlyphPalette.emerald : GlyphPalette.amber
                )

                Menu {
                    ForEach(GlyphLang.allCases) { lang in
                        Button { engine.language = lang } label: {
                            HStack {
                                Text("\(lang.shortCode) · \(lang.displayName)")
                                if engine.language == lang { Image(systemName: "checkmark") }
                            }
                        }
                    }
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "globe")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundColor(GlyphPalette.lilac)
                        Text(engine.language.shortCode)
                            .font(.system(size: 11, weight: .bold))
                            .foregroundColor(GlyphPalette.textPrimary)
                        Image(systemName: "chevron.down")
                            .font(.system(size: 8.5, weight: .bold))
                            .foregroundColor(GlyphPalette.textSecondary)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5.5)
                    .background(GlyphPalette.surface, in: Capsule())
                    .overlay(Capsule().strokeBorder(GlyphPalette.borderBright, lineWidth: 1))
                }
                .menuStyle(.borderlessButton)
                .menuIndicator(.hidden)
                .fixedSize(horizontal: true, vertical: false)
            }
            .fixedSize(horizontal: true, vertical: false)
        }
    }

    // MARK: - 1. Apps Tab (Full SIP-Safe Customization)

    private var appsTab: some View {
        HStack(spacing: 14) {
            // Left: Searchable Installed Apps List
            GlyphBentoCard(padding: 12) {
                VStack(spacing: 10) {
                    HStack(spacing: 7) {
                        Image(systemName: "magnifyingglass")
                            .foregroundColor(GlyphPalette.textMuted)
                        TextField(t.searchApps, text: $searchText)
                            .textFieldStyle(.plain)
                            .font(.system(size: 12.5))
                            .foregroundColor(GlyphPalette.textPrimary)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 7)
                    .background(GlyphPalette.surface2, in: RoundedRectangle(cornerRadius: 10))
                    .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(GlyphPalette.border, lineWidth: 1))

                    ScrollView(.vertical, showsIndicators: false) {
                        LazyVStack(spacing: 4) {
                            ForEach(filteredUserApps) { app in
                                let isSel = (selectedApp?.id == app.id)
                                Button {
                                    selectedApp = app
                                } label: {
                                    HStack(spacing: 10) {
                                        Image(nsImage: NSWorkspace.shared.icon(forFile: app.url.path))
                                            .resizable()
                                            .frame(width: 28, height: 28)
                                        Text(app.name)
                                            .font(.system(size: 12.5, weight: isSel ? .semibold : .medium))
                                            .foregroundColor(isSel ? .white : GlyphPalette.textPrimary)
                                            .lineLimit(1)
                                        Spacer()
                                        if app.hasCustomBackup {
                                            Text(t.customBadge)
                                                .font(.system(size: 9.5, weight: .bold))
                                                .foregroundColor(GlyphPalette.lilac)
                                                .padding(.horizontal, 6)
                                                .padding(.vertical, 2)
                                                .background(GlyphPalette.violet.opacity(0.20), in: Capsule())
                                        }
                                    }
                                    .padding(.horizontal, 9)
                                    .padding(.vertical, 6)
                                    .background(
                                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                                            .fill(isSel ? GlyphPalette.violet.opacity(0.22) : Color.clear)
                                    )
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                                            .strokeBorder(isSel ? GlyphPalette.violet.opacity(0.45) : Color.clear, lineWidth: 1)
                                    )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
            }
            .frame(width: 300)

            // Right: Live Preview + Drop Zone + Actions
            GlyphBentoCard(accentGlow: GlyphPalette.violet, padding: 18) {
                if let app = selectedApp {
                    VStack(spacing: 16) {
                        HStack(spacing: 14) {
                            Image(nsImage: NSWorkspace.shared.icon(forFile: app.url.path))
                                .resizable()
                                .frame(width: 56, height: 56)

                            VStack(alignment: .leading, spacing: 3) {
                                Text(app.name)
                                    .font(.system(size: 19, weight: .bold))
                                    .foregroundColor(GlyphPalette.textPrimary)
                                Text(app.url.path)
                                    .font(.system(size: 11, design: .monospaced))
                                    .foregroundColor(GlyphPalette.textSecondary)
                                    .lineLimit(1)
                            }
                            Spacer()
                        }

                        iconDropZone

                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(t.autoSquircleTitle)
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundColor(GlyphPalette.textPrimary)
                                Text(t.autoSquircleDesc)
                                    .font(.system(size: 11))
                                    .foregroundColor(GlyphPalette.textSecondary)
                            }
                            Spacer()
                            GlyphPillToggle(isOn: engine.autoSquircle) { val in
                                engine.autoSquircle = val
                            }
                        }
                        .padding(12)
                        .background(GlyphPalette.surface2, in: RoundedRectangle(cornerRadius: 12))

                        HStack(spacing: 10) {
                            Button {
                                guard let img = stagedImage else { return }
                                engine.applyCustomIcon(to: app.url, sourceImage: img, applySquircle: engine.autoSquircle)
                            } label: {
                                HStack(spacing: 6) {
                                    Image(systemName: "sparkles")
                                    Text(t.applyIcon)
                                }
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundColor(GlyphPalette.obsidian)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 10)
                                .background(
                                    LinearGradient(colors: [Color.white, GlyphPalette.violet], startPoint: .leading, endPoint: .trailing),
                                    in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                                )
                            }
                            .buttonStyle(.plain)
                            .disabled(stagedImage == nil)
                            .opacity(stagedImage == nil ? 0.45 : 1.0)

                            Button {
                                engine.restoreOriginalIcon(for: app.url)
                            } label: {
                                HStack(spacing: 6) {
                                    Image(systemName: "arrow.uturn.backward")
                                    Text(t.restoreOriginal)
                                }
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundColor(GlyphPalette.textPrimary)
                                .padding(.horizontal, 16)
                                .padding(.vertical, 10)
                                .background(GlyphPalette.surface2, in: RoundedRectangle(cornerRadius: 12))
                                .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(GlyphPalette.border, lineWidth: 1))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                } else {
                    VStack(spacing: 10) {
                        Image(systemName: "sparkles.rectangle.stack")
                            .font(.system(size: 36))
                            .foregroundColor(GlyphPalette.lilac)
                        Text(t.selectAppHint)
                            .foregroundColor(GlyphPalette.textSecondary)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
        }
        .padding(.bottom, 18)
    }

    // MARK: - 2. Folders & SIP-Safe Apple Dock Launchers Tab

    private var foldersTab: some View {
        VStack(spacing: 14) {
            // Custom Folder / Drive Icon Card
            GlyphBentoCard(accentGlow: GlyphPalette.violet, padding: 18) {
                VStack(alignment: .leading, spacing: 12) {
                    Text(t.folderCardTitle)
                        .font(.system(size: 15, weight: .bold))
                        .foregroundColor(GlyphPalette.textPrimary)
                    Text(t.folderCardDesc)
                        .font(.system(size: 12))
                        .foregroundColor(GlyphPalette.textSecondary)

                    HStack(spacing: 12) {
                        Button { pickFolderOrDrive() } label: {
                            HStack(spacing: 6) {
                                Image(systemName: "folder.fill")
                                Text(selectedFolderURL?.lastPathComponent ?? t.chooseFolder)
                            }
                            .font(.system(size: 12.5, weight: .semibold))
                            .foregroundColor(GlyphPalette.textPrimary)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 9)
                            .background(GlyphPalette.surface2, in: RoundedRectangle(cornerRadius: 11))
                            .overlay(RoundedRectangle(cornerRadius: 11).strokeBorder(GlyphPalette.borderBright, lineWidth: 1))
                        }
                        .buttonStyle(.plain)

                        Button { pickIconImage() } label: {
                            HStack(spacing: 6) {
                                Image(systemName: "photo.fill")
                                Text(t.chooseFile)
                            }
                            .font(.system(size: 12.5, weight: .semibold))
                            .foregroundColor(GlyphPalette.lilac)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 9)
                            .background(GlyphPalette.violet.opacity(0.15), in: RoundedRectangle(cornerRadius: 11))
                            .overlay(RoundedRectangle(cornerRadius: 11).strokeBorder(GlyphPalette.violet.opacity(0.38), lineWidth: 1))
                        }
                        .buttonStyle(.plain)

                        Spacer()

                        if let url = selectedFolderURL {
                            Button {
                                guard let img = stagedImage else { return }
                                engine.applyCustomIcon(to: url, sourceImage: img, applySquircle: engine.autoSquircle)
                            } label: {
                                Text(t.applyIcon)
                                    .font(.system(size: 12.5, weight: .semibold))
                                    .foregroundColor(GlyphPalette.obsidian)
                                    .padding(.horizontal, 16)
                                    .padding(.vertical, 9)
                                    .background(LinearGradient(colors: [Color.white, GlyphPalette.violet], startPoint: .leading, endPoint: .trailing), in: RoundedRectangle(cornerRadius: 11))
                            }
                            .buttonStyle(.plain)
                            .disabled(stagedImage == nil)
                            .opacity(stagedImage == nil ? 0.45 : 1.0)

                            Button {
                                engine.restoreOriginalIcon(for: url)
                            } label: {
                                Text(t.restoreOriginal)
                                    .font(.system(size: 12.5, weight: .semibold))
                                    .foregroundColor(GlyphPalette.textSecondary)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 9)
                                    .background(GlyphPalette.surface2, in: RoundedRectangle(cornerRadius: 11))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }

            // SIP-Safe Apple System App Dock Launchers
            GlyphBentoCard(accentGlow: GlyphPalette.emerald, padding: 18) {
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(t.dockLauncherTitle)
                                .font(.system(size: 15, weight: .bold))
                                .foregroundColor(GlyphPalette.textPrimary)
                            Text(t.dockLauncherDesc)
                                .font(.system(size: 12))
                                .foregroundColor(GlyphPalette.textSecondary)
                        }
                        Spacer()
                        Button {
                            NSWorkspace.shared.open(engine.launchersDir)
                        } label: {
                            HStack(spacing: 5) {
                                Image(systemName: "folder")
                                Text(t.openLaunchersFolder)
                            }
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundColor(GlyphPalette.textPrimary)
                            .padding(.horizontal, 11)
                            .padding(.vertical, 7)
                            .background(GlyphPalette.surface2, in: Capsule())
                            .overlay(Capsule().strokeBorder(GlyphPalette.border, lineWidth: 1))
                        }
                        .buttonStyle(.plain)
                    }

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(engine.systemApps) { app in
                                let isSel = (selectedSystemApp?.id == app.id)
                                Button { selectedSystemApp = app } label: {
                                    VStack(spacing: 5) {
                                        Image(nsImage: NSWorkspace.shared.icon(forFile: app.url.path))
                                            .resizable()
                                            .frame(width: 38, height: 38)
                                        Text(app.name)
                                            .font(.system(size: 10.5, weight: .medium))
                                            .foregroundColor(isSel ? .white : GlyphPalette.textSecondary)
                                            .lineLimit(1)
                                    }
                                    .frame(width: 78)
                                    .padding(.vertical, 8)
                                    .background(RoundedRectangle(cornerRadius: 12).fill(isSel ? GlyphPalette.violet.opacity(0.24) : GlyphPalette.surface2))
                                    .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(isSel ? GlyphPalette.violet.opacity(0.55) : GlyphPalette.border, lineWidth: 1))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    HStack(spacing: 12) {
                        if let img = stagedImage {
                            Image(nsImage: engine.prepareIconImage(img, applySquircle: engine.autoSquircle))
                                .resizable()
                                .frame(width: 46, height: 46)
                        }
                        Button { pickIconImage() } label: {
                            HStack(spacing: 6) {
                                Image(systemName: "photo.badge.plus")
                                Text(t.chooseFile)
                            }
                            .font(.system(size: 12.5, weight: .semibold))
                            .foregroundColor(GlyphPalette.lilac)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 9)
                            .background(GlyphPalette.violet.opacity(0.15), in: RoundedRectangle(cornerRadius: 11))
                        }
                        .buttonStyle(.plain)

                        Spacer()

                        Button {
                            guard let sysApp = selectedSystemApp, let img = stagedImage else { return }
                            engine.createSystemDockLauncher(for: sysApp, sourceImage: img, applySquircle: engine.autoSquircle)
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: "sparkles")
                                Text(t.createLauncherBtn)
                            }
                            .font(.system(size: 12.5, weight: .semibold))
                            .foregroundColor(GlyphPalette.obsidian)
                            .padding(.horizontal, 18)
                            .padding(.vertical, 10)
                            .background(LinearGradient(colors: [Color.white, GlyphPalette.violet], startPoint: .leading, endPoint: .trailing), in: RoundedRectangle(cornerRadius: 11))
                        }
                        .buttonStyle(.plain)
                        .disabled(selectedSystemApp == nil || stagedImage == nil || engine.isBusy)
                        .opacity((selectedSystemApp == nil || stagedImage == nil) ? 0.45 : 1.0)
                    }
                }
            }
        }
    }

    // MARK: - 3. System SSV Tab (Full No-SIP System & Finder Icon Mode)

    private var systemSSVTab: some View {
        VStack(spacing: 14) {
            GlyphBentoCard(accentGlow: engine.canUseSSV ? GlyphPalette.emerald : GlyphPalette.amber, padding: 18) {
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(t.ssvTitle)
                                .font(.system(size: 16, weight: .bold))
                                .foregroundColor(GlyphPalette.textPrimary)
                            Text(engine.canUseSSV ? t.sipDisabled : t.ssvLockedTitle)
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundColor(engine.canUseSSV ? GlyphPalette.emerald : GlyphPalette.amber)
                        }
                        Spacer()
                        Button { engine.refreshSIPStatus() } label: {
                            HStack(spacing: 5) {
                                Image(systemName: "arrow.clockwise")
                                Text(t.recheckSIP)
                            }
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundColor(GlyphPalette.textPrimary)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 7)
                            .background(GlyphPalette.surface2, in: Capsule())
                            .overlay(Capsule().strokeBorder(GlyphPalette.border, lineWidth: 1))
                        }
                        .buttonStyle(.plain)
                    }

                    HStack(spacing: 10) {
                        GlyphStatusBadge(text: "SIP: \(engine.isSIPDisabled ? "Disabled" : "Enabled")", color: engine.isSIPDisabled ? GlyphPalette.emerald : GlyphPalette.amber)
                        GlyphStatusBadge(text: "Auth Root: \(engine.isAuthRootDisabled ? "Disabled" : "Enabled")", color: engine.isAuthRootDisabled ? GlyphPalette.emerald : GlyphPalette.amber)
                        if engine.isSSVMounted {
                            GlyphStatusBadge(text: t.ssvMountedBadge, color: GlyphPalette.sky)
                        }
                    }

                    if !engine.canUseSSV {
                        Text(t.ssvLockedDesc)
                            .font(.system(size: 12.5))
                            .foregroundColor(GlyphPalette.textSecondary)

                        HStack {
                            Text("csrutil disable && csrutil authenticated-root disable")
                                .font(.system(size: 12, weight: .semibold, design: .monospaced))
                                .foregroundColor(GlyphPalette.lilac)
                                .textSelection(.enabled)
                            Spacer()
                            Button {
                                NSPasteboard.general.clearContents()
                                NSPasteboard.general.setString("csrutil disable\ncsrutil authenticated-root disable", forType: .string)
                                copiedCmds = true
                                DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) { copiedCmds = false }
                            } label: {
                                Text(copiedCmds ? t.copiedLabel : t.copyCommands)
                                    .font(.system(size: 11.5, weight: .semibold))
                                    .foregroundColor(.white)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 6)
                                    .background(GlyphPalette.violet, in: Capsule())
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(12)
                        .background(GlyphPalette.surface2, in: RoundedRectangle(cornerRadius: 12))
                    } else {
                        // Active SSV Workflow (Graphical replacement for IconChanger_ConradZn.sh)
                        VStack(alignment: .leading, spacing: 12) {
                            HStack(spacing: 10) {
                                Button { engine.mountSSVVolume() } label: {
                                    Text(t.mountSSVBtn)
                                        .font(.system(size: 12.5, weight: .semibold))
                                        .foregroundColor(GlyphPalette.obsidian)
                                        .padding(.horizontal, 16)
                                        .padding(.vertical, 9)
                                        .background(LinearGradient(colors: [Color.white, GlyphPalette.violet], startPoint: .leading, endPoint: .trailing), in: RoundedRectangle(cornerRadius: 11))
                                }
                                .buttonStyle(.plain)

                                Button { pickIconImage() } label: {
                                    HStack(spacing: 5) {
                                        Image(systemName: "photo")
                                        Text(t.chooseFile)
                                    }
                                    .font(.system(size: 12.5, weight: .semibold))
                                    .foregroundColor(GlyphPalette.lilac)
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 9)
                                    .background(GlyphPalette.violet.opacity(0.16), in: RoundedRectangle(cornerRadius: 11))
                                }
                                .buttonStyle(.plain)
                            }

                            HStack(spacing: 10) {
                                Button {
                                    guard let sysApp = selectedSystemApp, let img = stagedImage else { return }
                                    engine.replaceSSVSystemAppIcon(app: sysApp, sourceImage: img, applySquircle: engine.autoSquircle)
                                } label: {
                                    Text(t.replaceSystemAppBtn)
                                        .font(.system(size: 12.5, weight: .semibold))
                                        .foregroundColor(.white)
                                        .padding(.horizontal, 14)
                                        .padding(.vertical, 9)
                                        .background(GlyphPalette.violet, in: RoundedRectangle(cornerRadius: 11))
                                }
                                .buttonStyle(.plain)
                                .disabled(!engine.isSSVMounted || selectedSystemApp == nil || stagedImage == nil)
                                .opacity((!engine.isSSVMounted || stagedImage == nil) ? 0.45 : 1.0)

                                Button {
                                    guard let img = stagedImage else { return }
                                    engine.replaceSSVFinderIcon(sourceImage: img, applySquircle: engine.autoSquircle)
                                } label: {
                                    Text(t.replaceFinderBtn)
                                        .font(.system(size: 12.5, weight: .semibold))
                                        .foregroundColor(.white)
                                        .padding(.horizontal, 14)
                                        .padding(.vertical, 9)
                                        .background(GlyphPalette.sky, in: RoundedRectangle(cornerRadius: 11))
                                }
                                .buttonStyle(.plain)
                                .disabled(!engine.isSSVMounted || stagedImage == nil)
                                .opacity((!engine.isSSVMounted || stagedImage == nil) ? 0.45 : 1.0)

                                Button {
                                    engine.commitSSVSnapshotAndFlush()
                                } label: {
                                    Text(t.commitSnapshotBtn)
                                        .font(.system(size: 12.5, weight: .semibold))
                                        .foregroundColor(.white)
                                        .padding(.horizontal, 14)
                                        .padding(.vertical, 9)
                                        .background(GlyphPalette.emerald, in: RoundedRectangle(cornerRadius: 11))
                                }
                                .buttonStyle(.plain)
                                .disabled(!engine.isSSVMounted)
                                .opacity(!engine.isSSVMounted ? 0.45 : 1.0)
                            }
                        }
                    }
                }
            }
        }
    }

    // MARK: - 4. Settings Tab

    private var settingsTab: some View {
        VStack(spacing: 14) {
            GlyphBentoCard(accentGlow: GlyphPalette.violet, padding: 18) {
                VStack(alignment: .leading, spacing: 12) {
                    Text(t.languageTitle)
                        .font(.system(size: 14.5, weight: .bold))
                        .foregroundColor(GlyphPalette.textPrimary)

                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                        ForEach(GlyphLang.allCases) { lang in
                            let sel = (engine.language == lang)
                            Button { engine.language = lang } label: {
                                HStack {
                                    Text(lang.shortCode)
                                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                                        .foregroundColor(sel ? GlyphPalette.obsidian : GlyphPalette.lilac)
                                    Text(lang.displayName)
                                        .font(.system(size: 12, weight: .semibold))
                                        .foregroundColor(sel ? GlyphPalette.obsidian : GlyphPalette.textPrimary)
                                    Spacer()
                                }
                                .padding(.horizontal, 12)
                                .padding(.vertical, 9)
                                .background(
                                    RoundedRectangle(cornerRadius: 11)
                                        .fill(sel ? AnyShapeStyle(LinearGradient(colors: [Color.white, GlyphPalette.violet], startPoint: .leading, endPoint: .trailing)) : AnyShapeStyle(GlyphPalette.surface2))
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }

            GlyphBentoCard(padding: 16) {
                HStack {
                    Text(t.flushDockTitle)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(GlyphPalette.textPrimary)
                    Spacer()
                    Button { engine.flushIconCacheAndRestartDock() } label: {
                        Text(t.flushDockBtn)
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(.white)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(GlyphPalette.violet, in: Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }

            GlyphBentoCard(padding: 16) {
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Text(t.restoreAllTitle)
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(GlyphPalette.textPrimary)
                        Spacer()
                        if !engine.backups.isEmpty {
                            Button { engine.restoreAllBackups() } label: {
                                Text(t.restoreAllBtn)
                                    .font(.system(size: 11.5, weight: .semibold))
                                    .foregroundColor(GlyphPalette.rose)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 6)
                                    .background(GlyphPalette.rose.opacity(0.14), in: Capsule())
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    if engine.backups.isEmpty {
                        Text(t.noBackupsLabel)
                            .font(.system(size: 12))
                            .foregroundColor(GlyphPalette.textMuted)
                    } else {
                        ForEach(engine.backups) { rec in
                            HStack {
                                Text(rec.displayName)
                                    .font(.system(size: 12.5, weight: .medium))
                                    .foregroundColor(GlyphPalette.textPrimary)
                                Spacer()
                                Button {
                                    engine.restoreOriginalIcon(for: URL(fileURLWithPath: rec.targetPath))
                                } label: {
                                    Text(t.restoreOriginal)
                                        .font(.system(size: 11, weight: .semibold))
                                        .foregroundColor(GlyphPalette.lilac)
                                }
                                .buttonStyle(.plain)
                            }
                            .padding(8)
                            .background(GlyphPalette.surface2, in: RoundedRectangle(cornerRadius: 9))
                        }
                    }
                }
            }
        }
    }

    // MARK: - Drag & Drop Icon Zone

    private var iconDropZone: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(isDropTargeted ? GlyphPalette.violet.opacity(0.16) : GlyphPalette.surface2)
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .strokeBorder(
                            isDropTargeted ? GlyphPalette.violet : GlyphPalette.borderBright,
                            style: StrokeStyle(lineWidth: 1.5, dash: [7, 5])
                        )
                )

            if let img = stagedImage {
                VStack(spacing: 10) {
                    Image(nsImage: engine.prepareIconImage(img, applySquircle: engine.autoSquircle))
                        .resizable()
                        .interpolation(.high)
                        .frame(width: 118, height: 118)
                    Button { pickIconImage() } label: {
                        Text(t.chooseFile)
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundColor(GlyphPalette.lilac)
                    }
                    .buttonStyle(.plain)
                }
            } else {
                VStack(spacing: 10) {
                    Image(systemName: "arrow.down.doc.fill")
                        .font(.system(size: 28))
                        .foregroundColor(GlyphPalette.lilac)
                    Text(t.dropIconPrompt)
                        .font(.system(size: 12.5, weight: .medium))
                        .foregroundColor(GlyphPalette.textSecondary)
                        .multilineTextAlignment(.center)
                    Button { pickIconImage() } label: {
                        Text(t.chooseFile)
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(.white)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 7)
                            .background(GlyphPalette.violet.opacity(0.85), in: Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .frame(maxWidth: .infinity, minHeight: 190)
        .onDrop(of: [.fileURL, .image], isTargeted: $isDropTargeted) { providers in
            handleDrop(providers)
        }
    }

    private func pickIconImage() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.png, .icns, .jpeg, .tiff, .svg, .image]
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        if panel.runModal() == .OK, let url = panel.url, let img = NSImage(contentsOf: url) {
            stagedImage = img
        }
    }

    private func pickFolderOrDrive() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = true
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        if panel.runModal() == .OK, let url = panel.url {
            selectedFolderURL = url
        }
    }

    private func handleDrop(_ providers: [NSItemProvider]) -> Bool {
        guard let provider = providers.first else { return false }
        if provider.hasItemConformingToTypeIdentifier(UTType.fileURL.identifier) {
            provider.loadItem(forTypeIdentifier: UTType.fileURL.identifier, options: nil) { item, _ in
                if let data = item as? Data, let url = URL(dataRepresentation: data, relativeTo: nil),
                   let img = NSImage(contentsOf: url) {
                    DispatchQueue.main.async { self.stagedImage = img }
                }
            }
            return true
        }
        return false
    }
}
