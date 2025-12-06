import XCTest
@testable import MacPhotoEditor

final class MacPhotoEditorTests: XCTestCase {
    func testAppStateInitialization() {
        let appState = AppState()
        XCTAssertFalse(appState.projects.isEmpty)
        XCTAssertEqual(appState.sidebarSelection, .projects)
        XCTAssertNil(appState.selectedProjectID)
    }

    func testCreateNewProject() {
        let appState = AppState()
        appState.newProjectName = "Test Project"
        appState.createNewProject()

        XCTAssertEqual(appState.projects.first?.name, "Test Project")
        XCTAssertNotNil(appState.selectedProjectID)
        XCTAssertTrue(appState.newProjectName.isEmpty)
    }

    func testDeleteProject() {
        let appState = AppState()
        let firstProject = appState.projects.first!

        appState.selectProject(firstProject.id)
        appState.deleteProject(firstProject.id)

        XCTAssertFalse(appState.projects.contains { $0.id == firstProject.id })
        XCTAssertNil(appState.selectedProjectID)
    }

    func testDuplicateProject() {
        let appState = AppState()
        let firstProject = appState.projects.first!
        let initialCount = appState.projects.count

        appState.duplicateProject(firstProject.id)

        XCTAssertEqual(appState.projects.count, initialCount + 1)
        XCTAssertEqual(appState.projects[1].name, "\(firstProject.name) Copy")
    }

    func testEditorState() {
        let editorState = EditorState()
        XCTAssertNil(editorState.selectedTool)
        XCTAssertEqual(editorState.imageZoom, 1.0)
        XCTAssertEqual(editorState.brightness, 0)

        editorState.selectTool(.adjust)
        XCTAssertEqual(editorState.selectedTool, .adjust)
        XCTAssertTrue(editorState.isAdjustmentPanelOpen)

        editorState.resetAdjustments()
        XCTAssertEqual(editorState.brightness, 0)
        XCTAssertEqual(editorState.contrast, 0)
    }

    func testExportState() {
        let exportState = ExportState()
        XCTAssertEqual(exportState.exportFormat, .png)
        XCTAssertEqual(exportState.quality, 0.9)
        XCTAssertFalse(exportState.isExporting)

        exportState.selectExportPath()
        XCTAssertFalse(exportState.exportPath.isEmpty)
    }
}