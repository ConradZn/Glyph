import Foundation

enum GlyphLang: String, CaseIterable, Identifiable {
    case cs = "cs"
    case en = "en"
    case sk = "sk"
    case de = "de"
    case es = "es"
    case it = "it"

    var id: String { rawValue }
    var shortCode: String { rawValue.uppercased() }

    var displayName: String {
        switch self {
        case .cs: return "Čeština"
        case .en: return "English"
        case .sk: return "Slovenčina"
        case .de: return "Deutsch"
        case .es: return "Español"
        case .it: return "Italiano"
        }
    }

    static var defaultForSystem: GlyphLang {
        let p = Locale.preferredLanguages.first?.lowercased() ?? "en"
        if p.hasPrefix("cs") { return .cs }
        if p.hasPrefix("sk") { return .sk }
        if p.hasPrefix("de") { return .de }
        if p.hasPrefix("es") { return .es }
        if p.hasPrefix("it") { return .it }
        return .en
    }
}

struct GlyphL10n {
    let lang: GlyphLang

    private func pick(cs: String, en: String, sk: String, de: String, es: String, it: String) -> String {
        switch lang {
        case .cs: return cs
        case .en: return en
        case .sk: return sk
        case .de: return de
        case .es: return es
        case .it: return it
        }
    }

    // Tabs
    var tabApps: String { pick(cs: "Aplikace", en: "Apps", sk: "Aplikácie", de: "Apps", es: "Apps", it: "App") }
    var tabFolders: String { pick(cs: "Složky & Dock", en: "Folders & Dock", sk: "Priečinky & Dock", de: "Ordner & Dock", es: "Carpetas & Dock", it: "Cartelle & Dock") }
    var tabSystemSSV: String { pick(cs: "Systém SSV", en: "System SSV", sk: "Systém SSV", de: "System SSV", es: "Sistema SSV", it: "Sistema SSV") }
    var tabSettings: String { pick(cs: "Nastavení", en: "Settings", sk: "Nastavenia", de: "Einstellungen", es: "Ajustes", it: "Impostazioni") }

    // SIP Status
    var sipEnabled: String { pick(cs: "SIP zapnutý", en: "SIP Enabled", sk: "SIP zapnutý", de: "SIP aktiv", es: "SIP activo", it: "SIP attivo") }
    var sipDisabled: String { pick(cs: "SIP vypnutý · SSV OK", en: "SIP Off · SSV Ready", sk: "SIP vypnutý · SSV OK", de: "SIP aus · SSV bereit", es: "SIP off · SSV listo", it: "SIP off · SSV pronto") }
    var recheckSIP: String { pick(cs: "Ověřit SIP", en: "Recheck SIP", sk: "Overiť SIP", de: "SIP prüfen", es: "Comprobar SIP", it: "Verifica SIP") }

    // Apps Tab
    var searchApps: String { pick(cs: "Hledat aplikaci...", en: "Search apps...", sk: "Hľadať aplikáciu...", de: "Apps suchen...", es: "Buscar apps...", it: "Cerca app...") }
    var userAppsTitle: String { pick(cs: "Aplikace (funguje se SIPem)", en: "Apps (Works with SIP On)", sk: "Aplikácie (funguje so SIP)", de: "Apps (Mit aktivem SIP)", es: "Apps (Funciona con SIP)", it: "App (Funziona con SIP)") }
    var dropIconPrompt: String { pick(cs: "Přetáhni sem novou ikonu\n(PNG, ICNS, JPG, SVG)", en: "Drop a new icon here\n(PNG, ICNS, JPG, SVG)", sk: "Pretiahni sem novú ikonu\n(PNG, ICNS, JPG, SVG)", de: "Neues Icon hier ablegen\n(PNG, ICNS, JPG, SVG)", es: "Arrastra un icono aquí\n(PNG, ICNS, JPG, SVG)", it: "Trascina qui una nuova icona\n(PNG, ICNS, JPG, SVG)") }
    var chooseFile: String { pick(cs: "Vybrat soubor", en: "Choose Image", sk: "Vybrať súbor", de: "Datei wählen", es: "Elegir imagen", it: "Scegli file") }
    var autoSquircleTitle: String { pick(cs: "Auto macOS Squircle", en: "Auto macOS Squircle", sk: "Auto macOS Squircle", de: "Auto macOS Squircle", es: "Auto macOS Squircle", it: "Auto macOS Squircle") }
    var autoSquircleDesc: String { pick(cs: "Automaticky ořízne obrázek do tvaru macOS ikony se stínem", en: "Automatically masks images into a macOS squircle with shadow", sk: "Automaticky oreže obrázok do tvaru macOS ikony s tieňom", de: "Schneidet Bilder automatisch in macOS-Squircle-Form", es: "Recorta imágenes automáticamente en formato macOS", it: "Ritaglia automaticamente le immagini in stile macOS") }
    var applyIcon: String { pick(cs: "Použít ikonu", en: "Apply Icon", sk: "Použiť ikonu", de: "Icon anwenden", es: "Aplicar icono", it: "Applica icona") }
    var restoreOriginal: String { pick(cs: "Obnovit originál", en: "Restore Original", sk: "Obnoviť originál", de: "Original herstellen", es: "Restaurar original", it: "Ripristina originale") }
    var selectAppHint: String { pick(cs: "Vyber aplikaci vlevo pro změnu ikony", en: "Select an app on the left to customize its icon", sk: "Vyber aplikáciu vľavo pre zmenu ikony", de: "Wähle links eine App aus", es: "Selecciona una app a la izquierda", it: "Seleziona un'app a sinistra") }
    var customBadge: String { pick(cs: "Vlastní", en: "Custom", sk: "Vlastná", de: "Angepasst", es: "Personalizado", it: "Personalizzata") }

