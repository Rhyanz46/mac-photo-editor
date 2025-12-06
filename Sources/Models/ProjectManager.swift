import Foundation
import UniformTypeIdentifiers
import AppKit

class ProjectManager: ObservableObject {
    static let shared = ProjectManager()

    private init() {}

    // Check if we have access to the folder
    func checkFolderAccess(_ url: URL) -> (hasAccess: Bool, error: String?) {
        // Start accessing security scoped resource
        let hasAccess = url.startAccessingSecurityScopedResource()

        guard hasAccess else {
            return (false, "Cannot access the selected folder. Please grant permission.")
        }

        // Check if directory exists and is readable/writable
        var isDir: ObjCBool = false
        let fileManager = FileManager.default

        guard fileManager.fileExists(atPath: url.path, isDirectory: &isDir) else {
            url.stopAccessingSecurityScopedResource()
            return (false, "The selected path does not exist.")
        }

        guard isDir.boolValue else {
            url.stopAccessingSecurityScopedResource()
            return (false, "The selected path is not a folder.")
        }

        // Test write access
        let testFile = url.appendingPathComponent(".photographer_access_test")
        do {
            try Data().write(to: testFile)
            try fileManager.removeItem(at: testFile)
        } catch {
            url.stopAccessingSecurityScopedResource()
            return (false, "Cannot write to the selected folder: \(error.localizedDescription)")
        }

        url.stopAccessingSecurityScopedResource()
        return (true, nil)
    }

    // Create new project folder structure
    func createProjectStructure(at folderURL: URL, projectName: String) -> (success: Bool, project: PhotoProject?, error: String?) {
        // Start accessing security scoped resource
        guard folderURL.startAccessingSecurityScopedResource() else {
            return (false, nil, "Cannot access the selected folder.")
        }
        defer { folderURL.stopAccessingSecurityScopedResource() }

        let fileManager = FileManager.default

        // Create project directory
        let projectDir = folderURL.appendingPathComponent(projectName)
        do {
            try fileManager.createDirectory(at: projectDir, withIntermediateDirectories: true)
        } catch {
            return (false, nil, "Cannot create project directory: \(error.localizedDescription)")
        }

        // Create subdirectories
        let imagesDir = projectDir.appendingPathComponent("Images")
        let thumbnailsDir = projectDir.appendingPathComponent("Thumbnails")

        do {
            try fileManager.createDirectory(at: imagesDir, withIntermediateDirectories: true)
            try fileManager.createDirectory(at: thumbnailsDir, withIntermediateDirectories: true)
        } catch {
            return (false, nil, "Cannot create project subdirectories: \(error.localizedDescription)")
        }

        // Create project
        let project = PhotoProject(
            name: projectName,
            folderPath: projectDir.path
        )

        // Save project metadata
        if !saveProject(project) {
            return (false, nil, "Cannot save project metadata.")
        }

        return (true, project, nil)
    }

    // Save project metadata to file
    func saveProject(_ project: PhotoProject) -> Bool {
        let url = URL(fileURLWithPath: project.folderPath)
        guard url.startAccessingSecurityScopedResource() else { return false }
        defer { url.stopAccessingSecurityScopedResource() }

        let projectFileURL = URL(fileURLWithPath: project.projectFilePath)

        do {
            let data = try JSONEncoder().encode(project)
            try data.write(to: projectFileURL)
            return true
        } catch {
            print("Failed to save project: \(error)")
            return false
        }
    }

    // Load project from metadata file
    func loadProject(from folderURL: URL) -> (success: Bool, project: PhotoProject?, error: String?) {
        guard folderURL.startAccessingSecurityScopedResource() else {
            return (false, nil, "Cannot access the selected folder.")
        }
        defer { folderURL.stopAccessingSecurityScopedResource() }

        let fileManager = FileManager.default
        let contents = try? fileManager.contentsOfDirectory(atPath: folderURL.path)

        // Find .photoeditor file
        guard let photoEditorFile = contents?.first(where: { $0.hasSuffix(".photoeditor") }) else {
            return (false, nil, "No project file found in the selected folder.")
        }

        let projectFileURL = folderURL.appendingPathComponent(photoEditorFile)

        do {
            let data = try Data(contentsOf: projectFileURL)
            let project = try JSONDecoder().decode(PhotoProject.self, from: data)

            // Verify folder structure exists
            let imagesDir = URL(fileURLWithPath: project.imagesDirectory)
            let thumbnailsDir = URL(fileURLWithPath: project.thumbnailsDirectory)

            var isDir: ObjCBool = false
            guard fileManager.fileExists(atPath: imagesDir.path, isDirectory: &isDir), isDir.boolValue,
                  fileManager.fileExists(atPath: thumbnailsDir.path, isDirectory: &isDir), isDir.boolValue else {
                return (false, nil, "Project folder structure is corrupted.")
            }

            return (true, project, nil)
        } catch {
            return (false, nil, "Failed to load project: \(error.localizedDescription)")
        }
    }

