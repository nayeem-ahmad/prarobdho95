#!/bin/zsh

# Prarobdho 95 Release Script
# This script builds a release APK and uploads it to Google Drive
# while keeping the shared URL stable (by updating an existing file ID).
# 
# Prerequisites:
# 1. Install gdrive CLI: brew install gdrive
# 2. Authenticate gdrive CLI (one-time): gdrive about
#    (Follow the OAuth flow in your browser)
#
# Usage: ./release.sh [--same]
#   --same    Keep same version without incrementing (optional)

set -e

# Configuration
VERSION_FILE="VERSION"
PROJECT_DIR="$(cd "$(dirname "$0")" && pwd)"

cd "$PROJECT_DIR"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo "${BLUE}╔════════════════════════════════════════╗${NC}"
echo "${BLUE}║       Prarobdho 95 Release Script             ║${NC}"
echo "${BLUE}╚════════════════════════════════════════╝${NC}"
echo ""

# Firebase App Distribution
FIREBASE_PROJECT="${FIREBASE_PROJECT:-prarobdho-95}"
ANDROID_APP_ID="${ANDROID_APP_ID:-1:630327999300:android:a179f4f1766896b4da3511}"
FIREBASE_TESTER_GROUP="${FIREBASE_TESTER_GROUP:-internal}"

# Optional Google Drive file ID for a stable "latest" APK link.
DRIVE_FILE_ID="${DRIVE_FILE_ID:-}"

UPLOAD_TO_DRIVE=false
if [ -n "$DRIVE_FILE_ID" ]; then
    UPLOAD_TO_DRIVE=true
    if ! command -v gdrive &> /dev/null; then
        echo "${RED}Error: gdrive is not installed.${NC}"
        echo "Install it with: ${YELLOW}brew install gdrive${NC}"
        echo "Then authenticate once with: ${YELLOW}gdrive about${NC}"
        exit 1
    fi
    if ! gdrive about > /dev/null 2>&1; then
        echo "${RED}Error: gdrive is not authenticated.${NC}"
        echo "Run: ${YELLOW}gdrive about${NC}"
        echo "Then re-run this script."
        exit 1
    fi
fi

# Read current version
if [ ! -f "$VERSION_FILE" ]; then
    echo "0.1" > "$VERSION_FILE"
fi
CURRENT_VERSION=$(cat "$VERSION_FILE" | tr -d '[:space:]')

# Handle version - increment by default unless --same is passed
if [ "$1" = "--same" ]; then
    echo "${YELLOW}► Keeping version at v${CURRENT_VERSION}${NC}"
else
    # Increment version (0.1 -> 0.2, 0.9 -> 0.10, etc.)
    MAJOR=$(echo "$CURRENT_VERSION" | cut -d. -f1)
    MINOR=$(echo "$CURRENT_VERSION" | cut -d. -f2)
    NEW_MINOR=$((MINOR + 1))
    NEW_VERSION="${MAJOR}.${NEW_MINOR}"
    echo "$NEW_VERSION" > "$VERSION_FILE"
    CURRENT_VERSION=$NEW_VERSION
    echo "${GREEN}✓ Version bumped to v${CURRENT_VERSION}${NC}"
fi

APK_NAME="prarobdho95.apk"

echo "${BLUE}Building version:${NC} v${CURRENT_VERSION}"
echo "${BLUE}APK filename:${NC} ${APK_NAME}"
echo ""

# Update pubspec.yaml version
echo "${YELLOW}► Updating pubspec.yaml version...${NC}"
# Convert 0.1 to 0.1.0 format for pubspec
PUBSPEC_VERSION="${CURRENT_VERSION}.0"
sed -i '' "s/^version: .*/version: ${PUBSPEC_VERSION}/" pubspec.yaml
echo "${GREEN}✓ pubspec.yaml updated to ${PUBSPEC_VERSION}${NC}"

# Clean and get dependencies
echo ""
echo "${YELLOW}► Cleaning project...${NC}"
flutter clean > /dev/null 2>&1
echo "${GREEN}✓ Project cleaned${NC}"

echo ""
echo "${YELLOW}► Getting dependencies...${NC}"
flutter pub get > /dev/null 2>&1
echo "${GREEN}✓ Dependencies fetched${NC}"

# Build release APK
echo ""
echo "${YELLOW}► Building release APK...${NC}"
flutter build apk --release

if [ ! -f "build/app/outputs/flutter-apk/app-release.apk" ]; then
    echo "${RED}Error: APK build failed!${NC}"
    exit 1
fi
echo "${GREEN}✓ APK built successfully${NC}"

# Copy and rename APK
echo ""
echo "${YELLOW}► Preparing APK for upload...${NC}"
mkdir -p releases
cp "build/app/outputs/flutter-apk/app-release.apk" "releases/${APK_NAME}"
echo "${GREEN}✓ APK copied to releases/${APK_NAME}${NC}"

echo ""
echo "${YELLOW}► Uploading to Firebase App Distribution...${NC}"
if ! command -v firebase &> /dev/null; then
    echo "${RED}Error: firebase CLI is not installed.${NC}"
    echo "Install it with: ${YELLOW}npm install -g firebase-tools${NC}"
    exit 1
fi
firebase appdistribution:distribute "releases/${APK_NAME}" \
    --project "$FIREBASE_PROJECT" \
    --app "$ANDROID_APP_ID" \
    --groups "$FIREBASE_TESTER_GROUP" \
    --release-notes "v${CURRENT_VERSION}"
echo "${GREEN}✓ Distributed via Firebase App Distribution${NC}"

if [ "$UPLOAD_TO_DRIVE" = true ]; then
    echo ""
    echo "${YELLOW}► Uploading new APK version to Google Drive (stable file ID)...${NC}"
    gdrive files update "$DRIVE_FILE_ID" "releases/${APK_NAME}" > /dev/null
    echo "${GREEN}✓ Google Drive file updated successfully!${NC}"
fi

echo ""
echo "${BLUE}╔════════════════════════════════════════╗${NC}"
echo "${BLUE}║           Release Complete!            ║${NC}"
echo "${BLUE}╚════════════════════════════════════════╝${NC}"
echo ""
echo "${GREEN}Version:${NC}  v${CURRENT_VERSION}"
echo "${GREEN}APK:${NC}      releases/${APK_NAME}"
if [ "$UPLOAD_TO_DRIVE" = true ]; then
    echo "${GREEN}Drive (view):${NC}     https://drive.google.com/file/d/${DRIVE_FILE_ID}/view"
    echo "${GREEN}Drive (download):${NC} https://drive.google.com/uc?export=download&id=${DRIVE_FILE_ID}"
fi
echo ""
