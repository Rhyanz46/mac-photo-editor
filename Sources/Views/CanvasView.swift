import SwiftUI
import UniformTypeIdentifiers

struct CanvasView: View {
    @ObservedObject var editorState: EditorState
    let currentProject: PhotoProject?

    init(editorState: EditorState, currentProject: PhotoProject? = nil) {
        self.editorState = editorState
        self.currentProject = currentProject
    }

    var body: some View {
        ZStack {
            // Background grid
            CanvasGridView()

            if let currentImage = editorState.currentImage {
                // Display loaded image with crop overlay if cropping
                ZStack {
                    Image(nsImage: currentImage.image)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .scaleEffect(editorState.imageZoom)
                        .offset(x: editorState.imagePan.width, y: editorState.imagePan.height)
                        .gesture(
                            editorState.isCropping ? nil : DragGesture()
                                .onChanged { value in
                                    editorState.imagePan = CGSize(
                                        width: editorState.imagePan.width + value.translation.width,
                                        height: editorState.imagePan.height + value.translation.height
                                    )
                                }
                        )

                    // Crop overlay - positioned relative to canvas
                    if editorState.isCropping {
                        CropOverlay(editorState: editorState)
                    }
                }
            } else {
                // Empty state with drag and drop
                DropAreaView(editorState: editorState, currentProject: currentProject)
            }

            // Zoom indicator
            if editorState.currentImage != nil {
                VStack {
                    Spacer()
                    HStack {
                        Spacer()
                        Text("Zoom: \(Int(editorState.imageZoom * 100))%")
                            .font(.caption)
                            .padding(8)
                            .background(Color.black.opacity(0.6))
                            .foregroundColor(.white)
                            .cornerRadius(8)
                            .padding()
                    }
                }
            }
        }
        .clipped()
        .onDrop(of: ImageModel.readableContentTypes, isTargeted: $editorState.isDragging) { providers in
            guard let provider = providers.first else { return false }

            provider.loadItem(forTypeIdentifier: UTType.fileURL.identifier, options: nil) { (item, error) in
                guard let data = item as? Data,
                      let url = URL(dataRepresentation: data, relativeTo: nil),
                      url.startAccessingSecurityScopedResource() else {
                    return
                }

                DispatchQueue.main.async {
                    _ = editorState.loadImage(url, to: self.currentProject)
                }

                url.stopAccessingSecurityScopedResource()
            }

            return true
        }
    }
}

struct DropAreaView: View {
    @ObservedObject var editorState: EditorState
    let currentProject: PhotoProject?

    init(editorState: EditorState, currentProject: PhotoProject? = nil) {
        self.editorState = editorState
        self.currentProject = currentProject
    }

    var body: some View {
        RoundedRectangle(cornerRadius: 12)
            .fill(
                LinearGradient(
                    colors: editorState.isDragging ?
                        [Color.accentColor.opacity(0.1), Color.accentColor.opacity(0.05)] :
                        [Color.gray.opacity(0.2), Color.gray.opacity(0.1)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .frame(width: 600, height: 400)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(
                        editorState.isDragging ? Color.accentColor : Color.gray.opacity(0.3),
                        style: StrokeStyle(lineWidth: editorState.isDragging ? 3 : 1, dash: [8])
                    )
            )
            .overlay(
                VStack(spacing: 16) {
                    Image(systemName: editorState.isDragging ? "arrow.down.circle.fill" : "photo")
                        .font(.system(size: editorState.isDragging ? 80 : 64))
                        .foregroundColor(editorState.isDragging ? .accentColor : .gray)
                        .animation(.easeInOut(duration: 0.3), value: editorState.isDragging)

                    VStack(spacing: 4) {
                        Text(editorState.isDragging ? "Drop to open image" : "Drop an image here")
                            .font(.title2)
                            .fontWeight(.medium)
                            .foregroundColor(editorState.isDragging ? .primary : .secondary)

                        Text("or click to browse")
                            .font(.body)
                            .foregroundColor(.secondary)
                    }
                }
                .scaleEffect(editorState.isDragging ? 1.05 : 1.0)
                .animation(.easeInOut(duration: 0.3), value: editorState.isDragging)
            )
            .onTapGesture {
                openImageFile()
            }
    }

    private func openImageFile() {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        panel.canChooseFiles = true
        panel.allowedContentTypes = ImageModel.readableContentTypes

        if panel.runModal() == .OK, let url = panel.url {
            _ = editorState.loadImage(url, to: currentProject)
        }
    }
}

struct CanvasGridView: View {
    var body: some View {
        GeometryReader { geometry in
            Canvas { context, size in
                let gridSize: CGFloat = 20

                context.stroke(
                    Path { path in
                        for x in stride(from: 0, through: size.width, by: gridSize) {
                            path.move(to: CGPoint(x: x, y: 0))
                            path.addLine(to: CGPoint(x: x, y: size.height))
                        }
                        for y in stride(from: 0, through: size.height, by: gridSize) {
                            path.move(to: CGPoint(x: 0, y: y))
                            path.addLine(to: CGPoint(x: size.width, y: y))
                        }
                    },
                    with: .color(Color(NSColor.gridColor))
                )
            }
        }
    }
}