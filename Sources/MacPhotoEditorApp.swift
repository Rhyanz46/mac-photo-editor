import SwiftUI

@main
struct MacPhotoEditorApp: App {
    @StateObject private var appState = AppState()
    @StateObject private var editorState = EditorState()
    @StateObject private var exportState = ExportState()

    var body: some Scene {
        WindowGroup("Photo Editor") {
            AppView(
                appState: appState,
                editorState: editorState,
                exportState: exportState
            )
            .frame(minWidth: 1200, minHeight: 800)
        }

        Settings {
            SettingsView()
        }
    }
}