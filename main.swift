import Cocoa
@preconcurrency import WebKit

// MARK: - Storage (~/Library/Application Support/Daybook)

final class Store {
    let dir: URL
    let dataURL: URL
    let backupDir: URL

    init() {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        dir = base.appendingPathComponent("Daybook", isDirectory: true)
        dataURL = dir.appendingPathComponent("daybook.json")
        backupDir = dir.appendingPathComponent("Backups", isDirectory: true)
        try? FileManager.default.createDirectory(at: backupDir, withIntermediateDirectories: true)
    }

    func load() throws -> String {
        guard FileManager.default.fileExists(atPath: dataURL.path) else { return "" }
        return try String(contentsOf: dataURL, encoding: .utf8)
    }

    func save(_ text: String) throws {
        try text.write(to: dataURL, atomically: true, encoding: .utf8)
        // One backup per day, keep the latest 30
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        let backup = backupDir.appendingPathComponent("daybook-\(f.string(from: Date())).json")
        try? text.write(to: backup, atomically: true, encoding: .utf8)
        pruneBackups()
    }

    private func pruneBackups() {
        guard let files = try? FileManager.default.contentsOfDirectory(at: backupDir, includingPropertiesForKeys: nil) else { return }
        let sorted = files.filter { $0.pathExtension == "json" }.sorted { $0.lastPathComponent > $1.lastPathComponent }
        for old in sorted.dropFirst(30) { try? FileManager.default.removeItem(at: old) }
    }

}

// MARK: - JavaScript bridge

final class Bridge: NSObject, WKScriptMessageHandlerWithReply {
    let store = Store()
    weak var window: NSWindow?

    func userContentController(_ userContentController: WKUserContentController,
                               didReceive message: WKScriptMessage,
                               replyHandler: @escaping (Any?, String?) -> Void) {
        guard let body = message.body as? [String: Any], let action = body["action"] as? String else {
            replyHandler(nil, "Bad request")
            return
        }
        let value = body["value"] as? String ?? ""

        switch action {
        case "load":
            do { replyHandler(try store.load(), nil) } catch { replyHandler(nil, error.localizedDescription) }
        case "save":
            do { try store.save(value); replyHandler("ok", nil) } catch { replyHandler(nil, error.localizedDescription) }
        case "export":
            exportData(value, replyHandler)
        case "import":
            importData(replyHandler)
        case "reveal":
            if FileManager.default.fileExists(atPath: store.dataURL.path) {
                NSWorkspace.shared.activateFileViewerSelecting([store.dataURL])
            } else {
                NSWorkspace.shared.open(store.dir)
            }
            replyHandler("ok", nil)
        default:
            replyHandler(nil, "Unknown action")
        }
    }

    private func exportData(_ text: String, _ reply: @escaping (Any?, String?) -> Void) {
        let panel = NSSavePanel()
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        panel.nameFieldStringValue = "daybook-\(f.string(from: Date())).json"
        panel.canCreateDirectories = true
        let done: (NSApplication.ModalResponse) -> Void = { resp in
            guard resp == .OK, let url = panel.url else { reply("", nil); return }
            do { try text.write(to: url, atomically: true, encoding: .utf8); reply("saved", nil) }
            catch { reply(nil, error.localizedDescription) }
        }
        if let w = window { panel.beginSheetModal(for: w, completionHandler: done) } else { done(panel.runModal()) }
    }

    private func importData(_ reply: @escaping (Any?, String?) -> Void) {
        let panel = NSOpenPanel()
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = false
        panel.message = "Choose a Daybook export (.json)"
        let done: (NSApplication.ModalResponse) -> Void = { resp in
            guard resp == .OK, let url = panel.url else { reply("", nil); return }
            do { reply(try String(contentsOf: url, encoding: .utf8), nil) }
            catch { reply(nil, error.localizedDescription) }
        }
        if let w = window { panel.beginSheetModal(for: w, completionHandler: done) } else { done(panel.runModal()) }
    }
}

// MARK: - App

final class AppDelegate: NSObject, NSApplicationDelegate {
    var window: NSWindow!
    let bridge = Bridge()

    func applicationDidFinishLaunching(_ notification: Notification) {
        buildMenu()

        let config = WKWebViewConfiguration()
        config.userContentController.addScriptMessageHandler(bridge, contentWorld: .page, name: "daybook")
        let webView = WKWebView(frame: .zero, configuration: config)
        if #available(macOS 13.3, *) { webView.isInspectable = true }

        window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 1180, height: 800),
                          styleMask: [.titled, .closable, .miniaturizable, .resizable],
                          backing: .buffered, defer: false)
        window.title = "Daybook"
        window.titlebarAppearsTransparent = true
        window.titleVisibility = .hidden
        window.backgroundColor = NSColor(srgbRed: 0xED / 255.0, green: 0xF0 / 255.0, blue: 0xF3 / 255.0, alpha: 1)
        window.appearance = NSAppearance(named: .aqua)
        window.minSize = NSSize(width: 920, height: 620)
        window.contentView = webView
        window.center()
        window.setFrameAutosaveName("DaybookMainWindow")
        bridge.window = window

        if let url = Bundle.main.url(forResource: "index", withExtension: "html") {
            webView.loadFileURL(url, allowingReadAccessTo: url.deletingLastPathComponent())
        }
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }

    private func buildMenu() {
        let main = NSMenu()

        let appItem = NSMenuItem()
        main.addItem(appItem)
        let appMenu = NSMenu()
        appMenu.addItem(withTitle: "About Daybook", action: #selector(NSApplication.orderFrontStandardAboutPanel(_:)), keyEquivalent: "")
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle: "Hide Daybook", action: #selector(NSApplication.hide(_:)), keyEquivalent: "h")
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle: "Quit Daybook", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        appItem.submenu = appMenu

        // Edit menu is required for copy/paste/undo shortcuts to work in text fields
        let editItem = NSMenuItem()
        main.addItem(editItem)
        let edit = NSMenu(title: "Edit")
        edit.addItem(withTitle: "Undo", action: Selector(("undo:")), keyEquivalent: "z")
        let redo = edit.addItem(withTitle: "Redo", action: Selector(("redo:")), keyEquivalent: "z")
        redo.keyEquivalentModifierMask = [.command, .shift]
        edit.addItem(.separator())
        edit.addItem(withTitle: "Cut", action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        edit.addItem(withTitle: "Copy", action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        edit.addItem(withTitle: "Paste", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        edit.addItem(withTitle: "Select All", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
        editItem.submenu = edit

        let winItem = NSMenuItem()
        main.addItem(winItem)
        let win = NSMenu(title: "Window")
        win.addItem(withTitle: "Minimize", action: #selector(NSWindow.performMiniaturize(_:)), keyEquivalent: "m")
        win.addItem(withTitle: "Close", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
        winItem.submenu = win
        NSApp.windowsMenu = win

        NSApp.mainMenu = main
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.regular)
app.run()