    // Delete project folder
    func deleteProject(_ project: PhotoProject) -> Bool {
        let url = URL(fileURLWithPath: project.folderPath)
        guard url.startAccessingSecurityScopedResource() else { return false }
        defer { url.stopAccessingSecurityScopedResource() }

        do {
            try FileManager.default.removeItem(at: url)
            return true
        } catch {
            print("Failed to delete project: \(error)")
            return false
        }
    }

    // Copy image to project's Images folder
    func copyImageToProject(_ imageURL: URL, project: PhotoProject) -> (success: Bool, newPath: String?, error: String?) {
        let projectURL = URL(fileURLWithPath: project.folderPath)
        guard projectURL.startAccessingSecurityScopedResource() else {
            return (false, nil, "Cannot access project folder.")
        }
        defer { projectURL.stopAccessingSecurityScopedResource() }

        let imagesURL = projectURL.appendingPathComponent("Images")
        let destinationURL = imagesURL.appendingPathComponent(imageURL.lastPathComponent)

        do {
            // If file exists, create unique name
            var finalDestinationURL = destinationURL
            var counter = 1
            while FileManager.default.fileExists(atPath: finalDestinationURL.path) {
                let nameWithoutExt = (imageURL.lastPathComponent as NSString).deletingPathExtension
                let ext = (imageURL.lastPathComponent as NSString).pathExtension
                finalDestinationURL = imagesURL.appendingPathComponent("\(nameWithoutExt)_\(counter).\(ext)")
                counter += 1
            }

            try FileManager.default.copyItem(at: imageURL, to: finalDestinationURL)
            return (true, finalDestinationURL.path, nil)
        } catch {
            return (false, nil, "Failed to copy image: \(error.localizedDescription)")
        }
    }

    // Create thumbnail for image
    func createThumbnail(for image: NSImage, in project: PhotoProject) -> String? {
        guard let tiffData = image.tiffRepresentation,
              let bitmapImage = NSBitmapImageRep(data: tiffData),
              let pngData = bitmapImage.representation(using: .png, properties: [:]) else {
            return nil
        }

        let thumbnailSize = NSSize(width: 200, height: 200)
        let thumbnail = image.resize(to: thumbnailSize)

        guard let thumbnailTIFF = thumbnail.tiffRepresentation,
              let thumbnailBitmap = NSBitmapImageRep(data: thumbnailTIFF),
              let thumbnailPNG = thumbnailBitmap.representation(using: .png, properties: [:]) else {
            return nil
        }

        let projectURL = URL(fileURLWithPath: project.folderPath)
        guard projectURL.startAccessingSecurityScopedResource() else { return nil }
        defer { projectURL.stopAccessingSecurityScopedResource() }

        let thumbnailsURL = projectURL.appendingPathComponent("Thumbnails")
        let filename = "\(UUID().uuidString).png"
        let fileURL = thumbnailsURL.appendingPathComponent(filename)

        do {
            try thumbnailPNG.write(to: fileURL)
            return fileURL.path
        } catch {
            print("Failed to save thumbnail: \(error)")
            return nil
        }
    }
}

// Extension for image resizing
extension NSImage {
    func resize(to size: NSSize) -> NSImage {
        let newImage = NSImage(size: size)
        newImage.lockFocus()
        self.draw(in: NSRect(origin: .zero, size: size),
                 from: NSRect(origin: .zero, size: self.size),
                 operation: .copy,
                 fraction: 1.0)
        newImage.unlockFocus()
        return newImage
    }
}