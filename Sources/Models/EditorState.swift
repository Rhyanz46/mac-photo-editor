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

    // History for undo/redo
    private var history: [EditorSnapshot] = []
    private var historyIndex: Int = -1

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
        selectedTool = tool
        isAdjustmentPanelOpen = (tool == .adjust)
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
                if let thumbnailPath = projectManager.createThumbnail(for: finalImageModel.image, in: project) {
                    // Store thumbnail path for later use
                    // You might want to add this to project metadata
                }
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