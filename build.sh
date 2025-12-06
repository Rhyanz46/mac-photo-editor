#!/bin/bash

# Build script for Mac Photo Editor
# Optimized for Apple Silicon

echo "Building Mac Photo Editor for Apple Silicon..."

# Create build directory
mkdir -p build

# Build for Apple Silicon
swift build -c release --arch arm64

# Copy binary to build directory
cp .build/release/MacPhotoEditor build/

# Create app bundle
mkdir -p "build/Mac Photo Editor.app/Contents/MacOS"
mkdir -p "build/Mac Photo Editor.app/Contents/Resources"

# Copy binary
cp .build/release/MacPhotoEditor "build/Mac Photo Editor.app/Contents/MacOS/"

# Copy Info.plist
cp Info.plist "build/Mac Photo Editor.app/Contents/"

# Create PkgInfo
echo "APPL????" > "build/Mac Photo Editor.app/Contents/PkgInfo"

echo "Build complete! App bundle created at build/Mac Photo Editor.app"