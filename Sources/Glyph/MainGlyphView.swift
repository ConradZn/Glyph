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
    @State private var ssvTargetId: String = "finder"
    @State private var ssvPickedImage: NSImage?
    @State private var ssvPickedFileName: String = ""
    @State private var isDropTargeted = false
    @State private var isSSVDropTargeted = false
    @State private var isBulkDropTargeted = false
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
                colors: [GlyphPalette.prismCyan.opacity(0.068), Color.clear],
                center: .bottomLeading,
                startRadius: 10,
                endRadius: 520
            )
            .ignoresSafeArea()

            RadialGradient(
                colors: [GlyphPalette.prismMist.opacity(0.052), Color.clear],
                center: .bottom,
                startRadius: 8,
                endRadius: 380
            )
            .ignoresSafeArea()

            RadialGradient(
                colors: [GlyphPalette.prismPeach.opacity(0.058), Color.clear],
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
                                .fill(isSelected ? AnyShapeStyle(LinearGradient(colors: [Color.white, GlyphPalette.violet], startPoint: .leading, endPoint: .trailing)) : AnyShapeStyle(Color.white.opacity(0.001)))
                        )
                        .contentShape(Capsule(style: .continuous))
                    }
                    .buttonStyle(.plain)
                    .contentShape(Capsule(style: .continuous))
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
                                            .fill(isSel ? GlyphPalette.violet.opacity(0.22) : Color.white.opacity(0.001))
                                    )
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                                            .strokeBorder(isSel ? GlyphPalette.violet.opacity(0.45) : Color.clear, lineWidth: 1)
                                    )
                                    .contentShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                                }
                                .buttonStyle(.plain)
                                .contentShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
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

                        VStack(spacing: 10) {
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

                            if engine.autoSquircle {
                                SquircleStylePicker(
                                    selection: $engine.squircleStyle,
                                    classicLabel: t.squircleStyleClassic,
                                    tahoeLabel: t.squircleStyleTahoe
                                )

                                IconBackdropPicker(
                                    selection: $engine.iconBackdrop,
                                    originalLabel: t.iconBackdropOriginal,
                                    whiteLabel: t.iconBackdropWhite,
                                    darkLabel: t.iconBackdropDark
                                )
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
                                    .foregroundColor(GlyphPalette.textPrimary)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 9)
                                    .background(GlyphPalette.surface2, in: RoundedRectangle(cornerRadius: 11))
                                    .overlay(RoundedRectangle(cornerRadius: 11).strokeBorder(GlyphPalette.borderBright, lineWidth: 1))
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
                            .overlay(RoundedRectangle(cornerRadius: 11).strokeBorder(GlyphPalette.violet.opacity(0.38), lineWidth: 1))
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

    // MARK: - 3. System SSV Tab (Full No-SIP System & Finder Icon Mode + Bulk Pack)

    private var systemSSVTab: some View {
        ScrollView {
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
                                        .foregroundColor(GlyphPalette.obsidian)
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 6)
                                        .background(
                                            LinearGradient(colors: [Color.white, GlyphPalette.violet], startPoint: .leading, endPoint: .trailing),
                                            in: Capsule()
                                        )
                                }
                                .buttonStyle(.plain)
                            }
                            .padding(12)
                            .background(GlyphPalette.surface2, in: RoundedRectangle(cornerRadius: 12))
                        } else {
                            // Simple 3-step Single-App SSV Replace (1. Choose App → 2. Choose File → 3. Replace)
                            let ssvTargets = engine.systemOnlySSVTargets
                            let activeTarget = ssvTargets.first(where: { $0.id == ssvTargetId }) ?? ssvTargets.first

                            VStack(alignment: .leading, spacing: 12) {
                                Text(t.ssvSingleDesc)
                                    .font(.system(size: 12))
                                    .foregroundColor(GlyphPalette.textSecondary)

                                // 1. Pick System App (including Finder & Safari)
                                HStack(spacing: 12) {
                                    Text(t.ssvPickAppLabel)
                                        .font(.system(size: 12, weight: .semibold))
                                        .foregroundColor(GlyphPalette.textSecondary)
                                        .frame(width: 112, alignment: .leading)

                                    if let cur = activeTarget {
                                        Image(nsImage: NSWorkspace.shared.icon(forFile: cur.targetPath))
                                            .resizable()
                                            .interpolation(.high)
                                            .frame(width: 30, height: 30)
                                    }

                                    Picker("", selection: $ssvTargetId) {
                                        ForEach(ssvTargets) { opt in
                                            Text(opt.displayName).tag(opt.id)
                                        }
                                    }
                                    .labelsHidden()
                                    .pickerStyle(.menu)
                                    .frame(maxWidth: 320)

                                    Spacer()
                                }
                                .padding(10)
                                .background(GlyphPalette.surface2, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                                .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(GlyphPalette.border, lineWidth: 1))

                                // 2. Pick Replacement Icon File (click or drag & drop)
                                HStack(spacing: 12) {
                                    Text(t.ssvPickFileLabel)
                                        .font(.system(size: 12, weight: .semibold))
                                        .foregroundColor(GlyphPalette.textSecondary)
                                        .frame(width: 112, alignment: .leading)

                                    if let img = ssvPickedImage {
                                        Image(nsImage: engine.prepareIconImage(img, applySquircle: engine.autoSquircle))
                                            .resizable()
                                            .interpolation(.high)
                                            .scaledToFit()
                                            .frame(width: 38, height: 38)
                                            .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                                    } else {
                                        Image(systemName: "photo.badge.plus")
                                            .font(.system(size: 18))
                                            .foregroundColor(GlyphPalette.lilac)
                                            .frame(width: 38, height: 38)
                                            .background(GlyphPalette.violet.opacity(0.14), in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                                    }

                                    Text(ssvPickedFileName.isEmpty ? t.ssvNoFileChosen : ssvPickedFileName)
                                        .font(.system(size: 12, weight: ssvPickedFileName.isEmpty ? .regular : .semibold))
                                        .foregroundColor(ssvPickedFileName.isEmpty ? GlyphPalette.textMuted : GlyphPalette.textPrimary)
                                        .lineLimit(1)
                                        .truncationMode(.middle)

                                    Spacer()

                                    Button { pickSSVSingleIconFile() } label: {
                                        HStack(spacing: 5) {
                                            Image(systemName: "photo")
                                            Text(t.chooseFile)
                                        }
                                        .font(.system(size: 12, weight: .semibold))
                                        .foregroundColor(GlyphPalette.obsidian)
                                        .padding(.horizontal, 13)
                                        .padding(.vertical, 7)
                                        .background(
                                            LinearGradient(colors: [Color.white, GlyphPalette.violet], startPoint: .leading, endPoint: .trailing),
                                            in: RoundedRectangle(cornerRadius: 9)
                                        )
                                    }
                                    .buttonStyle(.plain)
                                }
                                .padding(10)
                                .background(
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .fill(isSSVDropTargeted ? GlyphPalette.violet.opacity(0.16) : GlyphPalette.surface2)
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .strokeBorder(
                                            isSSVDropTargeted ? GlyphPalette.violet : GlyphPalette.border,
                                            style: StrokeStyle(lineWidth: isSSVDropTargeted ? 1.5 : 1, dash: isSSVDropTargeted ? [5, 4] : [])
                                        )
                                )
                                .onDrop(of: [.fileURL], isTargeted: $isSSVDropTargeted) { providers in
                                    handleSSVSingleDrop(providers)
                                }

                                // Optional squircle toggle + shape
                                VStack(alignment: .leading, spacing: 8) {
                                    Toggle(isOn: $engine.autoSquircle) {
                                        Text(t.bulkSquircleToggle)
                                            .font(.system(size: 12, weight: .medium))
                                            .foregroundColor(GlyphPalette.textSecondary)
                                    }
                                    .toggleStyle(.switch)
                                    .controlSize(.small)

                                    if engine.autoSquircle {
                                        SquircleStylePicker(
                                            selection: $engine.squircleStyle,
                                            classicLabel: t.squircleStyleClassic,
                                            tahoeLabel: t.squircleStyleTahoe
                                        )
                                    }
                                }

                                // 3. Action row: Restore All (secondary) + Reboot (if ready) + Big Replace Button
                                HStack(spacing: 10) {
                                    Button {
                                        engine.restoreAllSSVIcons()
                                    } label: {
                                        HStack(spacing: 5) {
                                            Image(systemName: "arrow.uturn.backward")
                                            Text(t.bulkRestoreSSVBtn)
                                        }
                                        .font(.system(size: 11.5, weight: .semibold))
                                        .foregroundColor(GlyphPalette.rose)
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 8)
                                        .background(GlyphPalette.rose.opacity(0.14), in: RoundedRectangle(cornerRadius: 10))
                                    }
                                    .buttonStyle(.plain)
                                    .disabled(engine.isBusy)
                                    .opacity(engine.isBusy ? 0.45 : 1.0)

                                    Spacer()

                                    if engine.needsRebootForSSV {
                                        Button {
                                            engine.promptMacReboot()
                                        } label: {
                                            HStack(spacing: 6) {
                                                Image(systemName: "arrow.triangle.2.circlepath")
                                                Text(t.rebootNowBtn)
                                            }
                                            .font(.system(size: 12.5, weight: .bold))
                                            .foregroundColor(GlyphPalette.obsidian)
                                            .padding(.horizontal, 15)
                                            .padding(.vertical, 9)
                                            .background(GlyphPalette.emerald, in: RoundedRectangle(cornerRadius: 11))
                                        }
                                        .buttonStyle(.plain)
                                    }

                                    Button {
                                        guard let target = activeTarget, let img = ssvPickedImage else { return }
                                        engine.replaceSingleSSVTarget(target, sourceImage: img, applySquircle: engine.autoSquircle)
                                    } label: {
                                        HStack(spacing: 6) {
                                            if engine.isBusy {
                                                ProgressView()
                                                    .controlSize(.small)
                                            } else {
                                                Image(systemName: "sparkles")
                                            }
                                            Text(t.ssvReplaceBtn)
                                        }
                                        .font(.system(size: 13, weight: .bold))
                                        .foregroundColor(GlyphPalette.obsidian)
                                        .padding(.horizontal, 20)
                                        .padding(.vertical, 9)
                                        .background(LinearGradient(colors: [Color.white, GlyphPalette.violet], startPoint: .leading, endPoint: .trailing), in: RoundedRectangle(cornerRadius: 11))
                                    }
                                    .buttonStyle(.plain)
                                    .disabled(activeTarget == nil || ssvPickedImage == nil || engine.isBusy)
                                    .opacity((activeTarget == nil || ssvPickedImage == nil || engine.isBusy) ? 0.45 : 1.0)
                                }
                            }
                        }
                    }
                }

                // Bulk Icon Pack Replacement Card (macOS 27 English-named icons)
                if engine.canUseSSV {
                    bulkSSVCard
                    SystemAppRemoveCard(engine: engine, t: t)
                }
            }
            .padding(.bottom, 16)
        }
    }

    private var bulkSSVCard: some View {
        let targets = engine.allBulkTargets
        let targetsById = Dictionary(uniqueKeysWithValues: targets.map { ($0.id, $0) })
        let selectedCount = engine.bulkMatches.filter { $0.isSelected && $0.targetId != nil }.count
        let matchedCount = engine.bulkMatches.filter { $0.targetId != nil }.count
        let unmatchedCount = engine.bulkMatches.count - matchedCount

        return GlyphBentoCard(accentGlow: GlyphPalette.violet, padding: 18) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(t.bulkTitle)
                            .font(.system(size: 15, weight: .bold))
                            .foregroundColor(GlyphPalette.textPrimary)
                        Text(t.bulkDesc)
                            .font(.system(size: 12))
                            .foregroundColor(GlyphPalette.textSecondary)
                    }
                    Spacer()
                    Button { pickBulkIconFolder() } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "folder.badge.plus")
                            Text(t.bulkChooseFolder)
                        }
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(GlyphPalette.obsidian)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .background(
                            LinearGradient(colors: [Color.white, GlyphPalette.violet], startPoint: .leading, endPoint: .trailing),
                            in: RoundedRectangle(cornerRadius: 10)
                        )
                    }
                    .buttonStyle(.plain)
                }

                VStack(alignment: .leading, spacing: 8) {
                    Toggle(isOn: $engine.bulkApplySquircle) {
                        Text(t.bulkSquircleToggle)
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(GlyphPalette.textSecondary)
                    }
                    .toggleStyle(.switch)
                    .controlSize(.small)

                    if engine.bulkApplySquircle {
                        SquircleStylePicker(
                            selection: $engine.squircleStyle,
                            classicLabel: t.squircleStyleClassic,
                            tahoeLabel: t.squircleStyleTahoe
                        )
                    }
                }

                if engine.bulkMatches.isEmpty {
                    VStack(spacing: 8) {
                        Image(systemName: "square.stack.3d.up.fill")
                            .font(.system(size: 26))
                            .foregroundColor(GlyphPalette.lilac)
                        Text(t.bulkDropHint)
                            .font(.system(size: 12.5, weight: .medium))
                            .foregroundColor(GlyphPalette.textSecondary)
                    }
                    .frame(maxWidth: .infinity, minHeight: 110)
                    .background(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(isBulkDropTargeted ? GlyphPalette.violet.opacity(0.16) : GlyphPalette.surface2)
                            .overlay(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .strokeBorder(
                                        isBulkDropTargeted ? GlyphPalette.violet : GlyphPalette.borderBright,
                                        style: StrokeStyle(lineWidth: 1.5, dash: [6, 5])
                                    )
                            )
                    )
                    .onDrop(of: [.fileURL], isTargeted: $isBulkDropTargeted) { providers in
                        handleBulkFolderDrop(providers)
                    }
                } else {
                    HStack(spacing: 10) {
                        GlyphStatusBadge(text: "\(t.bulkMatchedLabel): \(matchedCount)", color: GlyphPalette.emerald)
                        if unmatchedCount > 0 {
                            GlyphStatusBadge(text: "\(t.bulkUnmatchedLabel): \(unmatchedCount)", color: GlyphPalette.amber)
                        }
                        Spacer()
                        Button {
                            for i in engine.bulkMatches.indices {
                                engine.bulkMatches[i].isSelected = (engine.bulkMatches[i].targetId != nil)
                            }
                        } label: {
                            Text(t.bulkSelectAll)
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundColor(GlyphPalette.lilac)
                        }
                        .buttonStyle(.plain)

                        Button {
                            for i in engine.bulkMatches.indices {
                                engine.bulkMatches[i].isSelected = false
                            }
                        } label: {
                            Text(t.bulkClearAll)
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundColor(GlyphPalette.textSecondary)
                        }
                        .buttonStyle(.plain)
                    }

                    ScrollView {
                        LazyVStack(spacing: 6) {
                            ForEach($engine.bulkMatches) { $item in
                                BulkIconRowView(
                                    item: $item,
                                    targets: targets,
                                    targetsById: targetsById,
                                    skipLabel: t.bulkSkipTarget
                                )
                            }
                        }
                    }
                    .frame(minHeight: 180, maxHeight: 260)

                    HStack(spacing: 10) {
                        if engine.needsRebootForSSV {
                            Button {
                                engine.promptMacReboot()
                            } label: {
                                HStack(spacing: 6) {
                                    Image(systemName: "arrow.triangle.2.circlepath")
                                    Text(t.rebootNowBtn)
                                }
                                .font(.system(size: 12.5, weight: .bold))
                                .foregroundColor(GlyphPalette.obsidian)
                                .padding(.horizontal, 16)
                                .padding(.vertical, 10)
                                .background(GlyphPalette.emerald, in: RoundedRectangle(cornerRadius: 11))
                            }
                            .buttonStyle(.plain)
                        }
                        Spacer()
                        Button {
                            engine.applyBulkSSVIcons()
                        } label: {
                            HStack(spacing: 6) {
                                if engine.isBusy {
                                    ProgressView()
                                        .controlSize(.small)
                                } else {
                                    Image(systemName: "sparkles")
                                }
                                Text("\(t.bulkApplyBtn) (\(selectedCount))")
                            }
                            .font(.system(size: 13, weight: .bold))
                            .foregroundColor(GlyphPalette.obsidian)
                            .padding(.horizontal, 20)
                            .padding(.vertical, 10)
                            .background(LinearGradient(colors: [Color.white, GlyphPalette.violet], startPoint: .leading, endPoint: .trailing), in: RoundedRectangle(cornerRadius: 11))
                        }
                        .buttonStyle(.plain)
                        .disabled(!engine.canUseSSV || selectedCount == 0 || engine.isBusy)
                        .opacity((!engine.canUseSSV || selectedCount == 0 || engine.isBusy) ? 0.45 : 1.0)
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

                    LazyVGrid(columns: [
                        GridItem(.flexible(), spacing: 8),
                        GridItem(.flexible(), spacing: 8),
                        GridItem(.flexible(), spacing: 8),
                        GridItem(.flexible(), spacing: 8)
                    ], spacing: 8) {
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
                            .foregroundColor(GlyphPalette.obsidian)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(
                                LinearGradient(colors: [Color.white, GlyphPalette.violet], startPoint: .leading, endPoint: .trailing),
                                in: Capsule()
                            )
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
                            .foregroundColor(GlyphPalette.obsidian)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 7)
                            .background(
                                LinearGradient(colors: [Color.white, GlyphPalette.violet], startPoint: .leading, endPoint: .trailing),
                                in: Capsule()
                            )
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

    private func pickSSVSingleIconFile() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.png, .icns, .jpeg, .tiff, .svg, .image]
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        if panel.runModal() == .OK, let url = panel.url, let img = NSImage(contentsOf: url) {
            ssvPickedImage = img
            ssvPickedFileName = url.lastPathComponent
        }
    }

    private func handleSSVSingleDrop(_ providers: [NSItemProvider]) -> Bool {
        guard let provider = providers.first else { return false }
        if provider.hasItemConformingToTypeIdentifier(UTType.fileURL.identifier) {
            provider.loadItem(forTypeIdentifier: UTType.fileURL.identifier, options: nil) { item, _ in
                if let data = item as? Data,
                   let url = URL(dataRepresentation: data, relativeTo: nil),
                   let img = NSImage(contentsOf: url) {
                    DispatchQueue.main.async {
                        self.ssvPickedImage = img
                        self.ssvPickedFileName = url.lastPathComponent
                    }
                }
            }
            return true
        }
        return false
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

    private func pickBulkIconFolder() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        if panel.runModal() == .OK, let url = panel.url {
            engine.scanBulkIconFolder(url)
        }
    }

    private func handleBulkFolderDrop(_ providers: [NSItemProvider]) -> Bool {
        guard let provider = providers.first else { return false }
        if provider.hasItemConformingToTypeIdentifier(UTType.fileURL.identifier) {
            provider.loadItem(forTypeIdentifier: UTType.fileURL.identifier, options: nil) { item, _ in
                if let data = item as? Data, let url = URL(dataRepresentation: data, relativeTo: nil) {
                    var isDir: ObjCBool = false
                    if FileManager.default.fileExists(atPath: url.path, isDirectory: &isDir), isDir.boolValue {
                        DispatchQueue.main.async { self.engine.scanBulkIconFolder(url) }
                    }
                }
            }
            return true
        }
        return false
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

private struct BulkIconRowView: View {
    @Binding var item: BulkIconMatch
    let targets: [BulkTargetOption]
    let targetsById: [String: BulkTargetOption]
    let skipLabel: String

    private var pickerSelection: Binding<String> {
        Binding<String>(
            get: { item.targetId ?? "" },
            set: { newVal in
                item.targetId = newVal.isEmpty ? nil : newVal
                item.isSelected = !newVal.isEmpty
            }
        )
    }

    private var rowFill: Color {
        (item.isSelected && item.targetId != nil)
            ? GlyphPalette.violet.opacity(0.10)
            : GlyphPalette.surface2
    }

    var body: some View {
        HStack(spacing: 10) {
            Toggle("", isOn: $item.isSelected)
                .labelsHidden()
                .toggleStyle(.checkbox)
                .disabled(item.targetId == nil)

            if let img = NSImage(contentsOf: item.sourceURL) {
                Image(nsImage: img)
                    .resizable()
                    .interpolation(.high)
                    .aspectRatio(contentMode: .fit)
                    .frame(width: 30, height: 30)
                    .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
            }

            Text(item.sourceFileName)
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(GlyphPalette.textPrimary)
                .lineLimit(1)
                .frame(width: 170, alignment: .leading)

            Image(systemName: "arrow.right")
                .font(.system(size: 10, weight: .bold))
                .foregroundColor(item.targetId != nil ? GlyphPalette.emerald : GlyphPalette.textMuted)

            if let tid = item.targetId, let opt = targetsById[tid] {
                Image(nsImage: NSWorkspace.shared.icon(forFile: opt.targetPath))
                    .resizable()
                    .frame(width: 26, height: 26)
            }

            Picker("", selection: pickerSelection) {
                Text(skipLabel).tag("")
                ForEach(targets) { opt in
                    Text(opt.displayName).tag(opt.id)
                }
            }
            .labelsHidden()
            .frame(maxWidth: .infinity)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(rowFill))
    }
}

/// Multi-select SSV System App Remover card (only shown when SIP & Authenticated Root are disabled).
private struct SystemAppRemoveCard: View {
    @ObservedObject var engine: GlyphIconEngine
    let t: GlyphL10n

    @State private var selectedIDs: Set<String> = []
    @State private var filterText: String = ""

    private var filteredApps: [InstalledAppItem] {
        let base = engine.removableSystemApps
        let q = filterText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty else { return base }
        return base.filter { $0.name.localizedStandardContains(q) }
    }

    private var chosenApps: [InstalledAppItem] {
        engine.removableSystemApps.filter { selectedIDs.contains($0.id) }
    }

    var body: some View {
        GlyphBentoCard(accentGlow: GlyphPalette.rose, padding: 18) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 3) {
                        HStack(spacing: 7) {
                            Image(systemName: "trash.fill")
                                .foregroundColor(GlyphPalette.rose)
                            Text(t.removeSysTitle)
                                .font(.system(size: 15, weight: .bold))
                                .foregroundColor(GlyphPalette.textPrimary)
                        }
                        Text(t.removeSysDesc)
                            .font(.system(size: 12))
                            .foregroundColor(GlyphPalette.textSecondary)
                    }
                    Spacer()
                }

                HStack(spacing: 8) {
                    Image(systemName: "magnifyingglass")
                        .foregroundColor(GlyphPalette.textMuted)
                    TextField(t.searchApps, text: $filterText)
                        .textFieldStyle(.plain)
                        .font(.system(size: 12))
                        .foregroundColor(GlyphPalette.textPrimary)
                    if !selectedIDs.isEmpty {
                        Button(t.bulkClearAll) {
                            selectedIDs.removeAll()
                        }
                        .buttonStyle(.plain)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(GlyphPalette.rose)
                    }
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 7)
                .background(GlyphPalette.surface2, in: RoundedRectangle(cornerRadius: 10))
                .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(GlyphPalette.border, lineWidth: 1))

                ScrollView {
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 6) {
                        ForEach(filteredApps) { app in
                            let isPicked = selectedIDs.contains(app.id)
                            Button {
                                if isPicked {
                                    selectedIDs.remove(app.id)
                                } else {
                                    selectedIDs.insert(app.id)
                                }
                            } label: {
                                HStack(spacing: 8) {
                                    Image(systemName: isPicked ? "checkmark.circle.fill" : "circle")
                                        .font(.system(size: 14))
                                        .foregroundColor(isPicked ? GlyphPalette.rose : GlyphPalette.textMuted)
                                    Image(nsImage: NSWorkspace.shared.icon(forFile: app.url.path))
                                        .resizable()
                                        .frame(width: 22, height: 22)
                                    Text(app.name)
                                        .font(.system(size: 11.5, weight: isPicked ? .semibold : .medium))
                                        .foregroundColor(isPicked ? .white : GlyphPalette.textPrimary)
                                        .lineLimit(1)
                                    Spacer(minLength: 0)
                                }
                                .padding(.horizontal, 9)
                                .padding(.vertical, 6)
                                .background(
                                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                                        .fill(isPicked ? GlyphPalette.rose.opacity(0.18) : GlyphPalette.surface2)
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                                        .strokeBorder(isPicked ? GlyphPalette.rose.opacity(0.55) : GlyphPalette.border, lineWidth: 1)
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .frame(minHeight: 150, maxHeight: 210)

                HStack(spacing: 10) {
                    if engine.needsRebootForSSV {
                        Button {
                            engine.promptMacReboot()
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: "arrow.triangle.2.circlepath")
                                Text(t.rebootNowBtn)
                            }
                            .font(.system(size: 12.5, weight: .bold))
                            .foregroundColor(GlyphPalette.obsidian)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 9)
                            .background(GlyphPalette.emerald, in: RoundedRectangle(cornerRadius: 10))
                        }
                        .buttonStyle(.plain)
                    }
                    Spacer()
                    Button {
                        confirmAndDelete()
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "trash.fill")
                            Text("\(t.removeSysBtn) (\(chosenApps.count))")
                        }
                        .font(.system(size: 12.5, weight: .bold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 9)
                        .background(GlyphPalette.rose, in: RoundedRectangle(cornerRadius: 10))
                    }
                    .buttonStyle(.plain)
                    .disabled(chosenApps.isEmpty || engine.isBusy)
                    .opacity((chosenApps.isEmpty || engine.isBusy) ? 0.45 : 1.0)
                }
            }
        }
    }

    private func confirmAndDelete() {
        let targets = chosenApps
        guard !targets.isEmpty else { return }
        let alert = NSAlert()
        alert.alertStyle = .critical
        alert.messageText = t.removeSysConfirmTitle
        let names = targets.map { "• \($0.name).app" }.joined(separator: "\n")
        alert.informativeText = "\(t.removeSysConfirmMsg)\n\n\(names)"
        alert.addButton(withTitle: t.deleteConfirmBtn)
        alert.addButton(withTitle: t.cancelBtn)
        if alert.runModal() == .alertFirstButtonReturn {
            selectedIDs.removeAll()
            engine.removeSSVSystemApps(targets)
        }
    }
}

