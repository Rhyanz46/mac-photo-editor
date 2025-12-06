import SwiftUI
import UniformTypeIdentifiers

struct ImageModel: Identifiable {
    let id = UUID()
    let url: URL
    let image: NSImage
    let name: String

    init?(url: URL) {
        self.url = url
        self.name = url.lastPathComponent

        guard let image = NSImage(contentsOf: url) else {
            return nil
        }

        self.image = image
    }

    static let readableContentTypes: [UTType] = [
        .image,
        .jpeg,
        .png,
        .tiff,
        .heic,
        .heif,
        .webP
    ]
}