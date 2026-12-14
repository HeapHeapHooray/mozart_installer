#!/usr/bin/env bash
set -e

# Colors for terminal output
BLUE='\033[0;34m'
GREEN='\033[0;32m'
YELLOW='\033[0;33m'
RED='\033[0;31m'
NC='\033[0m'

# Ensure user binary paths are in PATH
export PATH="$HOME/.local/bin:$HOME/.cargo/bin:$PATH"

# Check for cheapwine
if ! command -v cheapwine &> /dev/null; then
    echo -e "${RED}Error: cheapwine is not installed or not in PATH.${NC}"
    echo -e "Please ensure cheapwine is installed before running this script."
    exit 1
fi

# Check for 7z (required for extraction)
SEVENZIP_BIN=""
if command -v 7z &> /dev/null; then
    SEVENZIP_BIN="7z"
elif command -v 7zz &> /dev/null; then
    SEVENZIP_BIN="7zz"
elif command -v 7za &> /dev/null; then
    SEVENZIP_BIN="7za"
else
    echo -e "${RED}Error: 7z (7-zip) is required to extract ScaleRemapper files.${NC}"
    exit 1
fi

PREFIX_PATH="${PWD}/.cheapwine"
if [ ! -d "${PREFIX_PATH}" ] && [ -n "${WINEPREFIX:-}" ] && [ -d "${WINEPREFIX}" ]; then
    PREFIX_PATH="${WINEPREFIX}"
fi

if [ ! -d "${PREFIX_PATH}/drive_c" ]; then
    echo -e "${RED}Error: Wine prefix not found at '${PREFIX_PATH}'.${NC}"
    echo -e "Please run this script from a cheapwine project directory or set WINEPREFIX."
    exit 1
fi

ARCHIVE_PATH="${1:-/tmp/ScaleRemapper_windows.7z}"
EXTRACT_DIR="/tmp/scale_remapper_extracted"

# Execute mozart_downloader scripts in-place via stdin
echo -e "${BLUE}Downloading ScaleRemapper via mozart_downloader...${NC}"
curl -sSL https://raw.githubusercontent.com/HeapHeapHooray/mozart_downloader/main/download_scale_remapper.sh | bash -s -- "$ARCHIVE_PATH"

ACTUAL_ARCHIVE="$ARCHIVE_PATH"
if [ -d "$ARCHIVE_PATH" ]; then
    ACTUAL_ARCHIVE=$(find "$ARCHIVE_PATH" -maxdepth 1 -type f -iname "*ScaleRemapper*.7z" -print -quit 2>/dev/null || true)
fi

if [ -z "$ACTUAL_ARCHIVE" ] || [ ! -f "$ACTUAL_ARCHIVE" ]; then
    echo -e "${RED}Error: Could not find downloaded ScaleRemapper archive at '${ARCHIVE_PATH}'.${NC}"
    exit 1
fi

echo -e "${BLUE}Extracting ScaleRemapper archive...${NC}"
rm -rf "$EXTRACT_DIR"
mkdir -p "$EXTRACT_DIR"
"$SEVENZIP_BIN" x -y -o"$EXTRACT_DIR" "$ACTUAL_ARCHIVE"

# Prefer the top-level .vst3 bundle directory; fall back to a standalone .vst3 file
VST3_SOURCE=$(find "$EXTRACT_DIR" -type d -iname "*.vst3" -print -quit 2>/dev/null || true)
if [ -z "$VST3_SOURCE" ]; then
    VST3_SOURCE=$(find "$EXTRACT_DIR" -type f -iname "*.vst3" -print -quit 2>/dev/null || true)
fi

if [ -z "$VST3_SOURCE" ]; then
    echo -e "${RED}Error: Could not find a .vst3 plugin inside the extracted archive.${NC}"
    rm -rf "$EXTRACT_DIR"
    exit 1
fi

VST3_DIR="${PREFIX_PATH}/drive_c/Program Files/Common Files/VST3"
VST3_NAME=$(basename "$VST3_SOURCE")
VST3_TARGET="${VST3_DIR}/${VST3_NAME}"

echo -e "${BLUE}Moving ${VST3_NAME} to ${VST3_DIR}...${NC}"
mkdir -p "$VST3_DIR"
rm -rf "$VST3_TARGET"
mv "$VST3_SOURCE" "$VST3_TARGET"

rm -rf "$EXTRACT_DIR"

echo -e "\n${GREEN}=== ScaleRemapper VST3 downloaded and installed successfully! ===${NC}"
echo -e "Installed to: ${VST3_TARGET}"
