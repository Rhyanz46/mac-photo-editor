import Foundation
import SwiftUI

// Export state management
class ExportState: ObservableObject {
    @Published var isShowingExportSheet = false
    @Published var exportFormat: ExportFormat = .png
    @Published var quality: Double = 0.9
    @Published var exportPath: String = ""
    @Published var isExporting = false
    @Published var exportProgress: Double = 0

    enum ExportFormat: String, CaseIterable, Identifiable {
        case png = "PNG"
        case jpeg = "JPEG"
        case tiff = "TIFF"
        case heic = "HEIC"

        var id: String { rawValue }

        var fileExtension: String {
            switch self {
            case .png: return "png"
            case .jpeg: return "jpg"
            case .tiff: return "tiff"
            case .heic: return "heic"
            }
        }
    }

    func selectExportPath() {
        exportPath = "/Users/Downloads/exported_image.\(exportFormat.fileExtension)"
    }

    func startExport() async {
        isExporting = true
        exportProgress = 0

        for progress in stride(from: 0, through: 1, by: 0.1) {
            try? await Task.sleep(nanoseconds: 100_000_000) // 0.1 detik
            await MainActor.run {
                exportProgress = progress
            }
        }

        await MainActor.run {
            isExporting = false
            exportProgress = 1
        }
    }
}