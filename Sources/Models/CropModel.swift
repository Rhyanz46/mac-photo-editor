import SwiftUI
import CoreImage
import CoreImage.CIFilterBuiltins

struct CropSelection: Equatable {
    var rect: CGRect
    var aspectRatio: AspectRatio?
    var rotation: Double = 0

    enum AspectRatio: String, CaseIterable {
        case free = "Free"
        case original = "Original"
        case square = "1:1 Square"
        case landscape4_3 = "4:3 Landscape"
        case portrait4_3 = "4:3 Portrait"
        case landscape16_9 = "16:9 Landscape"
        case portrait16_9 = "16:9 Portrait"

        var ratio: CGFloat? {
            switch self {
            case .free, .original: return nil
            case .square: return 1.0
            case .landscape4_3: return 4.0/3.0
            case .portrait4_3: return 3.0/4.0
            case .landscape16_9: return 16.0/9.0
            case .portrait16_9: return 9.0/16.0
            }
        }

        var name: String {
            switch self {
            case .free: return "Freeform"
            case .original: return "Original"
            case .square: return "Square"
            case .landscape4_3: return "4:3"
            case .portrait4_3: return "4:3"
            case .landscape16_9: return "16:9"
            case .portrait16_9: return "16:9"
            }
        }
    }

    init(rect: CGRect = .zero, aspectRatio: AspectRatio? = nil) {
        self.rect = rect
        self.aspectRatio = aspectRatio
    }

    func constrainTo(bounds: CGRect) -> CGRect {
        var constrainedRect = rect

        // Ensure within bounds
        constrainedRect.origin.x = max(0, min(constrainedRect.origin.x, bounds.maxX - constrainedRect.width))
        constrainedRect.origin.y = max(0, min(constrainedRect.origin.y, bounds.maxY - constrainedRect.height))

        // Ensure size is within bounds
        if constrainedRect.maxX > bounds.maxX {
            constrainedRect.size.width = bounds.maxX - constrainedRect.origin.x
        }
        if constrainedRect.maxY > bounds.maxY {
            constrainedRect.size.height = bounds.maxY - constrainedRect.origin.y
        }

        return constrainedRect
    }

    mutating func applyAspectRatio(_ ratio: AspectRatio?, imageSize: CGSize) {
        guard let ratio = ratio?.ratio else { return }

        let currentRatio = rect.width / rect.height

        if currentRatio > ratio {
            // Width is too large, reduce it
            let newWidth = rect.height * ratio
            let deltaX = (rect.width - newWidth) / 2
            rect = CGRect(
                x: rect.origin.x + deltaX,
                y: rect.origin.y,
                width: newWidth,
                height: rect.height
            )
        } else {
            // Height is too large, reduce it
            let newHeight = rect.width / ratio
            let deltaY = (rect.height - newHeight) / 2
            rect = CGRect(
                x: rect.origin.x,
                y: rect.origin.y + deltaY,
                width: rect.width,
                height: newHeight
            )
        }
    }
}

enum CropHandle: String, CaseIterable {
    case topLeft
    case top
    case topRight
    case right
    case bottomRight
    case bottom
    case bottomLeft
    case left

    var cursor: String {
        switch self {
        case .topLeft, .bottomRight: return "nwse-resize"
        case .topRight, .bottomLeft: return "nesw-resize"
        case .top, .bottom: return "ns-resize"
        case .left, .right: return "ew-resize"
        }
    }
}

struct CropResult {
    let croppedImage: NSImage
    let cropRect: CGRect
}