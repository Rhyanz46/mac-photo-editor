import Foundation
import SwiftUI

// Simple state management without external dependencies
class AppState: ObservableObject {
    @Published var projects: [PhotoProject] = []
    @Published var selectedProjectID: UUID?
    @Published var sidebarSelection: SidebarSelection = .projects
    @Published var isShowingNewProjectSheet = false
    @Published var newProjectName = ""
    @Published var newProjectFolder: URL?
    @Published var currentProject: PhotoProject?
    @Published var projectAccessError: String?

    private let projectManager = ProjectManager.shared

    enum SidebarSelection: String, CaseIterable {
        case projects = "Projects"
        case recent = "Recent"
        case favorites = "Favorites"
    }

    init() {
        loadSampleProjects()
    }

    func loadSampleProjects() {
        projects = [] // Start with empty projects
    }

    func createNewProject() {
        guard !newProjectName.isEmpty,
              let folderURL = newProjectFolder else {
            projectAccessError = "Please enter a project name and select a folder"
            return
        }

        // Check folder access
        let accessCheck = projectManager.checkFolderAccess(folderURL)
        guard accessCheck.hasAccess else {
            projectAccessError = accessCheck.error
            return
        }

        // Create project
        let result = projectManager.createProjectStructure(at: folderURL, projectName: newProjectName)

        guard result.success, let project = result.project else {
            projectAccessError = result.error
            return
        }

        projects.insert(project, at: 0)
        selectedProjectID = project.id
        currentProject = project
        isShowingNewProjectSheet = false
        newProjectName = ""
        newProjectFolder = nil
        projectAccessError = nil
    }

    func selectProjectFolder() {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.canCreateDirectories = true
        panel.title = "Select Project Folder"
        panel.prompt = "Select"

        if panel.runModal() == .OK {
            newProjectFolder = panel.url
            projectAccessError = nil
        }
    }

    func openProject() {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.title = "Open Project"
        panel.prompt = "Open"

        if panel.runModal() == .OK,
           let folderURL = panel.url {
            let result = projectManager.loadProject(from: folderURL)

            if result.success, let project = result.project {
                // Check if project already exists
                if !projects.contains(where: { $0.id == project.id }) {
                    projects.append(project)
                }
                selectedProjectID = project.id
                currentProject = project
            } else {
                projectAccessError = result.error
            }
        }
    }

    func deleteProject(_ projectID: UUID) {
        guard let project = projects.first(where: { $0.id == projectID }) else { return }

        // Ask for confirmation
        let alert = NSAlert()
        alert.messageText = "Delete Project"
        alert.informativeText = "Are you sure you want to delete the project \"\(project.name)\"? This will permanently delete all files in the project folder."
        alert.alertStyle = .warning
        alert.addButton(withTitle: "Delete")
        alert.addButton(withTitle: "Cancel")

        if alert.runModal() == .alertFirstButtonReturn {
            // Delete project folder
            if projectManager.deleteProject(project) {
                projects.removeAll { $0.id == projectID }
                if selectedProjectID == projectID {
                    selectedProjectID = nil
                    currentProject = nil
                }
            } else {
                projectAccessError = "Failed to delete project folder."
            }
        }
    }

    func duplicateProject(_ projectID: UUID) {
        if let project = projects.first(where: { $0.id == projectID }) {
            var duplicatedProject = project
            duplicatedProject.id = UUID()
            duplicatedProject.name = "\(project.name) Copy"
            duplicatedProject.createdAt = Date()
            duplicatedProject.modifiedAt = Date()
            projects.insert(duplicatedProject, at: projects.firstIndex(of: project)! + 1)
        }
    }

    func selectProject(_ projectID: UUID?) {
        selectedProjectID = projectID
        if let projectID = projectID,
           let project = projects.first(where: { $0.id == projectID }) {
            currentProject = project
        }
    }
}