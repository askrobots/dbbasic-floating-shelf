import SwiftUI
import AppKit
import UniformTypeIdentifiers

class ShelfViewController: ObservableObject {
    @Published var items: [ShelfItem] = []
    private var isDraggingInternal = false

    func addItem(_ item: ShelfItem) {
        items.append(item)
    }

    func setInternalDrag(_ dragging: Bool) {
        isDraggingInternal = dragging
    }

    func removeItem(_ item: ShelfItem) {
        items.removeAll { $0.id == item.id }
    }

    func clearAll() {
        items.removeAll()
    }

    func handleDrop(providers: [NSItemProvider]) -> Bool {
        // Don't accept drops from internal drags
        guard !isDraggingInternal, !providers.isEmpty else {
            isDraggingInternal = false
            return false
        }

        // First, check for file promises (Safari, Photos, Mail)
        let pasteboard = NSPasteboard(name: .drag)
        if let filePromises = pasteboard.readObjects(forClasses: [NSFilePromiseReceiver.self], options: nil) as? [NSFilePromiseReceiver], !filePromises.isEmpty {
            print("Found \(filePromises.count) file promise(s) - Safari/Photos/Mail")

            let tempDirectory = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent(UUID().uuidString, isDirectory: true)

            do {
                try FileManager.default.createDirectory(at: tempDirectory, withIntermediateDirectories: true, attributes: nil)
            } catch {
                print("Failed to create temp directory: \(error)")
                return false
            }

            let operationQueue = OperationQueue()
            let group = DispatchGroup()

            for receiver in filePromises {
                group.enter()
                receiver.receivePromisedFiles(atDestination: tempDirectory, options: [:], operationQueue: operationQueue) { [weak self] (url, error) in
                    defer { group.leave() }

                    if let error = error {
                        print("Error receiving promised file: \(error)")
                        return
                    }

                    print("Received promised file: \(url)")

                    // Check if it's an image
                    if let imageData = try? Data(contentsOf: url),
                       let image = NSImage(data: imageData) {
                        DispatchQueue.main.async {
                            let item = ShelfItem(image: image)
                            self?.addItem(item)
                        }
                    } else {
                        // Add as file if not an image
                        DispatchQueue.main.async {
                            let item = ShelfItem(url: url)
                            self?.addItem(item)
                        }
                    }
                }
            }

            return true
        }

        for provider in providers {
            print("Provider registered types: \(provider.registeredTypeIdentifiers)")

            // Try file URL (for local files)
            if provider.hasItemConformingToTypeIdentifier(UTType.fileURL.identifier) {
                provider.loadItem(forTypeIdentifier: UTType.fileURL.identifier, options: nil) { [weak self] (urlData, error) in
                    DispatchQueue.main.async {
                        if let data = urlData as? Data,
                           let url = URL(dataRepresentation: data, relativeTo: nil) {

                            // Check if it's a local image file
                            let imageExtensions = ["jpg", "jpeg", "png", "gif", "tiff", "bmp", "heic"]
                            if url.isFileURL && imageExtensions.contains(url.pathExtension.lowercased()) {
                                if let imageData = try? Data(contentsOf: url),
                                   let image = NSImage(data: imageData) {
                                    let item = ShelfItem(image: image)
                                    self?.addItem(item)
                                    return
                                }
                            }

                            // Add as file (local files only, not web URLs)
                            if url.isFileURL {
                                let item = ShelfItem(url: url)
                                self?.addItem(item)
                            }
                        }
                    }
                }
                continue
            }

            // Try loading image data directly (works for Chrome, Firefox)
            let imageTypes: [UTType] = [.png, .jpeg, .tiff, .gif, .bmp, .ico, .icns, .svg, .rawImage, .image]
            var imageHandled = false
            for imageType in imageTypes {
                if provider.registeredTypeIdentifiers.contains(imageType.identifier) {
                    print("Found image type: \(imageType.identifier)")
                    provider.loadDataRepresentation(forTypeIdentifier: imageType.identifier) { [weak self] data, error in
                        if let error = error {
                            print("Error loading image data for \(imageType.identifier): \(error)")
                            return
                        }
                        if let data = data, let image = NSImage(data: data) {
                            print("Successfully loaded image from \(imageType.identifier): \(data.count) bytes")
                            DispatchQueue.main.async {
                                let item = ShelfItem(image: image)
                                self?.addItem(item)
                            }
                        } else {
                            print("Failed to create NSImage from data for \(imageType.identifier)")
                        }
                    }
                    imageHandled = true
                    break
                }
            }

            if imageHandled {
                continue
            }
            // Try URL (for web links)
            if provider.hasItemConformingToTypeIdentifier(UTType.url.identifier) {
                provider.loadItem(forTypeIdentifier: UTType.url.identifier, options: nil) { [weak self] (urlData, error) in
                    DispatchQueue.main.async {
                        if let url = urlData as? URL {
                            let item = ShelfItem(text: url.absoluteString)
                            self?.addItem(item)
                        }
                    }
                }
                continue
            }
            // Try HTML
            if provider.hasItemConformingToTypeIdentifier(UTType.html.identifier) {
                provider.loadDataRepresentation(forTypeIdentifier: UTType.html.identifier) { [weak self] data, error in
                    DispatchQueue.main.async {
                        if let data = data, let htmlString = String(data: data, encoding: .utf8) {
                            // Try to extract plain text from HTML for display
                            let displayText = htmlString.replacingOccurrences(of: "<[^>]+>", with: "", options: .regularExpression)
                                .trimmingCharacters(in: .whitespacesAndNewlines)
                            let item = ShelfItem(text: displayText.isEmpty ? "HTML Content" : displayText, isHTML: false)
                            self?.addItem(item)
                        }
                    }
                }
                continue
            }
            // Try plain text
            if provider.hasItemConformingToTypeIdentifier(UTType.plainText.identifier) {
                provider.loadItem(forTypeIdentifier: UTType.plainText.identifier, options: nil) { [weak self] (textData, error) in
                    DispatchQueue.main.async {
                        if let text = textData as? String {
                            let item = ShelfItem(text: text)
                            self?.addItem(item)
                        }
                    }
                }
                continue
            }
        }

        return true
    }
}
