import SwiftUI

struct CropOverlay: View {
    @ObservedObject var editorState: EditorState
    @State private var dragStartLocation: CGPoint = .zero
    @State private var isDragging = false
    @State private var resizeHandle: CropHandle?
    @State private var initialRect: CGRect = .zero

    var body: some View {
        if editorState.isCropping, let cropSelection = editorState.cropSelection {
            ZStack {
                // Dark overlay outside crop area
                ZStack {
                    Rectangle()
                        .fill(Color.black.opacity(0.5))
                    Rectangle()
                        .fill(Color.clear)
                        .frame(width: cropSelection.rect.width,
                               height: cropSelection.rect.height)
                        .position(x: cropSelection.rect.midX,
                                 y: cropSelection.rect.midY)
                        .blendMode(.destinationOut)
                }
                .compositingGroup()
                .allowsHitTesting(false)

                // Crop selection border
                Rectangle()
                    .stroke(Color.white, lineWidth: 2)
                    .frame(width: cropSelection.rect.width,
                           height: cropSelection.rect.height)
                    .position(x: cropSelection.rect.midX,
                             y: cropSelection.rect.midY)

                // Grid lines (rule of thirds)
                Path { path in
                    let rect = cropSelection.rect
                    // Vertical lines
                    path.move(to: CGPoint(x: rect.minX + rect.width/3, y: rect.minY))
                    path.addLine(to: CGPoint(x: rect.minX + rect.width/3, y: rect.maxY))
                    path.move(to: CGPoint(x: rect.minX + 2*rect.width/3, y: rect.minY))
                    path.addLine(to: CGPoint(x: rect.minX + 2*rect.width/3, y: rect.maxY))
                    // Horizontal lines
                    path.move(to: CGPoint(x: rect.minX, y: rect.minY + rect.height/3))
                    path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY + rect.height/3))
                    path.move(to: CGPoint(x: rect.minX, y: rect.minY + 2*rect.height/3))
                    path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY + 2*rect.height/3))
                }
                .stroke(Color.white.opacity(0.5), style: StrokeStyle(lineWidth: 1, dash: [2, 2]))
                .allowsHitTesting(false)

                // Resize handles
                ForEach(CropHandle.allCases, id: \.self) { handle in
                    CropHandleView(handle: handle, cropRect: cropSelection.rect, editorState: editorState)
                }

                // Draggable crop area with handles
                Rectangle()
                    .stroke(Color.white, lineWidth: 2)
                    .frame(width: cropSelection.rect.width,
                           height: cropSelection.rect.height)
                    .position(x: cropSelection.rect.midX,
                             y: cropSelection.rect.midY)
                    .overlay(
                        // Add subtle hint that this is draggable
                        Rectangle()
                            .fill(Color.white.opacity(0.1))
                            .frame(width: cropSelection.rect.width - 4,
                                   height: cropSelection.rect.height - 4)
                    )
                    .contentShape(Rectangle())
                    .onHover { _ in
                    }
                    .gesture(
                        DragGesture()
                            .onChanged { value in
                                if !isDragging {
                                    isDragging = true
                                    dragStartLocation = value.startLocation
                                    initialRect = cropSelection.rect
                                    NSCursor.pointingHand.set()
                                }

                                let translation = CGPoint(
                                    x: value.location.x - dragStartLocation.x,
                                    y: value.location.y - dragStartLocation.y
                                )

                                var newRect = initialRect
                                newRect.origin.x += translation.x
                                newRect.origin.y += translation.y

                                // Constrain to canvas bounds
                                let canvasBounds = CGRect(origin: .zero, size: CGSize(width: 800, height: 600))
                                newRect = newRect.constrainTo(canvasBounds)

                                editorState.updateCropSelection(newRect)
                            }
                            .onEnded { _ in
                                isDragging = false
                                NSCursor.arrow.set()
                            }
                    )
            }
        }
    }
}

struct CropHandleView: View {
    let handle: CropHandle
    let cropRect: CGRect
    @ObservedObject var editorState: EditorState

    var position: CGPoint {
        switch handle {
        case .topLeft:
            return CGPoint(x: cropRect.minX, y: cropRect.minY)
        case .top:
            return CGPoint(x: cropRect.midX, y: cropRect.minY)
        case .topRight:
            return CGPoint(x: cropRect.maxX, y: cropRect.minY)
        case .right:
            return CGPoint(x: cropRect.maxX, y: cropRect.midY)
        case .bottomRight:
            return CGPoint(x: cropRect.maxX, y: cropRect.maxY)
        case .bottom:
            return CGPoint(x: cropRect.midX, y: cropRect.maxY)
        case .bottomLeft:
            return CGPoint(x: cropRect.minX, y: cropRect.maxY)
        case .left:
            return CGPoint(x: cropRect.minX, y: cropRect.midY)
        }
    }

