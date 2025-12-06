import SwiftUI

struct SettingsView: View {
    var body: some View {
        TabView {
            GeneralSettingsView()
                .tabItem {
                    Label("General", systemImage: "gear")
                }

            EditorSettingsView()
                .tabItem {
                    Label("Editor", systemImage: "slider.horizontal.3")
                }

            ExportSettingsView()
                .tabItem {
                    Label("Export", systemImage: "square.and.arrow.up")
                }
        }
        .frame(width: 500, height: 400)
    }
}

struct GeneralSettingsView: View {
    var body: some View {
        Form {
            Section(header: Text("Appearance")) {
                Toggle("Dark Mode", isOn: .constant(true))
                Toggle("Show Grid", isOn: .constant(true))
            }

            Section(header: Text("Projects")) {
                Picker("Default save location", selection: .constant("Documents")) {
                    Text("Documents").tag("Documents")
                    Text("Pictures").tag("Pictures")
                    Text("Desktop").tag("Desktop")
                    Text("Custom...").tag("custom")
                }
            }

            Section(header: Text("Updates")) {
                Toggle("Check for updates automatically", isOn: .constant(true))
                Toggle("Include beta versions", isOn: .constant(false))
            }
        }
        .padding()
    }
}

struct EditorSettingsView: View {
    var body: some View {
        Form {
            Section(header: Text("Editing")) {
                Toggle("Auto-save changes", isOn: .constant(true))
                Toggle("Show tooltips", isOn: .constant(true))

                HStack {
                    Text("Undo history")
                    Spacer()
                    TextField("50", text: .constant("50"))
                        .textFieldStyle(.roundedBorder)
                        .frame(width: 60)
                }
            }

            Section(header: Text("Performance")) {
                Toggle("Use GPU acceleration", isOn: .constant(true))
                Toggle("Generate previews automatically", isOn: .constant(false))
            }
        }
        .padding()
    }
}

struct ExportSettingsView: View {
    var body: some View {
        Form {
            Section(header: Text("Default Export Settings")) {
                Picker("Format", selection: .constant("PNG")) {
                    Text("PNG").tag("PNG")
                    Text("JPEG").tag("JPEG")
                    Text("HEIC").tag("HEIC")
                    Text("TIFF").tag("TIFF")
                }

                if true { // JPEG selected
                    HStack {
                        Text("Quality")
                        Spacer()
                        Slider(value: .constant(0.9), in: 0.1...1.0)
                            .frame(width: 100)
                    }
                }
            }

            Section(header: Text("Metadata")) {
                Toggle("Include camera info", isOn: .constant(true))
                Toggle("Include location data", isOn: .constant(false))
                Toggle("Include edit history", isOn: .constant(false))
            }
        }
        .padding()
    }
}