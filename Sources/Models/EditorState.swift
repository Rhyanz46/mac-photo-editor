import Foundation
import SwiftUI

// Editor state management
class EditorState: ObservableObject {
    @Published var selectedTool: EditingTool?
    @Published var imageZoom: Double = 1.0
    @Published var imagePan: CGSize = .zero
    @Published var isAdjustmentPanelOpen = false
    @Published var brightness: Double = 0
    @Published var contrast: Double = 0
    @Published var saturation: Double = 0
    @Published var exposure: Double = 0
    @Published var currentImage: ImageModel?
    @Published var isDragging: Bool = false
    @Published var cropSelection: CropSelection?
    @Published var isCropping: Bool = false

    // History for undo/redo
    private var history: [EditorSnapshot] = []
    private var historyIndex: Int = -1

    // Reference to AppState for project access
    weak var appState: AppState?

    // Computed properties for image display
    var displayedImageRect: CGRect {
        guard let image = currentImage else { return .zero }

        let imageSize = image.image.size
        let canvasSize = CGSize(width: 800, height: 600)

        // Calculate scale to fit image in canvas
        let scale = min(canvasSize.width / imageSize.width,
                      canvasSize.height / imageSize.height)

        let scaledSize = CGSize(width: imageSize.width * scale,
                              height: imageSize.height * scale)

        // Calculate position to center the image
        let imageOffset = CGPoint(
            x: (canvasSize.width - scaledSize.width) / 2,
            y: (canvasSize.height - scaledSize.height) / 2
        )

        return CGRect(
            x: imageOffset.x + imagePan.width,
            y: imageOffset.y + imagePan.height,
            width: scaledSize.width * imageZoom,
            height: scaledSize.height * imageZoom
        )
    }

    var imageScale: CGFloat {
        guard let image = currentImage else { return 1.0 }
        let canvasSize = CGSize(width: 800, height: 600)
        return min(canvasSize.width / image.image.size.width,
                   canvasSize.height / image.image.size.height)
    }

    enum EditingTool: String, CaseIterable, Identifiable {
        case select = "Select"
        case crop = "Crop"
        case rotate = "Rotate"
        case adjust = "Adjust"
        case filter = "Filter"
        case retouch = "Retouch"
        case text = "Text"
        case draw = "Draw"

        var id: String { rawValue }

        var iconName: String {
            switch self {
            case .select: return "cursorarrow"
            case .crop: return "crop"
            case .rotate: return "rotate.right"
            case .adjust: return "slider.horizontal.3"
            case .filter: return "camera.filters"
            case .retouch: return "paintbrush"
            case .text: return "textformat"
            case .draw: return "scribble"
            }
        }
    }

    func selectTool(_ tool: EditingTool?) {
        // If switching away from crop, clear crop selection
        if selectedTool == .crop && tool != .crop {
            cropSelection = nil
            isCropping = false
        }

        selectedTool = tool
        isAdjustmentPanelOpen = (tool == .adjust)

        // If selecting crop tool, initialize crop selection
        if tool == .crop && cropSelection == nil {
            initializeCropSelection()
        }
    }

    private func initializeCropSelection() {
        guard currentImage != nil else { return }

        // Use the displayed image rect for accurate positioning
        let imageRect = displayedImageRect

        // Initialize crop selection to 80% of displayed image size
        let cropWidth = imageRect.width * 0.8
        let cropHeight = imageRect.height * 0.8
        let cropRect = CGRect(
            x: imageRect.minX + (imageRect.width - cropWidth) / 2,
            y: imageRect.minY + (imageRect.height - cropHeight) / 2,
            width: cropWidth,
            height: cropHeight
        )

        cropSelection = CropSelection(rect: cropRect, aspectRatio: .free)
        isCropping = true
    }

    func updateCropSelection(_ rect: CGRect) {
        cropSelection?.rect = rect
    }

    func setCropAspectRatio(_ ratio: CropSelection.AspectRatio?) {
        guard var selection = cropSelection,
              let image = currentImage else { return }

        selection.aspectRatio = ratio
        selection.applyAspectRatio(ratio, imageSize: image.image.size)
        cropSelection = selection
    }

