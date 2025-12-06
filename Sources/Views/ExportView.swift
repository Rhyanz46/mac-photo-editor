import SwiftUI

struct ExportView: View {
    @ObservedObject var exportState: ExportState
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 24) {
            // Header
            VStack(alignment: .leading, spacing: 8) {
                Text("Export Photo")
                    .font(.title2)
                    .fontWeight(.semibold)

                Text("Choose export settings for your photo")
                    .font(.body)
                    .foregroundColor(.secondary)
            }

            // Export format selection
            VStack(alignment: .leading, spacing: 12) {
                Text("Format")
                    .font(.headline)

                HStack(spacing: 12) {
                    ForEach(ExportState.ExportFormat.allCases) { format in
                        FormatButton(
                            format: format,
                            isSelected: exportState.exportFormat == format,
                            action: { exportState.exportFormat = format }
                        )
                    }
                }
            }

            // Quality slider (for JPEG)
            if exportState.exportFormat == .jpeg {
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text("Quality")
                            .font(.headline)
                        Spacer()
                        Text("\(Int(exportState.quality * 100))%")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }

                    Slider(value: $exportState.quality, in: 0.1...1) {
                        Text("Quality")
                    }

                    HStack {
                        Text("Low")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Spacer()
                        Text("High")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
            }

            // Export path
            VStack(alignment: .leading, spacing: 12) {
                Text("Export Location")
                    .font(.headline)

                HStack {
                    TextField("Select export location", text: $exportState.exportPath)
                        .textFieldStyle(.roundedBorder)

                    Button("Browse") {
                        exportState.selectExportPath()
                    }
                    .buttonStyle(.borderedProminent)
                }
            }

            // Preview section
            VStack(alignment: .leading, spacing: 12) {
                Text("Preview")
                    .font(.headline)

                RoundedRectangle(cornerRadius: 8)
                    .fill(Color.gray.opacity(0.2))
                    .frame(height: 200)
                    .overlay(
                        VStack {
                            Image(systemName: "photo")
                                .font(.system(size: 48))
                                .foregroundColor(.gray)
                            Text("Image preview")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    )
            }

            // Progress bar
            if exportState.isExporting {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("Exporting...")
                            .font(.headline)
                        Spacer()
                        Text("\(Int(exportState.exportProgress * 100))%")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }

                    ProgressView(value: exportState.exportProgress)
                        .progressViewStyle(.linear)
                }
            }

            // Buttons
            HStack {
                Button("Cancel") {
                    dismiss()
                }
                .keyboardShortcut(.escape)

                Spacer()

                Button("Export") {
                    Task {
                        await exportState.startExport()
                        if !exportState.isExporting {
                            dismiss()
                        }
                    }
                }
                .buttonStyle(.borderedProminent)
                .keyboardShortcut(.return)
                .disabled(exportState.isExporting || exportState.exportPath.isEmpty)
            }
        }
        .padding(24)
        .frame(width: 500)
    }
}

struct FormatButton: View {
    let format: ExportState.ExportFormat
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Text(format.rawValue)
                    .font(.body)
                    .fontWeight(isSelected ? .semibold : .regular)
                Text(format.fileExtension.uppercased())
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
            .frame(minWidth: 60)
            .padding(.vertical, 8)
            .padding(.horizontal, 12)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(isSelected ? Color.accentColor.opacity(0.2) : Color.clear)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(isSelected ? Color.accentColor : Color.gray.opacity(0.3), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
        .onHover { isHovered in
            if isHovered {
                NSCursor.pointingHand.set()
            } else {
                NSCursor.arrow.set()
            }
        }
    }
}