    // Folders & Dock Launchers Tab
    var folderCardTitle: String { pick(cs: "Vlastní ikona složky nebo disku", en: "Custom Folder or Drive Icon", sk: "Vlastná ikona priečinka alebo disku", de: "Ordner- oder Laufwerks-Icon", es: "Icono de carpeta o disco", it: "Icona cartella o disco") }
    var folderCardDesc: String { pick(cs: "Funguje se 100% zapnutým SIPem — vyber libovolnou složku, soubor nebo externí disk", en: "Works with full SIP enabled — customize any folder, file, or external drive", sk: "Funguje so 100% zapnutým SIP — vyber ľubovoľný priečinok, súbor alebo disk", de: "Funktioniert mit aktivem SIP — für beliebige Ordner, Dateien oder Laufwerke", es: "Funciona con SIP activo — personaliza cualquier carpeta, archivo o unidad", it: "Funziona con SIP attivo — personalizza qualsiasi cartella, file o disco") }
    var chooseFolder: String { pick(cs: "Vybrat složku / disk", en: "Choose Folder / Drive", sk: "Vybrať priečinok / disk", de: "Ordner / Laufwerk wählen", es: "Elegir carpeta / disco", it: "Scegli cartella / disco") }

    var dockLauncherTitle: String { pick(cs: "Dock Launcher pro Apple aplikace (i se SIPem!)", en: "Dock Launcher for Apple Apps (SIP-Safe!)", sk: "Dock Launcher pre Apple aplikácie (aj so SIP!)", de: "Dock-Launcher für Apple-Apps (SIP-sicher!)", es: "Lanzador Dock para Apps de Apple (con SIP)", it: "Dock Launcher per App Apple (con SIP!)") }
    var dockLauncherDesc: String { pick(cs: "Vytvoří lehký nativní launcher v ~/Applications/Glyph Launchers s tvojí ikonou pro Safari, Poznámky, Mail apod. — bez vypínání SIPu", en: "Creates a native lightweight wrapper in ~/Applications/Glyph Launchers with your custom icon for Safari, Notes, Mail, etc. — without disabling SIP", sk: "Vytvorí ľahký natívny launcher v ~/Applications/Glyph Launchers s tvojou ikonou pre Safari, Poznámky, Mail — bez vypínania SIP", de: "Erstellt einen nativen Launcher in ~/Applications/Glyph Launchers mit deinem Icon für Safari, Notizen, Mail — ohne SIP zu deaktivieren", es: "Crea un lanzador nativo en ~/Applications/Glyph Launchers con tu icono para Safari, Notas, Mail — sin desactivar SIP", it: "Crea un launcher nativo in ~/Applications/Glyph Launchers con la tua icona per Safari, Note, Mail — senza disattivare SIP") }
    var createLauncherBtn: String { pick(cs: "Vytvořit Dock Launcher", en: "Create Dock Launcher", sk: "Vytvoriť Dock Launcher", de: "Launcher erstellen", es: "Crear lanzador Dock", it: "Crea Dock Launcher") }
    var openLaunchersFolder: String { pick(cs: "Otevřít složku", en: "Reveal Folder", sk: "Otvoriť priečinok", de: "Ordner öffnen", es: "Abrir carpeta", it: "Apri cartella") }

