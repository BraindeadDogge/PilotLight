// Docs-only startup, appended to PilotLight.swift by docs/make_images.sh: opens the menu or Settings so they can be screenshotted.
let app = NSApplication.shared
let delegate = App()
app.delegate = delegate
app.setActivationPolicy(.accessory)
DispatchQueue.main.asyncAfter(deadline: .now() + (Double(ProcessInfo.processInfo.environment["DEMO_DELAY"] ?? "") ?? 2)) {
    if ProcessInfo.processInfo.environment["DEMO"] == "settings" { return delegate.showSettings() }
    if let f = delegate.item.button?.window?.frame {
        print("ITEM \(Int(f.minX)) \(Int(NSScreen.screens[0].frame.height - f.maxY)) \(Int(f.width)) \(Int(f.height))") // top-left origin, for screencapture -R
        fflush(stdout)
    }
    DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { delegate.item.button?.performClick(nil) } // after the item is captured unhighlighted
}
app.run()
