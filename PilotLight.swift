import Cocoa
import SwiftUI
import UniformTypeIdentifiers
import ServiceManagement

// MARK: Settings

enum K {
    static let command = "command", style = "style", size = "size"
    static let onColor = "onColor", offColor = "offColor" // "" = follow the menu bar's color
    static let onSymbol = "onSymbol", offSymbol = "offSymbol"
    static let onText = "onText", offText = "offText", pill = "pill"
    static let onImage = "onImage", offImage = "offImage", imageTemplate = "imageTemplate"
    static let onOpacity = "onOpacity", offOpacity = "offOpacity"
}

enum Style: String, CaseIterable, Identifiable {
    case symbol, text, image
    var id: String { rawValue }
    var label: String { ["symbol": "Symbol", "text": "Text", "image": "Image"][rawValue]! }
}

struct Preset: Identifiable {
    let name: String
    let values: [String: Any]
    var id: String { name }
}

func sym(_ name: String, _ on: String, _ off: String, onColor: String = "#34C759", offColor: String = "") -> Preset {
    Preset(name: name, values: [K.style: "symbol", K.onSymbol: on, K.offSymbol: off, K.onColor: onColor, K.offColor: offColor])
}

func txt(_ name: String, _ on: String, _ off: String, pill: Bool, onColor: String = "#34C759", offColor: String = "") -> Preset {
    Preset(name: name, values: [K.style: "text", K.onText: on, K.offText: off, K.pill: pill, K.onColor: onColor, K.offColor: offColor])
}

let presets: [[Preset]] = [
    [ // PilotLight's own flame, bundled in the app: lit while running, gone grey when stopped
        Preset(name: "Flame", values: [K.style: "image", K.onImage: "flame-lit.png", K.offImage: "flame-stale.png", K.imageTemplate: false]),
    ],
    [
        sym("Dot", "circle.fill", "circle.fill"),
        sym("Dot & Ring", "circle.fill", "circle"),
        sym("Target", "smallcircle.filled.circle.fill", "smallcircle.circle"),
        sym("Sparkle", "sparkle", "sparkle"),
    ],
    [ // Monochrome: like built-in menu extras, state shows in the glyph, not the color
        sym("Network", "network", "network.slash", onColor: ""),
        sym("Cable", "cable.connector", "cable.connector.slash", onColor: ""),
        sym("Antenna", "antenna.radiowaves.left.and.right", "antenna.radiowaves.left.and.right.slash", onColor: ""),
        sym("Bolt", "bolt.horizontal.fill", "bolt.horizontal", onColor: ""),
        sym("Link", "link.circle.fill", "link.circle", onColor: ""),
    ],
    [
        txt("ON / OFF Pill", "ON", "OFF", pill: true),
        txt("UP / DOWN Pill", "UP", "DOWN", pill: true),
        txt("Word", "live", "idle", pill: false, offColor: "#8E8E93"),
        txt("Arrows", "⇄", "⇸", pill: false, onColor: ""),
    ],
]

extension NSColor {
    convenience init?(hex: String) {
        guard hex.hasPrefix("#"), hex.count == 7, let v = Int(hex.dropFirst(), radix: 16) else { return nil }
        self.init(srgbRed: CGFloat(v >> 16 & 255) / 255, green: CGFloat(v >> 8 & 255) / 255, blue: CGFloat(v & 255) / 255, alpha: 1)
    }
    var hex: String {
        let c = usingColorSpace(.sRGB) ?? self
        return String(format: "#%02X%02X%02X", Int((c.redComponent * 255).rounded()), Int((c.greenComponent * 255).rounded()), Int((c.blueComponent * 255).rounded()))
    }
}

// MARK: Light rendering

func textImage(_ s: String, size: CGFloat, color: NSColor?, pill: Bool) -> NSImage {
    let font = NSFont.systemFont(ofSize: pill ? size * 0.85 : size, weight: pill ? .bold : .medium)
    let str = NSAttributedString(string: s, attributes: [.font: font, .foregroundColor: color ?? .black, .kern: pill ? size * 0.04 : 0])
    let t = str.size()
    let padX = pill ? size * 0.45 : 0, padY = pill ? size * 0.12 : 0
    let rect = NSRect(x: 0, y: 0, width: ceil(t.width + padX * 2), height: ceil(t.height + padY * 2))
    return NSImage(size: rect.size, flipped: false) { r in
        if pill {
            (color ?? .black).setFill()
            NSBezierPath(roundedRect: r, xRadius: r.height * 0.3, yRadius: r.height * 0.3).fill()
            NSGraphicsContext.current?.compositingOperation = .destinationOut // knock the text out of the pill
        }
        str.draw(at: NSPoint(x: padX, y: padY))
        return true
    }
}

