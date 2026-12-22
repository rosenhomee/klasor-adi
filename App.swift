import AppKit
#if canImport(RenameCore)
import RenameCore
#endif

@main
final class AppDelegate: NSObject, NSApplicationDelegate, NSTableViewDataSource, NSTableViewDelegate {
    private var window: NSWindow!
    private let table = NSTableView()
    private let pathLabel = NSTextField(labelWithString: "Başlamak için bir klasör seçin.")
    private let status = NSTextField(labelWithString: "Örnek: Tatil → Tatil_001.jpg, Tatil_002.png")
    private var renameButton: NSButton!
    private var undoButton: NSButton!
    private var folder: URL?
    private var rows: [Rename] = []
    private var undo: [Rename] = []
    private var changeCount: Int { rows.filter { $0.source != $0.destination }.count }

    static func main() {
        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.delegate = delegate
        app.setActivationPolicy(.regular)
        withExtendedLifetime(delegate) { app.run() }
    }
    func applicationDidFinishLaunching(_ notification: Notification) {
        let menu = NSMenu()
        let appItem = NSMenuItem(); menu.addItem(appItem)
        let appMenu = NSMenu(); appItem.submenu = appMenu
        appMenu.addItem(withTitle: "Çıkış", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        NSApplication.shared.mainMenu = menu
        window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 840, height: 560), styleMask: [.titled, .closable, .miniaturizable, .resizable], backing: .buffered, defer: false)
        window.title = "Klasör Adı"
        window.minSize = NSSize(width: 720, height: 460)
        let content = window.contentView!
        let title = NSTextField(labelWithString: "Klasör Adı")
        title.font = .systemFont(ofSize: 30, weight: .bold)
        let subtitle = NSTextField(labelWithString: "Dosyalarınıza bulundukları klasörün adını verin.")
        subtitle.textColor = .secondaryLabelColor
        let choose = NSButton(title: "Klasör Seç…", target: self, action: #selector(selectFolder))
        choose.bezelStyle = .rounded; choose.keyEquivalent = "o"
        let header = NSStackView(views: [title, NSView(), choose]); header.orientation = .horizontal
        pathLabel.lineBreakMode = .byTruncatingMiddle; pathLabel.isSelectable = true
        for (id, name) in [("old", "Şimdiki ad"), ("new", "Yeni ad")] {
            let column = NSTableColumn(identifier: NSUserInterfaceItemIdentifier(id))
            column.title = name; column.width = 360; table.addTableColumn(column)
        }
        table.dataSource = self; table.delegate = self; table.usesAlternatingRowBackgroundColors = true
        table.columnAutoresizingStyle = .uniformColumnAutoresizingStyle
        let scroll = NSScrollView(); scroll.documentView = table; scroll.hasVerticalScroller = true; scroll.borderType = .bezelBorder
        let note = NSTextField(wrappingLabelWithString: "Uzantılar korunur. Alt klasörler, gizli dosyalar ve sembolik bağlantılar işlenmez.")
        note.font = .systemFont(ofSize: 11); note.textColor = .secondaryLabelColor
        undoButton = NSButton(title: "Geri Al", target: self, action: #selector(revert))
        let refreshButton = NSButton(title: "Yenile", target: self, action: #selector(refresh))
        renameButton = NSButton(title: "Yeniden Adlandır", target: self, action: #selector(apply))
        for button in [undoButton!, refreshButton, renameButton!] { button.bezelStyle = .rounded }
        renameButton.keyEquivalent = "\r"
        let actions = NSStackView(views: [NSView(), undoButton, refreshButton, renameButton]); actions.orientation = .horizontal
        status.textColor = .secondaryLabelColor; status.font = .systemFont(ofSize: 12)
        let stack = NSStackView(views: [header, subtitle, pathLabel, scroll, note, status, actions])
        stack.orientation = .vertical; stack.alignment = .leading; stack.spacing = 16
        stack.translatesAutoresizingMaskIntoConstraints = false; content.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: 24),
            stack.trailingAnchor.constraint(equalTo: content.trailingAnchor, constant: -24),
            stack.topAnchor.constraint(equalTo: content.topAnchor, constant: 24),
            stack.bottomAnchor.constraint(equalTo: content.bottomAnchor, constant: -24),
            header.widthAnchor.constraint(equalTo: stack.widthAnchor),
            scroll.widthAnchor.constraint(equalTo: stack.widthAnchor),
            scroll.heightAnchor.constraint(greaterThanOrEqualToConstant: 150),
            actions.widthAnchor.constraint(equalTo: stack.widthAnchor)
        ])
        updateButtons(); window.center(); window.makeKeyAndOrderFront(nil)
        NSApplication.shared.activate(ignoringOtherApps: true)
    }
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
    func numberOfRows(in tableView: NSTableView) -> Int { rows.count }
    func tableView(_ tableView: NSTableView, viewFor tableColumn: NSTableColumn?, row: Int) -> NSView? {
        let item = rows[row]
        let label = NSTextField(labelWithString: tableColumn?.identifier.rawValue == "old" ? item.source.lastPathComponent : item.destination.lastPathComponent)
        label.lineBreakMode = .byTruncatingMiddle
        if tableColumn?.identifier.rawValue == "new" { label.textColor = .systemBlue }
        return label
    }
    private func updateButtons() {
        renameButton.title = "\(changeCount) Dosyayı Yeniden Adlandır"
        renameButton.isEnabled = changeCount > 0; undoButton.isEnabled = !undo.isEmpty
    }
    private func report(_ error: Error) { let alert = NSAlert(error: error); alert.runModal() }
    @objc private func selectFolder() {
        let panel = NSOpenPanel(); panel.canChooseDirectories = true; panel.canChooseFiles = false; panel.allowsMultipleSelection = false
        if panel.runModal() == .OK, let url = panel.url { folder = url; undo = []; rows = []; pathLabel.stringValue = url.path; refresh() }
    }
    @objc private func refresh() {
        guard let folder else { return }
        do { rows = try Renamer.plan(folder: folder); status.stringValue = "\(rows.count) dosya • \(changeCount) ad değişikliği" }
        catch { rows = []; report(error) }
        table.reloadData(); updateButtons()
    }
    @objc private func apply() {
        let alert = NSAlert(); alert.messageText = "Dosyalar yeniden adlandırılsın mı?"
        alert.informativeText = "Önizlemedeki \(changeCount) dosyanın adı değişecek. Bu oturumda son işlemi geri alabilirsiniz."
        alert.addButton(withTitle: "Yeniden Adlandır"); alert.addButton(withTitle: "İptal")
        guard alert.runModal() == .alertFirstButtonReturn else { return }
        do {
            let changes = rows.filter { $0.source != $0.destination }
            try Renamer.apply(changes); undo = Renamer.reversed(changes)
            refresh(); status.stringValue = "\(changes.count) dosya yeniden adlandırıldı."
        } catch { report(error); refresh() }
    }
    @objc private func revert() {
        do { try Renamer.apply(undo); undo = []; refresh(); status.stringValue = "Son işlem geri alındı." }
        catch { report(error); refresh() }
    }
}
