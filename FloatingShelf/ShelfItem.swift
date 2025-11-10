import SwiftUI
import AppKit

struct ShelfItem: Identifiable, Equatable {
    let id = UUID()
    let type: ItemType
    let url: URL?
    let image: NSImage?
    let text: String?
    let timestamp: Date
    let isHTML: Bool

    enum ItemType {
        case file
        case image
        case text
    }

    init(url: URL) {
        self.type = .file
        self.url = url
        self.image = Self.getThumbnail(for: url)
        self.text = url.lastPathComponent
        self.timestamp = Date()
        self.isHTML = false
    }

    init(image: NSImage) {
        self.type = .image
        self.url = nil
        self.image = image
        self.text = nil
        self.timestamp = Date()
        self.isHTML = false
    }

    init(text: String, isHTML: Bool = false) {
        self.type = .text
        self.url = nil
        self.image = nil
        self.text = text
        self.timestamp = Date()
        self.isHTML = isHTML
    }

    static func == (lhs: ShelfItem, rhs: ShelfItem) -> Bool {
        lhs.id == rhs.id
    }

    private static func getThumbnail(for url: URL) -> NSImage? {
        if url.hasDirectoryPath {
            return NSWorkspace.shared.icon(forFile: url.path)
        } else {
            return NSWorkspace.shared.icon(forFile: url.path)
        }
    }

    var displayName: String {
        if let text = text {
            return text
        }
        return "Item"
    }

    func copyToClipboard() {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()

        switch type {
        case .file:
            if let url = url {
                pasteboard.writeObjects([url as NSPasteboardWriting])
            }
        case .image:
            if let image = image {
                pasteboard.writeObjects([image])
            }
        case .text:
            if let text = text {
                pasteboard.setString(text, forType: .string)
            }
        }
    }

    func itemProvider() -> NSItemProvider {
        switch type {
        case .file:
            if let url = url {
                return NSItemProvider(contentsOf: url) ?? NSItemProvider()
            }
        case .image:
            if let image = image,
               let tiffData = image.tiffRepresentation,
               let bitmapImage = NSBitmapImageRep(data: tiffData),
               let pngData = bitmapImage.representation(using: .png, properties: [:]) {

                // Create a temporary file that persists during the drag
                let fileName = "FloatingShelf-\(UUID().uuidString).png"
                let tempURL = FileManager.default.temporaryDirectory.appendingPathComponent(fileName)

                do {
                    try pngData.write(to: tempURL)
                    // Return provider pointing to the actual file
                    return NSItemProvider(contentsOf: tempURL) ?? NSItemProvider()
                } catch {
                    print("Error writing temp file: \(error)")
                }
            }
        case .text:
            if let text = text {
                let provider = NSItemProvider()

                // Register as string for direct paste support
                provider.registerObject(NSString(string: text), visibility: .all)

                // Also register as plain text data
                provider.registerDataRepresentation(forTypeIdentifier: "public.plain-text", visibility: .all) { completion in
                    if let data = text.data(using: .utf8) {
                        completion(data, nil)
                    } else {
                        completion(nil, NSError(domain: "FloatingShelf", code: -1))
                    }
                    return nil
                }

                return provider
            }
        }

        return NSItemProvider()
    }
}