func renderLight(_ up: Bool) -> NSImage {
    let d = UserDefaults.standard
    let size = CGFloat(d.double(forKey: K.size))
    let color = NSColor(hex: d.string(forKey: up ? K.onColor : K.offColor) ?? "")
    let label = up ? "Command running" : "Command stopped"
    let image: NSImage
    var template = color == nil
    switch Style(rawValue: d.string(forKey: K.style) ?? "") ?? .symbol {
    case .symbol:
        var config = NSImage.SymbolConfiguration(pointSize: size, weight: .medium)
        if let color { config = config.applying(.init(paletteColors: [color])) }
        if let symbol = NSImage(systemSymbolName: d.string(forKey: up ? K.onSymbol : K.offSymbol) ?? "", accessibilityDescription: label)?
            .withSymbolConfiguration(config) {
            // Symbols carry a non-square alignment rect that makes the menu bar squash them; redraw at true size.
            image = NSImage(size: symbol.size, flipped: false) { r in symbol.draw(in: r); return true }
        } else {
            image = textImage("?", size: size, color: color, pill: false)
        }
    case .text:
        image = textImage(d.string(forKey: up ? K.onText : K.offText) ?? "", size: size, color: color, pill: d.bool(forKey: K.pill))
    case .image:
        template = d.bool(forKey: K.imageTemplate)
        let path = d.string(forKey: up ? K.onImage : K.offImage) ?? ""
        // A bare file name (from a preset) means an image bundled in the app.
        let resolved = FileManager.default.fileExists(atPath: path) ? path : Bundle.main.path(forResource: path, ofType: nil) ?? path
        if let file = NSImage(contentsOfFile: resolved), file.size.height > 0 {
            let h = size * 1.3
            image = file.copy() as! NSImage
            image.size = NSSize(width: file.size.width * h / file.size.height, height: h)
        } else {
            image = textImage("?", size: size, color: color, pill: false)
        }
    }
    let opacity = CGFloat(d.double(forKey: up ? K.onOpacity : K.offOpacity))
    let result = opacity >= 1 ? image : NSImage(size: image.size, flipped: false) { r in
        image.draw(in: r, from: .zero, operation: .sourceOver, fraction: opacity)
        return true
    }
    result.isTemplate = template // template images follow the menu bar: white in dark mode, black in light
    result.accessibilityDescription = label
    return result
}

// MARK: Settings window

struct ColorRow: View {
    let title: String
    @Binding var hex: String
    let fallback: String

    var body: some View {
        LabeledContent(title) {
            HStack {
                Toggle("Match menu bar", isOn: Binding(get: { hex.isEmpty }, set: { hex = $0 ? "" : fallback }))
                    .toggleStyle(.checkbox)
                if !hex.isEmpty {
                    ColorPicker("", selection: Binding(
                        get: { Color(nsColor: NSColor(hex: hex) ?? .systemGreen) },
                        set: { hex = NSColor($0).hex }
                    ), supportsOpacity: false).labelsHidden()
                }
            }
        }
    }
}

struct ImageRow: View {
    let title: String
    @Binding var path: String

    var body: some View {
        LabeledContent(title) {
            HStack {
                Text(path.isEmpty ? "None" : (path as NSString).lastPathComponent)
                    .foregroundStyle(.secondary).lineLimit(1).truncationMode(.middle)
                Button("Choose…") {
                    let panel = NSOpenPanel()
                    panel.allowedContentTypes = [.svg, .png, .pdf, .image]
                    if panel.runModal() == .OK, let url = panel.url { path = url.path }
                }
            }
        }
    }
}

// SwiftUI ignores the template flag on these images, so the preview paints them the way the menu bar would.
func tinted(_ image: NSImage, _ color: NSColor) -> NSImage {
    NSImage(size: image.size, flipped: false) { r in
        image.draw(in: r)
        color.set()
        r.fill(using: .sourceAtop)
        return true
    }
}

struct MenuBarPreview: View {
    let dark: Bool
    let images: [NSImage]

    var body: some View {
        HStack(spacing: 14) {
            ForEach(images.indices, id: \.self) { i in
                Image(nsImage: images[i].isTemplate ? tinted(images[i], dark ? .white : .black) : images[i])
            }
        }
        .frame(maxWidth: .infinity, minHeight: 28)
        .background(dark ? Color(white: 0.16) : Color(white: 0.92), in: RoundedRectangle(cornerRadius: 6))
    }
}

