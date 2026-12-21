#!/bin/sh
# Builds the two Mac apps (VRHS Cameras and VRHS Auditorium Monitors), signs
# them with your Developer ID, has Apple notarize them, and packages both in
# one disk image that opens without warnings on any Mac.
#
# One-time setup: save your notarization credentials in the keychain.
#   xcrun notarytool store-credentials vrhs-notary \
#       --apple-id YOUR_APPLE_ID_EMAIL --team-id YOUR_TEAM_ID
# It asks for an app-specific password: create one at account.apple.com
# under Sign-In and Security › App-Specific Passwords.
#
# Usage (from anywhere):
#   Scripts/release-mac.sh                 build, sign, notarize, package
#   Scripts/release-mac.sh --no-notarize   build, sign and package only (for testing)
#
# Environment:
#   NOTARY_PROFILE   keychain profile name (default: vrhs-notary)
#
# Output: build/release/VRHS-Auditorium-Mac-<version>.dmg

set -eu

NOTARIZE=1
for arg in "$@"; do
    case "$arg" in
        --no-notarize) NOTARIZE=0 ;;
        -h|--help) sed -n '2,20p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
        *) echo "Unknown option: $arg" >&2; exit 2 ;;
    esac
done

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
PROJECT="$ROOT/NDIViewer.xcodeproj"
OUT="$ROOT/build/release"
PROFILE="${NOTARY_PROFILE:-vrhs-notary}"
SCHEMES="MacViewer MonitorsControl"

# Use the full Xcode even if the command line tools are selected.
if ! xcodebuild -version >/dev/null 2>&1; then
    export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
fi

step() { printf '\n==> %s\n' "$*"; }

setting() { # setting SCHEME NAME
    xcodebuild -project "$PROJECT" -scheme "$1" -destination 'generic/platform=macOS' \
        -showBuildSettings 2>/dev/null | awk -v key="$2" '$1 == key { sub(/^[^=]*= /, ""); print; exit }'
}

TEAM_ID="$(setting MacViewer DEVELOPMENT_TEAM)"
VERSION="$(setting MacViewer MARKETING_VERSION)"
BUILD="$(setting MacViewer CURRENT_PROJECT_VERSION)"
[ -n "$TEAM_ID" ] || { echo "No DEVELOPMENT_TEAM set in the project." >&2; exit 1; }

# The Developer ID certificate for this team, used to sign the disk image.
IDENTITY="$(security find-identity -v -p codesigning \
    | awk -v team="($TEAM_ID)" 'index($0, "Developer ID Application:") && index($0, team) { print $2; exit }')"
[ -n "$IDENTITY" ] || { echo "No Developer ID Application certificate for team $TEAM_ID in your keychain." >&2; exit 1; }

if [ "$NOTARIZE" = 1 ] && ! xcrun notarytool history --keychain-profile "$PROFILE" >/dev/null 2>&1; then
    echo "No notarization credentials saved as \"$PROFILE\". See the setup notes at the top of this script," >&2
    echo "or run with --no-notarize to test signing only." >&2
    exit 1
fi

rm -rf "$OUT"
mkdir -p "$OUT/apps"

EXPORT_OPTIONS="$OUT/ExportOptions.plist"
cat > "$EXPORT_OPTIONS" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>method</key>
    <string>developer-id</string>
    <key>signingStyle</key>
    <string>automatic</string>
    <key>teamID</key>
    <string>$TEAM_ID</string>
</dict>
</plist>
EOF

for scheme in $SCHEMES; do
    step "Archiving $scheme"
    xcodebuild -project "$PROJECT" -scheme "$scheme" -configuration Release \
        -destination 'generic/platform=macOS' \
        -archivePath "$OUT/$scheme.xcarchive" \
        -allowProvisioningUpdates -quiet archive

    step "Exporting $scheme with Developer ID"
    xcodebuild -exportArchive -archivePath "$OUT/$scheme.xcarchive" \
        -exportOptionsPlist "$EXPORT_OPTIONS" -exportPath "$OUT/export-$scheme" \
        -allowProvisioningUpdates -quiet
    mv "$OUT/export-$scheme/"*.app "$OUT/apps/"
done

step "Checking signatures"
for app in "$OUT/apps/"*.app; do
    codesign --verify --deep --strict "$app"
    authority="$(codesign -dvv "$app" 2>&1 | awk -F= '/^Authority=/ { print $2; exit }')"
    case "$authority" in
        "Developer ID Application:"*) echo "  $(basename "$app"): $authority" ;;
        *) echo "$(basename "$app") is signed by \"$authority\", not Developer ID." >&2; exit 1 ;;
    esac
done

if [ "$NOTARIZE" = 1 ]; then
    # Notarize the apps themselves, so each one carries its ticket even when
    # copied out of the disk image and opened offline.
    step "Notarizing the apps (usually a few minutes)"
    ditto -c -k --keepParent "$OUT/apps" "$OUT/apps.zip"
    xcrun notarytool submit "$OUT/apps.zip" --keychain-profile "$PROFILE" --wait
    for app in "$OUT/apps/"*.app; do
        xcrun stapler staple -q "$app"
    done
    rm -f "$OUT/apps.zip"
fi

step "Packaging the disk image"
DMG="$OUT/VRHS-Auditorium-Mac-$VERSION.dmg"
STAGING="$OUT/dmg"
mkdir -p "$STAGING"
ditto "$OUT/apps" "$STAGING"
ln -s /Applications "$STAGING/Applications"
hdiutil create -quiet -volname "VRHS Auditorium" -srcfolder "$STAGING" -ov -format UDZO "$DMG"
rm -rf "$STAGING"
codesign --sign "$IDENTITY" --timestamp "$DMG"

if [ "$NOTARIZE" = 1 ]; then
    step "Notarizing the disk image"
    xcrun notarytool submit "$DMG" --keychain-profile "$PROFILE" --wait
    xcrun stapler staple -q "$DMG"

    step "Checking with Gatekeeper"
    for app in "$OUT/apps/"*.app; do
        spctl --assess --type execute "$app" && echo "  $(basename "$app"): accepted"
    done
    spctl --assess --type open --context context:primary-signature "$DMG" && echo "  $(basename "$DMG"): accepted"
fi

rm -rf "$OUT/"*.xcarchive "$OUT/"export-* "$EXPORT_OPTIONS"

step "Done: version $VERSION (build $BUILD)"
echo "  $DMG"
[ "$NOTARIZE" = 1 ] || echo "  Not notarized: Macs other than this one will warn before opening these apps."
