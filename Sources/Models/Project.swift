import Foundation

struct PhotoProject: Identifiable, Equatable, Codable {
    var id: UUID
    var name: String
    var folderPath: String
    var originalImagePath: String?
    var thumbnailPath: String?
    var modifiedAt: Date
    var createdAt: Date
    var edits: [PhotoEdit]

    init(
        id: UUID = UUID(),
        name: String,
        folderPath: String,
        originalImagePath: String? = nil,
        thumbnailPath: String? = nil,
        modifiedAt: Date = Date(),
        createdAt: Date = Date(),
        edits: [PhotoEdit] = []
    ) {
        self.id = id
        self.name = name
        self.folderPath = folderPath
        self.originalImagePath = originalImagePath
        self.thumbnailPath = thumbnailPath
        self.modifiedAt = modifiedAt
        self.createdAt = createdAt
        self.edits = edits
    }

    // Project metadata file path
    var projectFilePath: String {
        return (folderPath as NSString).appendingPathComponent("\(name).photoeditor")
    }

    // Images directory within project folder
    var imagesDirectory: String {
        return (folderPath as NSString).appendingPathComponent("Images")
    }

    // Thumbnails directory within project folder
    var thumbnailsDirectory: String {
        return (folderPath as NSString).appendingPathComponent("Thumbnails")
    }
}

struct PhotoEdit: Identifiable, Equatable, Codable {
    let id: UUID
    let type: EditType
    let value: Double
    let appliedAt: Date

    init(id: UUID = UUID(), type: EditType, value: Double = 0, appliedAt: Date = Date()) {
        self.id = id
        self.type = type
        self.value = value
        self.appliedAt = appliedAt
    }

    enum EditType: String, CaseIterable, Codable {
        case brightness = "brightness"
        case contrast = "contrast"
        case saturation = "saturation"
        case crop = "crop"
        case resize = "resize"
        case rotation = "rotation"
        case filter = "filter"

        var icon: String {
            switch self {
            case .brightness: return "sun.max"
            case .contrast: return "circle.lefthalf.filled"
            case .saturation: return "drop.degreesign"
            case .crop: return "crop"
            case .resize: return "arrow.up.left.and.arrow.down.right"
            case .rotation: return "rotate.right"
            case .filter: return "camera.filters"
            }
        }
    }
}