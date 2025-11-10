import AppKit
import SwiftUI
import UniformTypeIdentifiers

class EdgeDetectorWindow: NSWindow {
    var onDragDetected: ((CGPoint) -> Void)?
    private var dragView: DragDetectorView?

    init(frame: NSRect) {
        super.init(
            contentRect: frame,
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )

        self.isOpaque = false
        self.backgroundColor = .clear
        self.level = .floating
        self.ignoresMouseEvents = false
        self.collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary]

        // Create the drag detector view
        dragView = DragDetectorView(frame: frame.size)
        dragView?.onDragEntered = { [weak self] location in
            self?.onDragDetected?(location)
        }

        self.contentView = dragView
        self.orderFrontRegardless()
    }

    override var canBecomeKey: Bool {
        return false
    }

    override var canBecomeMain: Bool {
        return false
    }
}

class DragDetectorView: NSView {
    var onDragEntered: ((CGPoint) -> Void)?
    private var hasTriggered = false

    init(frame: CGSize) {
        super.init(frame: NSRect(origin: .zero, size: frame))
        registerForDraggedTypes([
            NSPasteboard.PasteboardType.fileURL,
            NSPasteboard.PasteboardType(rawValue: "public.png"),
            NSPasteboard.PasteboardType(rawValue: "public.jpeg"),
            NSPasteboard.PasteboardType(rawValue: "public.tiff"),
            NSPasteboard.PasteboardType(rawValue: "public.image"),
            NSPasteboard.PasteboardType(rawValue: "public.gif"),
            NSPasteboard.PasteboardType(rawValue: "public.bmp"),
            NSPasteboard.PasteboardType(rawValue: "com.microsoft.ico"),
            NSPasteboard.PasteboardType(rawValue: "com.apple.icns"),
            NSPasteboard.PasteboardType(rawValue: "public.svg-image"),
            NSPasteboard.PasteboardType(rawValue: "public.camera-raw-image"),
            NSPasteboard.PasteboardType.string,
            NSPasteboard.PasteboardType(rawValue: "public.url"),
            NSPasteboard.PasteboardType.html
        ])
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func draggingEntered(_ sender: NSDraggingInfo) -> NSDragOperation {
        // Check if the pasteboard has actual droppable content
        let pasteboard = sender.draggingPasteboard

        // Accept file URLs, images, or text
        if pasteboard.canReadObject(forClasses: [NSURL.self], options: nil) ||
           pasteboard.canReadObject(forClasses: [NSImage.self], options: nil) ||
           pasteboard.canReadObject(forClasses: [NSString.self], options: nil) {

            if !hasTriggered {
                hasTriggered = true
                let location = NSEvent.mouseLocation
                onDragEntered?(location)

                // Reset after a short delay
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { [weak self] in
                    self?.hasTriggered = false
                }
            }

            return .copy
        }

        return []
    }

    override func draggingExited(_ sender: NSDraggingInfo?) {
        // Optional: handle drag exit
    }
}