    var body: some View {
        Circle()
            .fill(Color.white)
            .frame(width: 12, height: 12)
            .overlay(
                Circle()
                    .stroke(Color.accentColor, lineWidth: 2)
            )
            .position(x: position.x, y: position.y)
            .gesture(
                DragGesture()
                    .onChanged { value in
                        resizeCrop(handle: handle, translation: value.translation)
                    }
            )
    }

    private func resizeCrop(handle: CropHandle, translation: CGSize) {
        guard let cropSelection = editorState.cropSelection else { return }

        var newRect = cropSelection.rect

        switch handle {
        case .topLeft:
            newRect.origin.x += translation.width
            newRect.origin.y += translation.height
            newRect.size.width -= translation.width
            newRect.size.height -= translation.height
        case .top:
            newRect.origin.y += translation.height
            newRect.size.height -= translation.height
        case .topRight:
            newRect.size.width += translation.width
            newRect.size.height -= translation.height
        case .right:
            newRect.size.width += translation.width
        case .bottomRight:
            newRect.size.width += translation.width
            newRect.size.height += translation.height
        case .bottom:
            newRect.size.height += translation.height
        case .bottomLeft:
            newRect.origin.x += translation.width
            newRect.size.width -= translation.width
            newRect.size.height += translation.height
        case .left:
            newRect.origin.x += translation.width
            newRect.size.width -= translation.width
        }

        // Ensure minimum size
        newRect.size.width = max(50, newRect.size.width)
        newRect.size.height = max(50, newRect.size.height)

        // Constrain to canvas bounds
        let canvasBounds = CGRect(origin: .zero, size: CGSize(width: 800, height: 600))
        newRect = newRect.constrainTo(canvasBounds)

        editorState.updateCropSelection(newRect)
    }
}

struct CropControls: View {
    @ObservedObject var editorState: EditorState

    var body: some View {
        VStack(spacing: 16) {
            // Aspect ratio selector
            VStack(alignment: .leading, spacing: 8) {
                Text("Aspect Ratio")
                    .font(.headline)

                Picker("Aspect Ratio", selection: Binding(
                    get: { editorState.cropSelection?.aspectRatio ?? .free },
                    set: { editorState.setCropAspectRatio($0) }
                )) {
                    Text("Freeform").tag(CropSelection.AspectRatio.free)
                    Text("Original").tag(CropSelection.AspectRatio.original)
                    Text("Square (1:1)").tag(CropSelection.AspectRatio.square)
                    Text("4:3 Landscape").tag(CropSelection.AspectRatio.landscape4_3)
                    Text("4:3 Portrait").tag(CropSelection.AspectRatio.portrait4_3)
                    Text("16:9 Landscape").tag(CropSelection.AspectRatio.landscape16_9)
                    Text("16:9 Portrait").tag(CropSelection.AspectRatio.portrait16_9)
                }
                .pickerStyle(.menu)
            }

            // Crop actions
            HStack(spacing: 12) {
                Button("Cancel") {
                    editorState.cancelCrop()
                }
                .keyboardShortcut(.escape)

                Spacer()

                Button("Apply") {
                    _ = editorState.applyCrop()
                }
                .buttonStyle(.borderedProminent)
                .keyboardShortcut(.return)
            }
        }
        .padding()
    }
}

extension CGRect {
    func constrainTo(_ bounds: CGRect) -> CGRect {
        var newRect = self

        // Ensure within bounds
        if newRect.minX < bounds.minX {
            let shift = bounds.minX - newRect.minX
            newRect.origin.x += shift
            newRect.size.width -= shift
        }
        if newRect.minY < bounds.minY {
            let shift = bounds.minY - newRect.minY
            newRect.origin.y += shift
            newRect.size.height -= shift
        }
        if newRect.maxX > bounds.maxX {
            let shift = newRect.maxX - bounds.maxX
            newRect.size.width -= shift
        }
        if newRect.maxY > bounds.maxY {
            let shift = newRect.maxY - bounds.maxY
            newRect.size.height -= shift
        }

        return newRect
    }
}