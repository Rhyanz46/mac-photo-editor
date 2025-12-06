import SwiftUI

struct AppView: View {
    @ObservedObject var appState: AppState
    @ObservedObject var editorState: EditorState
    @ObservedObject var exportState: ExportState

    var body: some View {
        NavigationSplitView {
            // Sidebar
            SidebarView(appState: appState)
        } detail: {
            // Main Content
            Group {
                if let projectID = appState.selectedProjectID,
                   appState.projects.contains(where: { $0.id == projectID }) {
                    EditorView(
                        appState: appState,
                        editorState: editorState,
                        exportState: exportState
                    )
                } else {
                    NoProjectSelectedView(appState: appState)
                }
            }
            .sheet(isPresented: $exportState.isShowingExportSheet) {
                ExportView(exportState: exportState)
            }
            .sheet(isPresented: $appState.isShowingNewProjectSheet) {
                NewProjectSheet(appState: appState)
            }
        }
        .navigationTitle("Photo Editor")
    }
}

struct SidebarView: View {
    @ObservedObject var appState: AppState

    var body: some View {
        VStack(spacing: 0) {
            // Header dengan tombol New Project
            HStack {
                Text("Projects")
                    .font(.headline)
                Spacer()
                Button(action: { appState.openProject() }) {
                    Image(systemName: "folder")
                        .font(.title2)
                }
                .buttonStyle(.borderless)
                .help("Open Project")
                Button(action: { appState.isShowingNewProjectSheet = true }) {
                    Image(systemName: "plus")
                        .font(.title2)
                }
                .buttonStyle(.borderless)
                .help("New Project")
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)

            Divider()

            // Sidebar Selection
            List(AppState.SidebarSelection.allCases, id: \.self, selection: $appState.sidebarSelection) { selection in
                Label(selection.rawValue, systemImage: sidebarIcon(for: selection))
            }
            .listStyle(.sidebar)

            Divider()

            // Project List
            if appState.sidebarSelection == .projects {
                List(appState.projects, id: \.id, selection: $appState.selectedProjectID) { project in
                    ProjectRowView(project: project, appState: appState)
                }
                .listStyle(.plain)
            } else {
                VStack {
                    Spacer()
                    Text("No items in \(appState.sidebarSelection.rawValue)")
                        .foregroundColor(.secondary)
                    Spacer()
                }
            }
        }
        .frame(minWidth: 250)
    }

    private func sidebarIcon(for selection: AppState.SidebarSelection) -> String {
        switch selection {
        case .projects: return "folder"
        case .recent: return "clock"
        case .favorites: return "star"
        }
    }
}

struct ProjectRowView: View {
    let project: PhotoProject
    @ObservedObject var appState: AppState

    var body: some View {
        HStack {
            // Thumbnail placeholder
            RoundedRectangle(cornerRadius: 8)
                .fill(Color.gray.opacity(0.3))
                .frame(width: 48, height: 48)
                .overlay(
                    Image(systemName: "photo")
                        .foregroundColor(.gray)
                )

            VStack(alignment: .leading, spacing: 2) {
                Text(project.name)
                    .font(.body)
                    .lineLimit(1)
                Text(project.modifiedAt, style: .relative)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Spacer()

            // Context menu
            Menu {
                Button("Duplicate") {
                    appState.duplicateProject(project.id)
                }
                Divider()
                Button("Delete", role: .destructive) {
                    appState.deleteProject(project.id)
                }
            } label: {
                Image(systemName: "ellipsis")
                    .foregroundColor(.secondary)
            }
            .menuStyle(.borderlessButton)
        }
        .padding(.vertical, 4)
        .contextMenu {
            Button("Duplicate") {
                appState.duplicateProject(project.id)
            }
            Divider()
            Button("Delete", role: .destructive) {
                appState.deleteProject(project.id)
            }
        }
    }
}

struct NoProjectSelectedView: View {
    @ObservedObject var appState: AppState

    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "photo.on.rectangle")
                .font(.system(size: 64))
                .foregroundColor(.gray)

            Text("No Project Selected")
                .font(.title2)
                .fontWeight(.medium)

            Text("Create a new project or select an existing one to start editing")
                .font(.body)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)

            Button("Create New Project") {
                appState.isShowingNewProjectSheet = true
            }
            .buttonStyle(.borderedProminent)
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

struct NewProjectSheet: View {
    @ObservedObject var appState: AppState

    var body: some View {
        VStack(spacing: 20) {
            Text("New Project")
                .font(.title2)
                .fontWeight(.semibold)

            VStack(alignment: .leading, spacing: 8) {
                Text("Project Name")
                    .font(.headline)
                TextField("Enter project name", text: $appState.newProjectName)
                    .textFieldStyle(.roundedBorder)
            }

            VStack(alignment: .leading, spacing: 8) {
                Text("Project Folder")
                    .font(.headline)
                HStack {
                    TextField(appState.newProjectFolder?.path ?? "Select a folder", text: .constant(""))
                        .textFieldStyle(.roundedBorder)
                        .disabled(true)
                    Button("Browse") {
                        appState.selectProjectFolder()
                    }
                    .buttonStyle(.borderedProminent)
                }
            }

            // Error message
            if let error = appState.projectAccessError {
                Text(error)
                    .foregroundColor(.red)
                    .font(.caption)
            }

            HStack {
                Button("Cancel") {
                    appState.isShowingNewProjectSheet = false
                    appState.newProjectName = ""
                    appState.newProjectFolder = nil
                    appState.projectAccessError = nil
                }
                .keyboardShortcut(.escape)

                Spacer()

                Button("Create") {
                    appState.createNewProject()
                }
                .buttonStyle(.borderedProminent)
                .keyboardShortcut(.return)
                .disabled(appState.newProjectName.isEmpty || appState.newProjectFolder == nil)
            }
        }
        .padding(24)
        .frame(width: 500)
    }
}