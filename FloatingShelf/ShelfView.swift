import SwiftUI

struct ShelfView: View {
    @ObservedObject var controller: ShelfViewController
    @State private var isDragging = false

    var body: some View {
        ZStack {
            // Background with blur effect
            VisualEffectView(material: .hudWindow, blendingMode: .behindWindow)
                .cornerRadius(16)
                .shadow(radius: 20)

            VStack(spacing: 0) {
                // Header with drag handle
                WindowDragView {
                    HStack {
                        Image(systemName: "tray.2.fill")
                            .foregroundColor(.accentColor)
                        Text("Floating Shelf")
                            .font(.headline)
                        Spacer()

                        if !controller.items.isEmpty {
                            Button(action: {
                                controller.clearAll()
                            }) {
                                Image(systemName: "trash")
                                    .foregroundColor(.secondary)
                            }
                            .buttonStyle(.plain)
                            .help("Clear all items")
                        }

                        // Minimize button (yellow)
                        Button(action: {
                            if let window = NSApplication.shared.windows.first(where: { $0.contentView is NSHostingView<ShelfView> }) {
                                window.orderOut(nil)
                            }
                        }) {
                            Image(systemName: "minus.circle.fill")
                                .foregroundColor(.yellow)
                        }
                        .buttonStyle(.plain)
                        .help("Hide Shelf")

                        // Close/Quit button (red)
                        Button(action: {
                            NSApplication.shared.terminate(nil)
                        }) {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundColor(.red)
                        }
                        .buttonStyle(.plain)
                        .help("Quit App")
                    }
                    .padding()
                }

                Divider()

                // Drop zone and items
                if controller.items.isEmpty {
                    VStack(spacing: 16) {
                        Image(systemName: "arrow.down.doc.fill")
                            .font(.system(size: 48))
                            .foregroundColor(isDragging ? .accentColor : .secondary)
                        Text("Drop files, images, or text here")
                            .font(.title3)
                            .foregroundColor(.secondary)
                        Text("Drag to screen edge and shake to show")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .padding()
                } else {
                    ScrollView {
                        LazyVGrid(columns: [
                            GridItem(.adaptive(minimum: 100), spacing: 12)
                        ], spacing: 12) {
                            ForEach(controller.items) { item in
                                ShelfItemView(item: item, controller: controller)
                            }
                        }
                        .padding()
                    }
                }
            }
        }
        .frame(width: 400, height: 500)
        .onDrop(of: [.fileURL, .png, .jpeg, .tiff, .gif, .bmp, .ico, .icns, .svg, .rawImage, .image, .text, .url, .html], isTargeted: $isDragging) { providers in
            // Only handle drops from external sources
            return controller.handleDrop(providers: providers)
        }
    }
}

struct ShelfItemView: View {
    let item: ShelfItem
    let controller: ShelfViewController
    @State private var isHovering = false

    var body: some View {
        VStack(spacing: 4) {
            // Thumbnail
            Group {
                if let image = item.image {
                    Image(nsImage: image)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                } else {
                    Image(systemName: "doc.fill")
                        .font(.system(size: 40))
                        .foregroundColor(.accentColor)
                }
            }
            .frame(width: 80, height: 80)
            .background(Color.secondary.opacity(0.1))
            .cornerRadius(8)

            // Label
            Text(item.displayName)
                .font(.caption)
                .lineLimit(2)
                .multilineTextAlignment(.center)
                .frame(width: 100)
        }
        .padding(8)
        .background(isHovering ? Color.accentColor.opacity(0.1) : Color.clear)
        .cornerRadius(8)
        .onHover { hovering in
            isHovering = hovering
        }
        .onDrag {
            controller.setInternalDrag(true)
            return item.itemProvider()
        }
        .contextMenu {
            Button("Copy") {
                item.copyToClipboard()
            }

            if item.type == .file, let url = item.url {
                Button("Open") {
                    NSWorkspace.shared.open(url)
                }

                Button("Show in Finder") {
                    NSWorkspace.shared.activateFileViewerSelecting([url])
                }
            }

            Divider()

            Button("Remove") {
                controller.removeItem(item)
            }
        }
        .onTapGesture(count: 2) {
            // Double-click to copy
            item.copyToClipboard()

            // Visual feedback
            NSSound.beep()
        }
        .help("Drag to other apps, double-click to copy, right-click for options")
    }
}

// Window drag view - allows dragging the window by this area
struct WindowDragView<Content: View>: View {
    let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        WindowDragViewRepresentable(content: content)
    }
}

struct WindowDragViewRepresentable<Content: View>: NSViewRepresentable {
    let content: Content

    func makeNSView(context: Context) -> NSHostingView<Content> {
        let view = NSHostingView(rootView: content)

        // Add mouse tracking for window dragging
        let mouseDownHandler = NSEvent.addLocalMonitorForEvents(matching: .leftMouseDown) { event in
            if let window = view.window, view.hitTest(view.convert(event.locationInWindow, from: nil)) != nil {
                window.performDrag(with: event)
            }
            return event
        }

        context.coordinator.mouseDownHandler = mouseDownHandler
        return view
    }

    func updateNSView(_ nsView: NSHostingView<Content>, context: Context) {
        nsView.rootView = content
    }

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    class Coordinator {
        var mouseDownHandler: Any?

        deinit {
            if let handler = mouseDownHandler {
                NSEvent.removeMonitor(handler)
            }
        }
    }
}

// Visual effect view for background blur
struct VisualEffectView: NSViewRepresentable {
    let material: NSVisualEffectView.Material
    let blendingMode: NSVisualEffectView.BlendingMode

    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = material
        view.blendingMode = blendingMode
        view.state = .active
        return view
    }

    func updateNSView(_ nsView: NSVisualEffectView, context: Context) {
        nsView.material = material
        nsView.blendingMode = blendingMode
    }
}