/// Sleek two-option segmented selector for Classic (macOS 11–15) vs macOS 26/27 (Rounded Liquid Glass) squircle mask.
private struct SquircleStylePicker: View {
    @Binding var selection: SquircleStyle
    let classicLabel: String
    let tahoeLabel: String

    var body: some View {
        HStack(spacing: 6) {
            styleButton(.classic, label: classicLabel, cornerRadius: 3.5)
            styleButton(.macOS26, label: tahoeLabel, cornerRadius: 6.0)
        }
    }

    private func styleButton(_ style: SquircleStyle, label: String, cornerRadius: CGFloat) -> some View {
        let active = (selection == style)
        let fg: Color = active ? GlyphPalette.obsidian : GlyphPalette.textSecondary
        let bg: Color = active ? GlyphPalette.lilac : GlyphPalette.surface
        let border: Color = active ? GlyphPalette.lilac : GlyphPalette.border

        return Button {
            selection = style
        } label: {
            HStack(spacing: 7) {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(fg, lineWidth: 1.5)
                    .frame(width: 14, height: 14)
                Text(label)
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundColor(fg)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 10)
            .padding(.vertical, 6.5)
            .background(RoundedRectangle(cornerRadius: 9, style: .continuous).fill(bg))
            .overlay(RoundedRectangle(cornerRadius: 9, style: .continuous).strokeBorder(border, lineWidth: 1))
            .contentShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
        }
        .buttonStyle(.plain)
        .contentShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
    }
}

