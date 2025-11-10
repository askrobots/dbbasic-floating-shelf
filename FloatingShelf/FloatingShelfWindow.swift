import SwiftUI
import AppKit

class FloatingShelfWindow: NSObject {
    private var window: NSWindow?
    private var shelfController: ShelfViewController?

    override init() {
        super.init()
        setupWindow()
    }

    private func setupWindow() {
        // Create a borderless, floating window
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 400, height: 500),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )

        window.isOpaque = false
        window.backgroundColor = .clear
        window.level = .floating
        window.collectionBehavior = [.canJoinAllSpaces, .stationary]
        window.isMovableByWindowBackground = false
        window.hasShadow = true

        // Create and set the content view
        shelfController = ShelfViewController()
        window.contentView = NSHostingView(rootView: ShelfView(controller: shelfController!))

        self.window = window
    }

    func show(at location: CGPoint) {
        guard let window = window else { return }

        // Position window near the mouse
        let windowFrame = window.frame
        var origin = location
        origin.x -= windowFrame.width / 2
        origin.y -= windowFrame.height / 2

        // Ensure window stays on screen
        if let screen = NSScreen.main {
            let screenFrame = screen.visibleFrame
            origin.x = max(screenFrame.minX, min(origin.x, screenFrame.maxX - windowFrame.width))
            origin.y = max(screenFrame.minY, min(origin.y, screenFrame.maxY - windowFrame.height))
        }

        window.setFrameOrigin(origin)
        window.orderFrontRegardless()
    }

    func hide() {
        window?.orderOut(nil)
    }

    func toggle() {
        if window?.isVisible == true {
            hide()
        } else {
            if let screen = NSScreen.main {
                let center = CGPoint(
                    x: screen.frame.midX,
                    y: screen.frame.midY
                )
                show(at: center)
            }
        }
    }
}