struct LaunchAtLoginToggle: View {
    @State private var status = SMAppService.mainApp.status
    @State private var error: String?

    var body: some View {
        Toggle("Launch at login", isOn: Binding(
            get: { status == .enabled || status == .requiresApproval },
            set: { on in
                do {
                    try on ? SMAppService.mainApp.register() : SMAppService.mainApp.unregister()
                    error = nil
                } catch let e {
                    error = e.localizedDescription
                }
                status = SMAppService.mainApp.status
            }
        ))
        if status == .requiresApproval {
            LabeledContent("Allow PilotLight in Login Items to finish.") {
                Button("Open Login Items…") { SMAppService.openSystemSettingsLoginItems() }
            }.font(.caption)
        }
        if let error {
            Text(error).font(.caption).foregroundStyle(.red)
        }
    }
}

struct SettingsView: View {
    let restart: () -> Void
    @AppStorage(K.command) var command = ""
    @AppStorage(K.style) var style = Style.symbol
    @AppStorage(K.size) var size = 12.0
    @AppStorage(K.onColor) var onColor = ""
    @AppStorage(K.offColor) var offColor = ""
    @AppStorage(K.onSymbol) var onSymbol = ""
    @AppStorage(K.offSymbol) var offSymbol = ""
    @AppStorage(K.onText) var onText = ""
    @AppStorage(K.offText) var offText = ""
    @AppStorage(K.pill) var pill = false
    @AppStorage(K.onImage) var onImage = ""
    @AppStorage(K.offImage) var offImage = ""
    @AppStorage(K.imageTemplate) var imageTemplate = false
    @AppStorage(K.onOpacity) var onOpacity = 1.0
    @AppStorage(K.offOpacity) var offOpacity = 1.0

    var body: some View {
        // Reading every setting above makes the preview redraw on any change.
        let _ = (style, size, onColor, offColor, onSymbol, offSymbol, onText, offText, pill, onImage, offImage, imageTemplate, onOpacity, offOpacity)
        let images = [renderLight(true), renderLight(false)]
        Form {
            Section("General") {
                LaunchAtLoginToggle()
            }
            Section {
                TextField("Command", text: $command, prompt: Text("e.g. ssh -N -L 8080:localhost:80 user@host"), axis: .vertical)
                    .font(.system(size: 11, design: .monospaced))
                    .lineLimit(3...6)
                    .labelsHidden()
                HStack {
                    Spacer()
                    Button("Apply & Restart", action: restart).keyboardShortcut(.defaultAction)
                }
            } header: {
                Text("Command")
            } footer: {
                Text("Runs in a zsh login shell. The light is on while the process runs; for ssh -L forwards, also only once the local port accepts connections.")
                    .font(.caption).foregroundStyle(.secondary)
            }

            Section("Light") {
                VStack(spacing: 6) {
                    MenuBarPreview(dark: false, images: images)
                    MenuBarPreview(dark: true, images: images)
                    Text("Running · Stopped").font(.caption).foregroundStyle(.secondary)
                }
                LabeledContent("Presets") {
                    Menu("Choose a Preset") {
                        ForEach(presets.indices, id: \.self) { g in
                            if g > 0 { Divider() }
                            ForEach(presets[g]) { p in
                                Button(p.name) { p.values.forEach { UserDefaults.standard.set($1, forKey: $0) } }
                            }
                        }
                    }.fixedSize()
                }
                Picker("Style", selection: $style) {
                    ForEach(Style.allCases) { Text($0.label).tag($0) }
                }.pickerStyle(.segmented)

                switch style {
                case .symbol:
                    TextField("Running symbol", text: $onSymbol)
                    TextField("Stopped symbol", text: $offSymbol)
                    Text("Any SF Symbol name, e.g. circle.fill, network.slash, bolt.horizontal.")
                        .font(.caption).foregroundStyle(.secondary)
                case .text:
                    TextField("Running text", text: $onText)
                    TextField("Stopped text", text: $offText)
                    Toggle("Pill background", isOn: $pill)
                case .image:
                    ImageRow(title: "Running image", path: $onImage)
                    ImageRow(title: "Stopped image", path: $offImage)
                    Toggle("Match menu bar (use as template)", isOn: $imageTemplate)
                }

                if style != .image {
                    ColorRow(title: "Running color", hex: $onColor, fallback: "#34C759")
                    ColorRow(title: "Stopped color", hex: $offColor, fallback: "#8E8E93")
                }
                LabeledContent("Running opacity") {
                    Slider(value: $onOpacity, in: 0.1...1, step: 0.05)
                    Text("\(Int((onOpacity * 100).rounded()))%").monospacedDigit().frame(width: 40, alignment: .trailing)
                }
                LabeledContent("Stopped opacity") {
                    Slider(value: $offOpacity, in: 0.1...1, step: 0.05)
                    Text("\(Int((offOpacity * 100).rounded()))%").monospacedDigit().frame(width: 40, alignment: .trailing)
                }
                LabeledContent("Size") {
                    Slider(value: $size, in: 8...18, step: 1)
                }
            }
        }
        .formStyle(.grouped)
        .frame(width: 480, height: 880)
    }
}