    func applyCrop() -> NSImage? {
        guard let currentImage = currentImage,
              let cropSelection = cropSelection else { return nil }

        let originalImage = currentImage.image
        let imageSize = originalImage.size

        // Get the current display image rect and calculate the base scale without zoom
        let baseImageScale = imageScale
        let imageOffset = CGPoint(
            x: (800 - imageSize.width * baseImageScale) / 2,
            y: (600 - imageSize.height * baseImageScale) / 2
        )

        // Convert crop rect from canvas coordinates to image coordinates
        // Account for both pan and zoom transformations
        let cropRectInCanvas = cropSelection.rect
        let cropRectInImagePixels = CGRect(
            x: (cropRectInCanvas.origin.x - imageOffset.x - imagePan.width) / (baseImageScale * imageZoom),
            y: (cropRectInCanvas.origin.y - imageOffset.y - imagePan.height) / (baseImageScale * imageZoom),
            width: cropRectInCanvas.width / (baseImageScale * imageZoom),
            height: cropRectInCanvas.height / (baseImageScale * imageZoom)
        )

        // Ensure crop rect is within image bounds
        let validCropRect = cropRectInImagePixels.intersection(CGRect(origin: .zero, size: imageSize))
        guard validCropRect.width > 0 && validCropRect.height > 0 else { return nil }

        // Create NSImage from the cropped portion
        let croppedImage = NSImage(size: validCropRect.size)
        croppedImage.lockFocus()

        // Draw the cropped portion
        let sourceRect = CGRect(
            x: validCropRect.origin.x,
            y: imageSize.height - validCropRect.origin.y - validCropRect.height,
            width: validCropRect.width,
            height: validCropRect.height
        )

        let destinationRect = CGRect(origin: .zero, size: validCropRect.size)
        originalImage.draw(in: destinationRect,
                         from: sourceRect,
                         operation: .copy,
                         fraction: 1.0)

        croppedImage.unlockFocus()

        // Save to history
        saveToHistory()

        // Save cropped image to project
        if let project = appState?.currentProject {
            let tempURL = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("cropped_\(UUID().uuidString).png")

            if let tiffData = croppedImage.tiffRepresentation,
               let bitmapImage = NSBitmapImageRep(data: tiffData),
               let pngData = bitmapImage.representation(using: .png, properties: [:]) {
                do {
                    try pngData.write(to: tempURL)

                    // Copy to project folder
                    let projectManager = ProjectManager.shared
                    let result = projectManager.copyImageToProject(tempURL, project: project)
                    if result.success, let newPath = result.newPath {
                        self.currentImage = ImageModel(url: URL(fileURLWithPath: newPath))

                        // Clean up temp file
                        try? FileManager.default.removeItem(at: tempURL)
                    }
                } catch {
                    print("Failed to save cropped image: \(error)")
                }
            }
        }

        // Clear crop selection
        self.cropSelection = nil
        self.isCropping = false

        return croppedImage
    }

    func cancelCrop() {
        cropSelection = nil
        isCropping = false
    }

    func setZoom(_ zoom: Double) {
        imageZoom = max(0.1, min(zoom, 5.0))
    }

    func resetAdjustments() {
        brightness = 0
        contrast = 0
        saturation = 0
        exposure = 0
        saveToHistory()
    }

    func loadImage(_ url: URL, to project: PhotoProject?) -> Bool {
        guard let imageModel = ImageModel(url: url) else {
            return false
        }

        var finalImageModel = imageModel

        // If project is provided, copy image to project folder
        if let project = project {
            let projectManager = ProjectManager.shared
            let result = projectManager.copyImageToProject(url, project: project)

            if result.success, let newPath = result.newPath {
                // Update image model with new path
                if let updatedModel = ImageModel(url: URL(fileURLWithPath: newPath)) {
                    finalImageModel = updatedModel
                }

                // Create thumbnail
                _ = projectManager.createThumbnail(for: finalImageModel.image, in: project)
            }
        }

        currentImage = finalImageModel
        resetAdjustments()
        setZoom(1.0)
        imagePan = .zero
        return true
    }

    func saveToHistory() {
        let snapshot = EditorSnapshot(
            brightness: brightness,
            contrast: contrast,
            saturation: saturation,
            exposure: exposure
        )

        // Remove any states after current index
        if historyIndex < history.count - 1 {
            history = Array(history.prefix(historyIndex + 1))
        }

        history.append(snapshot)
        historyIndex = history.count - 1

        // Limit history size
        if history.count > 50 {
            history.removeFirst()
            historyIndex -= 1
        }
    }

    func undo() {
        guard historyIndex > 0 else { return }
        historyIndex -= 1
        let snapshot = history[historyIndex]
        applySnapshot(snapshot)
    }

    func redo() {
        guard historyIndex < history.count - 1 else { return }
        historyIndex += 1
        let snapshot = history[historyIndex]
        applySnapshot(snapshot)
    }

    private func applySnapshot(_ snapshot: EditorSnapshot) {
        brightness = snapshot.brightness
        contrast = snapshot.contrast
        saturation = snapshot.saturation
        exposure = snapshot.exposure
    }
}

struct EditorSnapshot {
    let brightness: Double
    let contrast: Double
    let saturation: Double
    let exposure: Double
}