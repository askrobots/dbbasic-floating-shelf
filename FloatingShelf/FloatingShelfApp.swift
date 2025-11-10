import SwiftUI

@main
struct FloatingShelfApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    var body: some Scene {
        Settings {
            EmptyView()
        }
    }
}

class AppDelegate: NSObject, NSApplicationDelegate {
    var statusItem: NSStatusItem?
    var shelfWindow: FloatingShelfWindow?
    var edgeWindows: [EdgeDetectorWindow] = []

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Hide dock icon
        NSApp.setActivationPolicy(.accessory)

        // Create status bar item
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = statusItem?.button {
            button.image = NSImage(systemSymbolName: "tray.2", accessibilityDescription: "Floating Shelf")
        }

        // Create menu for status bar item
        let menu = NSMenu()

        menu.addItem(NSMenuItem(title: "Show Shelf", action: #selector(showShelf), keyEquivalent: "s"))
        menu.addItem(NSMenuItem(title: "Hide Shelf", action: #selector(hideShelf), keyEquivalent: "h"))
        menu.addItem(NSMenuItem.separator())
        menu.addItem(NSMenuItem(title: "Quit Floating Shelf", action: #selector(quitApp), keyEquivalent: "q"))

        statusItem?.menu = menu

        // Initialize shelf window
        shelfWindow = FloatingShelfWindow()

        // Create edge detector windows
        createEdgeWindows()
    }

    @objc func showShelf() {
        if let screen = NSScreen.main {
            let center = CGPoint(
                x: screen.frame.midX,
                y: screen.frame.midY
            )
            shelfWindow?.show(at: center)
        }
    }

    @objc func hideShelf() {
        shelfWindow?.hide()
    }

    @objc func quitApp() {
        NSApplication.shared.terminate(nil)
    }

    func createEdgeWindows() {
        guard let screen = NSScreen.main else { return }
        let screenFrame = screen.frame
        let edgeWidth: CGFloat = 30

        // Left edge
        let leftWindow = EdgeDetectorWindow(
            frame: NSRect(x: screenFrame.minX, y: screenFrame.minY,
                         width: edgeWidth, height: screenFrame.height)
        )
        leftWindow.onDragDetected = { [weak self] location in
            self?.shelfWindow?.show(at: location)
        }

        // Right edge
        let rightWindow = EdgeDetectorWindow(
            frame: NSRect(x: screenFrame.maxX - edgeWidth, y: screenFrame.minY,
                         width: edgeWidth, height: screenFrame.height)
        )
        rightWindow.onDragDetected = { [weak self] location in
            self?.shelfWindow?.show(at: location)
        }

        // Top edge
        let topWindow = EdgeDetectorWindow(
            frame: NSRect(x: screenFrame.minX, y: screenFrame.maxY - edgeWidth,
                         width: screenFrame.width, height: edgeWidth)
        )
        topWindow.onDragDetected = { [weak self] location in
            self?.shelfWindow?.show(at: location)
        }

        edgeWindows = [leftWindow, rightWindow, topWindow]
    }

    func applicationWillTerminate(_ notification: Notification) {
        edgeWindows.removeAll()
    }
}