// MARK: Process

// The -L local port in the command, used for the health check.
func localPort(_ command: String) -> UInt16? {
    guard let m = command.firstMatch(of: try! Regex(#"-L\s*(?:[^\s:]+:)?(\d+):"#)), let s = m[1].substring else { return nil }
    return UInt16(s)
}

func portOpen(_ port: UInt16) -> Bool {
    let s = socket(AF_INET, SOCK_STREAM, 0)
    defer { close(s) }
    var a = sockaddr_in()
    a.sin_family = sa_family_t(AF_INET)
    a.sin_port = port.bigEndian
    a.sin_addr.s_addr = inet_addr("127.0.0.1")
    return withUnsafePointer(to: &a) {
        $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { connect(s, $0, socklen_t(MemoryLayout<sockaddr_in>.size)) }
    } == 0
}

let logURL = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Logs/PilotLight.log")

// The command's own output from its most recent start.
func lastAttemptLines() -> [String] {
    guard let text = try? String(contentsOf: logURL, encoding: .utf8),
          let start = text.range(of: "starting\n", options: .backwards) else { return [] }
    // Any newline: ssh ends lines with \r\n, which Swift treats as one Character, not "\n".
    return text[start.upperBound...].split(whereSeparator: \.isNewline).map(String.init).filter { !$0.hasPrefix("---") }
}

// MARK: App

final class App: NSObject, NSApplicationDelegate, NSMenuDelegate {
    let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    var proc: Process?
    var up = false
    var settingsWindow: NSWindow?

    func applicationDidFinishLaunching(_ n: Notification) {
        NSApp.mainMenu = editMenu()
        let menu = NSMenu()
        menu.delegate = self
        item.menu = menu
        Timer.scheduledTimer(withTimeInterval: 3, repeats: true) { [weak self] _ in self?.refresh() }
        NotificationCenter.default.addObserver(forName: UserDefaults.didChangeNotification, object: nil, queue: .main) { [weak self] _ in
            self?.refresh()
        }
        restart()
        if command.isEmpty { showSettings() } // first launch: ask for a command
    }

    var command: String { UserDefaults.standard.string(forKey: K.command)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? "" }

    // Opening the app again (Finder, Spotlight) while it runs shows Settings, as menu bar apps do.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        showSettings()
        return false
    }

    // A menu bar app has no visible main menu, but text fields still need it for ⌘C / ⌘V / ⌘Z.
    func editMenu() -> NSMenu {
        let main = NSMenu(), edit = NSMenu(title: "Edit")
        main.addItem(withTitle: "", action: nil, keyEquivalent: "").submenu = NSMenu()
        main.addItem(withTitle: "Edit", action: nil, keyEquivalent: "").submenu = edit
        edit.addItem(withTitle: "Undo", action: Selector(("undo:")), keyEquivalent: "z")
        edit.addItem(withTitle: "Redo", action: Selector(("redo:")), keyEquivalent: "Z")
        edit.addItem(withTitle: "Cut", action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        edit.addItem(withTitle: "Copy", action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        edit.addItem(withTitle: "Paste", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        edit.addItem(withTitle: "Select All", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
        edit.addItem(withTitle: "Close Window", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
        return main
    }

    func refresh() {
        let port = localPort(command)
        up = proc?.isRunning == true && (port.map(portOpen) ?? true)
        item.button?.image = renderLight(up)
    }

    // Rebuilt each time the menu opens, so it always shows the current state.
    func menuNeedsUpdate(_ menu: NSMenu) {
        refresh()
        menu.removeAllItems()
        if command.isEmpty {
            menu.addItem(withTitle: "No Command Set", action: nil, keyEquivalent: "")
            menu.addItem(.separator())
            menu.addItem(withTitle: "Set a Command…", action: #selector(showSettings), keyEquivalent: ",").target = self
            menu.addItem(withTitle: "Quit PilotLight", action: #selector(quit), keyEquivalent: "q").target = self
            return
        }
        menu.addItem(withTitle: up ? "Running" : "Stopped", action: nil, keyEquivalent: "")
        if let port = localPort(command) {
            menu.addItem(withTitle: "Forwarding localhost:\(port)", action: nil, keyEquivalent: "")
        }
        if !up {
            let lines = lastAttemptLines().suffix(6)
            if !lines.isEmpty {
                menu.addItem(.separator())
                for line in lines {
                    let i = NSMenuItem()
                    i.attributedTitle = NSAttributedString(string: line, attributes: [
                        .font: NSFont.monospacedSystemFont(ofSize: 11, weight: .regular),
                        .foregroundColor: NSColor.secondaryLabelColor,
                    ])
                    i.isEnabled = false
                    menu.addItem(i)
                }
            }
        }
        menu.addItem(.separator())
        menu.addItem(withTitle: proc?.isRunning == true ? "Restart" : "Start", action: #selector(restart), keyEquivalent: "r").target = self
        if proc?.isRunning == true {
            menu.addItem(withTitle: "Stop", action: #selector(stop), keyEquivalent: ".").target = self
        }
        menu.addItem(withTitle: "Show Full Log…", action: #selector(showLog), keyEquivalent: "l").target = self
        menu.addItem(.separator())
        menu.addItem(withTitle: "Settings…", action: #selector(showSettings), keyEquivalent: ",").target = self
        menu.addItem(withTitle: "Quit PilotLight", action: #selector(quit), keyEquivalent: "q").target = self
    }

    func log(_ s: String) {
        if let h = try? FileHandle(forWritingTo: logURL) { h.seekToEndOfFile(); h.write(Data(s.utf8)); h.closeFile() }
    }

    @objc func restart() {
        proc?.terminationHandler = nil
        proc?.terminate()
        proc?.waitUntilExit() // free the port before the new process binds it
        proc = nil
        guard !command.isEmpty else { return refresh() }
        if !FileManager.default.fileExists(atPath: logURL.path) { FileManager.default.createFile(atPath: logURL.path, contents: nil) }
        log("\n--- \(Date()) starting\n")
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/bin/zsh")
        // -l: login shell, so PATH includes Homebrew etc. exec: the tracked process is the command itself, so terminate() reaches it.
        p.arguments = ["-l", "-c", "exec " + command]
        let h = try! FileHandle(forWritingTo: logURL)
        h.seekToEndOfFile()
        p.standardOutput = h
        p.standardError = h
        p.terminationHandler = { [weak self] p in
            self?.log("--- \(Date()) exited with status \(p.terminationStatus)\n")
            DispatchQueue.main.async { self?.refresh() }
        }
        do { try p.run(); proc = p } catch { log("failed to start: \(error)\n") }
        refresh()
    }

    @objc func stop() {
        proc?.terminationHandler = nil
        proc?.terminate()
        proc?.waitUntilExit()
        proc = nil
        log("--- \(Date()) stopped\n")
        refresh()
    }

    @objc func showLog() { NSWorkspace.shared.open(logURL) } // .log opens in Console

    @objc func showSettings() {
        if settingsWindow == nil {
            let w = NSWindow(contentViewController: NSHostingController(rootView: SettingsView { [weak self] in self?.restart() }))
            w.title = "PilotLight Settings"
            w.styleMask = [.titled, .closable]
            w.isReleasedWhenClosed = false
            w.center()
            settingsWindow = w
        }
        NSApp.activate()
        settingsWindow?.makeKeyAndOrderFront(nil)
    }

    @objc func quit() { NSApp.terminate(nil) }

    func applicationWillTerminate(_ n: Notification) {
        proc?.terminationHandler = nil
        proc?.terminate() // otherwise the command outlives the app (and keeps any port it holds)
    }
}

UserDefaults.standard.register(defaults: [
    K.command: "", K.style: "symbol", K.size: 12.0,
    K.onColor: "#34C759", K.offColor: "",
    K.onSymbol: "circle.fill", K.offSymbol: "circle",
    K.onText: "ON", K.offText: "OFF", K.pill: true,
    K.onImage: "", K.offImage: "", K.imageTemplate: true,
    K.onOpacity: 1.0, K.offOpacity: 1.0,
])
// kill / pkill sends SIGTERM, which skips applicationWillTerminate; route it through a normal quit.
signal(SIGTERM, SIG_IGN)
let sigterm = DispatchSource.makeSignalSource(signal: SIGTERM, queue: .main)
sigterm.setEventHandler { NSApp.terminate(nil) }
sigterm.resume()

let app = NSApplication.shared
let delegate = App()
app.delegate = delegate
app.setActivationPolicy(.accessory) // menu bar only, no Dock icon
app.run()
