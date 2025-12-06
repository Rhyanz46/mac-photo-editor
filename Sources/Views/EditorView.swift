import SwiftUI

struct EditorView: View {
    @ObservedObject var appState: AppState
    @ObservedObject var editorState: EditorState
    @ObservedObject var exportState: ExportState

    var body: some View {
        VStack(spacing: 0) {
            // Toolbar
            ToolbarView(
                editorState: editorState,
                exportState: exportState,
                showExportButton: true
            )

            // Main editing area
            HStack(spacing: 0) {
                // Canvas
                CanvasView(editorState: editorState, currentProject: appState.currentProject)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)

                // Adjustment Panel or Crop Controls
                if editorState.isCropping {
                    CropControls(editorState: editorState)
                        .frame(width: 300)
                } else if editorState.isAdjustmentPanelOpen {
                    AdjustmentPanelView(editorState: editorState)
                        .frame(width: 300)
                }
            }
        }
        .background(Color(NSColor.controlBackgroundColor))
        .onAppear {
            // Connect editorState to appState
            editorState.appState = appState
        }
    }
}

struct ToolbarView: View {
    @ObservedObject var editorState: EditorState
    let exportState: ExportState?
    let showExportButton: Bool

    init(editorState: EditorState, exportState: ExportState?, showExportButton: Bool) {
        self.editorState = editorState
        self.exportState = exportState
        self.showExportButton = showExportButton
    }

    var body: some View {
        HStack(spacing: 12) {
            // Tool buttons
            ForEach(EditorState.EditingTool.allCases) { tool in
                ToolButton(
                    tool: tool,
                    isSelected: editorState.selectedTool == tool,
                    action: { editorState.selectTool(tool) }
                )
            }

            Divider()
                .frame(height: 32)

            // Zoom controls
            HStack(spacing: 8) {
                Button(action: { editorState.setZoom(editorState.imageZoom * 0.8) }) {
                    Image(systemName: "minus.magnifyingglass")
                }
                .buttonStyle(.borderless)

                Text("\(Int(editorState.imageZoom * 100))%")
                    .font(.caption)
                    .frame(width: 40)

                Button(action: { editorState.setZoom(editorState.imageZoom * 1.25) }) {
                    Image(systemName: "plus.magnifyingglass")
                }
                .buttonStyle(.borderless)

                Button("Fit") {
                    editorState.setZoom(1.0)
                }
                .buttonStyle(.borderless)
            }

            Spacer()

            // Action buttons
            HStack(spacing: 12) {
                Button("Undo") {
                    editorState.undo()
                }
                .keyboardShortcut("z", modifiers: .command)

                Button("Redo") {
                    editorState.redo()
                }
                .keyboardShortcut("z", modifiers: [.command, .shift])

                if showExportButton, let exportState = exportState {
                    Divider()
                        .frame(height: 32)

                    Button("Reset") {
                        editorState.resetAdjustments()
                    }

                    Button("Export") {
                        exportState.isShowingExportSheet = true
                    }
                    .buttonStyle(.borderedProminent)
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .background(Color(NSColor.controlBackgroundColor))
        .overlay(
            Rectangle()
                .frame(height: 1)
                .foregroundColor(Color(NSColor.separatorColor)),
            alignment: .bottom
        )
    }
}

struct ToolButton: View {
    let tool: EditorState.EditingTool
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: tool.iconName)
                .font(.title2)
                .foregroundColor(isSelected ? .white : .primary)
        }
        .buttonStyle(.borderless)
        .frame(width: 36, height: 32)
        .background(
            RoundedRectangle(cornerRadius: 6)
                .fill(isSelected ? Color.accentColor : Color.clear)
        )
        .onHover { _ in
            NSCursor.pointingHand.set()
        }
    }
}

struct AdjustmentPanelView: View {
    @ObservedObject var editorState: EditorState

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            // Header
            HStack {
                Text("Adjustments")
                    .font(.headline)
                Spacer()
                Button(action: { editorState.isAdjustmentPanelOpen = false }) {
                    Image(systemName: "xmark")
                }
                .buttonStyle(.borderless)
            }

            // Adjustment sliders
            VStack(spacing: 16) {
                AdjustmentSlider(
                    title: "Brightness",
                    value: $editorState.brightness,
                    range: -1...1
                )

                AdjustmentSlider(
                    title: "Contrast",
                    value: $editorState.contrast,
                    range: -1...1
                )

                AdjustmentSlider(
                    title: "Saturation",
                    value: $editorState.saturation,
                    range: -1...1
                )

                AdjustmentSlider(
                    title: "Exposure",
                    value: $editorState.exposure,
                    range: -2...2
                )
            }

            Spacer()

            // Reset button
            HStack {
                Spacer()
                Button("Reset All") {
                    editorState.resetAdjustments()
                }
                .buttonStyle(.bordered)
            }
        }
        .padding()
        .background(Color(NSColor.controlBackgroundColor))
        .overlay(
            Rectangle()
                .frame(width: 1)
                .foregroundColor(Color(NSColor.separatorColor)),
            alignment: .leading
        )
    }
}

struct AdjustmentSlider: View {
    let title: String
    @Binding var value: Double
    let range: ClosedRange<Double>

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(title)
                    .font(.body)
                Spacer()
                Text(String(format: "%.0f", value * 100))
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Slider(value: $value, in: range) {
                Text(title)
            }
        }
    }
}