/// Three-option segmented selector for PNG tile background: Original, White macOS Icon, or Black macOS Icon.
private struct IconBackdropPicker: View {
    @Binding var selection: IconBackdropMode
    let originalLabel: String
    let whiteLabel: String
    let darkLabel: String

    var body: some View {
        HStack(spacing: 6) {
            modeButton(.original, label: originalLabel)
            modeButton(.white, label: whiteLabel)
            modeButton(.dark, label: darkLabel)
        }
    }

    private func modeButton(_ mode: IconBackdropMode, label: String) -> some View {
        let active = (selection == mode)
        let fg: Color = active ? GlyphPalette.obsidian : GlyphPalette.textSecondary
        let bg: Color = active ? GlyphPalette.lilac : GlyphPalette.surface
        let border: Color = active ? GlyphPalette.lilac : GlyphPalette.border

        return Button {
            selection = mode
        } label: {
            HStack(spacing: 6) {
                swatch(for: mode)
                Text(label)
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundColor(fg)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 8)
            .padding(.vertical, 6.5)
            .background(RoundedRectangle(cornerRadius: 9, style: .continuous).fill(bg))
            .overlay(RoundedRectangle(cornerRadius: 9, style: .continuous).strokeBorder(border, lineWidth: 1))
            .contentShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
        }
        .buttonStyle(.plain)
        .contentShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
    }

    @ViewBuilder
    private func swatch(for mode: IconBackdropMode) -> some View {
        switch mode {
        case .original:
            RoundedRectangle(cornerRadius: 4, style: .continuous)
                .fill(LinearGradient(colors: [Color.white.opacity(0.35), Color.black.opacity(0.35)], startPoint: .topLeading, endPoint: .bottomTrailing))
                .overlay(RoundedRectangle(cornerRadius: 4, style: .continuous).strokeBorder(Color.white.opacity(0.35), lineWidth: 1))
                .frame(width: 13, height: 13)
        case .white:
            RoundedRectangle(cornerRadius: 4, style: .continuous)
                .fill(Color.white)
                .overlay(RoundedRectangle(cornerRadius: 4, style: .continuous).strokeBorder(Color.black.opacity(0.22), lineWidth: 1))
                .frame(width: 13, height: 13)
        case .dark:
            RoundedRectangle(cornerRadius: 4, style: .continuous)
                .fill(Color(red: 0.09, green: 0.09, blue: 0.11))
                .overlay(RoundedRectangle(cornerRadius: 4, style: .continuous).strokeBorder(Color.white.opacity(0.40), lineWidth: 1))
                .frame(width: 13, height: 13)
        }
    }
}
