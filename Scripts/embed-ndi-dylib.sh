#!/bin/sh
# Copies the NDI runtime library (and NDI's license notices) into the Mac
# Mac apps and signs the library. Run by the MacViewer and MonitorsControl
# targets' build phases. Does nothing in iPhone and iPad builds.
set -eu

[ "${PLATFORM_NAME:-macosx}" = "macosx" ] || exit 0

src="${NDI_SDK_DIR}/lib/macOS"
frameworks="${TARGET_BUILD_DIR}/${FRAMEWORKS_FOLDER_PATH}"
resources="${TARGET_BUILD_DIR}/${UNLOCALIZED_RESOURCES_FOLDER_PATH}"

mkdir -p "$frameworks" "$resources"
ditto "$src/libndi.dylib" "$frameworks/libndi.dylib"
ditto "$src/libndi_licenses.txt" "$resources/NDI-licenses.txt"

if [ "${CODE_SIGNING_ALLOWED:-NO}" = "YES" ] && [ -n "${EXPANDED_CODE_SIGN_IDENTITY:-}" ]; then
    codesign --force --sign "$EXPANDED_CODE_SIGN_IDENTITY" --timestamp=none --options runtime "$frameworks/libndi.dylib"
fi