    // System SSV Tab (No-SIP Mode)
    var ssvTitle: String { pick(cs: "SSV Systémový režim (bez SIPu)", en: "SSV System Mode (SIP Disabled)", sk: "SSV Systémový režim (bez SIP)", de: "SSV-Systemmodus (SIP aus)", es: "Modo Sistema SSV (Sin SIP)", it: "Modalità Sistema SSV (Senza SIP)") }
    var ssvLockedTitle: String { pick(cs: "SIP nebo Authenticated Root je zapnutý", en: "SIP or Authenticated Root is Enabled", sk: "SIP alebo Authenticated Root je zapnutý", de: "SIP oder Authenticated Root ist aktiv", es: "SIP o Authenticated Root está activo", it: "SIP o Authenticated Root è attivo") }
    var ssvLockedDesc: String { pick(cs: "Přímá úprava /System/Applications a ikony Finderu vyžaduje vypnutí SIPu a Authenticated Root v Recovery Mode. Pokud nechceš vypínat SIP, použij záložku Složky & Dock (SIP-safe Launchery).", en: "Directly modifying /System/Applications and the Finder Dock icon requires disabling SIP and Authenticated Root in Recovery Mode. To keep SIP enabled, use the SIP-safe Launchers in Folders & Dock.", sk: "Priama úprava /System/Applications a ikony Finderu vyžaduje vypnutie SIP a Authenticated Root v Recovery Mode. Ak chceš nechať SIP zapnutý, použi Složky & Dock.", de: "Das direkte Ändern von /System/Applications und des Finder-Icons erfordert deaktiviertes SIP und Authenticated Root im Recovery Mode.", es: "Modificar /System/Applications y el icono de Finder directamente requiere desactivar SIP y Authenticated Root en Modo Recuperación.", it: "Modificare direttamente /System/Applications e l'icona del Finder richiede SIP e Authenticated Root disattivati in Recovery Mode.") }
    var mountSSVBtn: String { pick(cs: "1. Připojit SSV Root", en: "1. Mount SSV Root", sk: "1. Pripojiť SSV Root", de: "1. SSV Root einhängen", es: "1. Montar SSV Root", it: "1. Monta SSV Root") }
    var ssvMountedBadge: String { pick(cs: "SSV připojeno (/tmp/glyph_mount)", en: "SSV Mounted (/tmp/glyph_mount)", sk: "SSV pripojené (/tmp/glyph_mount)", de: "SSV eingehängt", es: "SSV montado", it: "SSV montato") }
    var replaceSystemAppBtn: String { pick(cs: "2. Nahradit ikonu systémové appky", en: "2. Replace System App Icon", sk: "2. Nahradiť ikonu systémovej appky", de: "2. System-App-Icon ersetzen", es: "2. Reemplazar icono de app", it: "2. Sostituisci icona app di sistema") }
    var replaceFinderBtn: String { pick(cs: "2. Nahradit ikonu Finderu v Docku", en: "2. Replace Finder Dock Icon", sk: "2. Nahradiť ikonu Finderu v Docku", de: "2. Finder-Dock-Icon ersetzen", es: "2. Reemplazar icono de Finder", it: "2. Sostituisci icona Finder") }
    var commitSnapshotBtn: String { pick(cs: "3. Uložit Snapshot (bless) & vyčistit cache", en: "3. Commit Snapshot (bless) & Flush Cache", sk: "3. Uložiť Snapshot (bless) & vyčistiť cache", de: "3. Snapshot sichern (bless) & Cache leeren", es: "3. Guardar Snapshot (bless) y limpiar caché", it: "3. Salva Snapshot (bless) e pulisci cache") }
    var copyCommands: String { pick(cs: "Kopírovat příkazy", en: "Copy Commands", sk: "Kopírovať príkazy", de: "Befehle kopieren", es: "Copiar comandos", it: "Copia comandi") }
    var copiedLabel: String { pick(cs: "Zkopírováno ✓", en: "Copied ✓", sk: "Skopírované ✓", de: "Kopiert ✓", es: "Copiado ✓", it: "Copiato ✓") }

    // Settings
    var languageTitle: String { pick(cs: "Jazyk aplikace", en: "App Language", sk: "Jazyk aplikácie", de: "App-Sprache", es: "Idioma de la app", it: "Lingua app") }
    var flushDockTitle: String { pick(cs: "Obnovit ikony a restartovat Dock", en: "Flush Icon Cache & Restart Dock", sk: "Obnoviť ikony a reštartovať Dock", de: "Icon-Cache leeren & Dock neu starten", es: "Limpiar caché y reiniciar Dock", it: "Pulisci cache icone e riavvia Dock") }
    var flushDockBtn: String { pick(cs: "Restartovat Dock", en: "Restart Dock", sk: "Reštartovať Dock", de: "Dock neu starten", es: "Reiniciar Dock", it: "Riavvia Dock") }
    var restoreAllTitle: String { pick(cs: "Spravované zálohy ikon", en: "Managed Icon Backups", sk: "Spravované zálohy ikon", de: "Verwaltete Icon-Backups", es: "Copias de iconos", it: "Backup icone gestite") }
    var restoreAllBtn: String { pick(cs: "Obnovit vše na originál", en: "Restore All to Default", sk: "Obnoviť všetko na originál", de: "Alle zurücksetzen", es: "Restaurar todo", it: "Ripristina tutto") }
    var noBackupsLabel: String { pick(cs: "Zatím žádné upravené ikony", en: "No customized icons yet", sk: "Zatiaľ žiadne upravené ikony", de: "Noch keine angepassten Icons", es: "Aún no hay iconos personalizados", it: "Nessuna icona personalizzata") }
}
