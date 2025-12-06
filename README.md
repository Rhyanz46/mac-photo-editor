# Mac Photo Editor

A powerful photo editing application for macOS, optimized for Apple Silicon chips.

## Screnshoots
<img width="1800" height="1169" alt="image" src="https://github.com/user-attachments/assets/23dde80e-11f9-47f5-a71a-8bc54060c434" />


## Features

- **Modern UI**: Clean and intuitive interface built with SwiftUI
- **Project Management**: Organize your photos in projects
- **Editing Tools**: Comprehensive set of photo editing tools
  - Brightness, Contrast, Saturation adjustments
  - Crop, Rotate, and Resize tools
  - Filters and Effects
- **Non-destructive Editing**: All edits are non-destructive and can be undone
- **Export Options**: Export to various formats (PNG, JPEG, HEIC, TIFF)
- **Native Performance**: Optimized for Apple Silicon (M1/M2/M3)

## Requirements

- macOS 13.0 or later
- Apple Silicon Mac (M1, M2, or M3)

## Building from Source

1. Clone this repository
2. Navigate to the project directory
3. Run the build script:

```bash
./build.sh
```

This will create an app bundle at `build/Mac Photo Editor.app`

## Usage

1. Open the application
2. Create a new project or import existing photos
3. Use the editing tools to enhance your photos
4. Export your work in your preferred format

## Architecture

The app is built using:

- **SwiftUI**: For the user interface
- **The Composable Architecture (TCA)**: For state management
- **Core Image**: For image processing
- **File Manager**: For project and file management

## Project Structure

```
MacPhotoEditor/
├── Sources/
│   ├── Models/          # Data models
│   ├── Features/        # TCA features
│   ├── Views/           # SwiftUI views
│   └── App files        # Main app entry point
├── Resources/           # App resources
├── Tests/              # Unit tests
└── build.sh            # Build script
```

## License

Copyright © 2024. All rights reserved.
