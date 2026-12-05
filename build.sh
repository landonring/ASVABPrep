#!/usr/bin/env bash
# Builds ASVAB Prep.app, signs it, and produces a universal zip + checksums.
# No .dmg on purpose: a downloaded disk image is quarantined, so Gatekeeper blocks
# it on other Macs. The zip is installed by install.sh, which never gets that flag.
#
#   ./build.sh                      # normal build
#   VERSION=1.0.7 ./build.sh        # version bump
#   NOTARY_PROFILE=xyz ./build.sh   # also notarize (needs a paid Developer ID)
set -euo pipefail
cd "$(dirname "$0")"

APP_NAME="ASVABPrep"
EXECUTABLE="ASVABPrep"
BUNDLE_ID="com.landonring.asvabprep"
VERSION="${VERSION:-1.0.7}"
BUILD_NUMBER="${BUILD_NUMBER:-$(date +%Y%m%d%H%M)}"
DIST="dist"
RESOURCES="Sources/ASVABPrep/Resources"
APP="$DIST/$APP_NAME.app"
ZIP="$DIST/$APP_NAME-$VERSION.zip"

step() { printf '\033[1;34m▸\033[0m %s\n' "$*"; }
note() { printf '  %s\n' "$*"; }

mkdir -p "$DIST"

step "Compiling (release, universal)"
# SwiftPM's multi-arch flag breaks on a project path containing a space, so build
# each slice separately and merge them with lipo.
ARM_BIN=""
X86_BIN=""
if swift build -c release --arch arm64 --scratch-path .build/arm64 >/tmp/asvab-build-arm64.log 2>&1; then
  ARM_BIN=".build/arm64/release/$EXECUTABLE"
fi
if swift build -c release --arch x86_64 --scratch-path .build/x86_64 >/tmp/asvab-build-x86.log 2>&1; then
  X86_BIN=".build/x86_64/release/$EXECUTABLE"
fi

BIN=""
if [[ -n "$ARM_BIN" && -n "$X86_BIN" ]]; then
  lipo -create "$ARM_BIN" "$X86_BIN" -output "$DIST/$EXECUTABLE"
  BIN="$DIST/$EXECUTABLE"
  note "architectures: $(lipo -archs "$BIN")"
else
  note "cross-compile unavailable — building for this Mac only"
  swift build -c release
  BIN_DIR="$(swift build -c release --show-bin-path)"
  BIN="$BIN_DIR/$EXECUTABLE"
  note "architectures: $(lipo -archs "$BIN" 2>/dev/null || echo unknown)"
fi
[[ -x "$BIN" ]] || { echo "error: missing binary (arm64 log: /tmp/asvab-build-arm64.log, x86 log: /tmp/asvab-build-x86.log)"; exit 1; }

# The SwiftPM resource bundle carries every lesson and question file.
BUNDLE_SRC=""
for candidate in \
  ".build/x86_64/release/${APP_NAME}_${APP_NAME}.bundle" \
  ".build/arm64/release/${APP_NAME}_${APP_NAME}.bundle" \
  ".build/release/${APP_NAME}_${APP_NAME}.bundle"; do
  if [[ -d "$candidate" ]]; then BUNDLE_SRC="$candidate"; break; fi
done
[[ -n "$BUNDLE_SRC" ]] || { echo "error: resource bundle not found"; exit 1; }
note "resources: $BUNDLE_SRC ($(ls "$BUNDLE_SRC" | wc -l | tr -d ' ') files)"

step "Building icon"
PNG="$RESOURCES/icon-1024.png"
ICNS="$RESOURCES/AppIcon.icns"
[[ -f "$PNG" ]] || { echo "error: missing $PNG"; exit 1; }
ICONSET="$(mktemp -d)/AppIcon.iconset"
mkdir -p "$ICONSET"
for size in 16 32 128 256 512; do
  sips -z "$size" "$size" "$PNG" --out "$ICONSET/icon_${size}x${size}.png" >/dev/null
  double=$((size * 2))
  sips -z "$double" "$double" "$PNG" --out "$ICONSET/icon_${size}x${size}@2x.png" >/dev/null
done
iconutil -c icns "$ICONSET" -o "$ICNS"
note "icon: $(basename "$ICNS")"

step "Assembling $APP_NAME.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN" "$APP/Contents/MacOS/$EXECUTABLE"
[[ "$BIN" == "$DIST/$EXECUTABLE" ]] && rm -f "$DIST/$EXECUTABLE"
cp Support/Info.plist "$APP/Contents/Info.plist"
cp "$ICNS" "$APP/Contents/Resources/AppIcon.icns"
ditto "$BUNDLE_SRC" "$APP/Contents/Resources/$(basename "$BUNDLE_SRC")"
printf 'APPL????' > "$APP/Contents/PkgInfo"
plutil -replace CFBundleShortVersionString -string "$VERSION" "$APP/Contents/Info.plist"
plutil -replace CFBundleVersion -string "$BUILD_NUMBER" "$APP/Contents/Info.plist"

step "Signing"
IDENTITIES="$(security find-identity -v -p codesigning 2>/dev/null || true)"
DEV_ID="$(printf '%s\n' "$IDENTITIES" | sed -n 's/.*"\(Developer ID Application: [^"]*\)".*/\1/p' | head -1)"
DEV_CERT="$(printf '%s\n' "$IDENTITIES" | sed -n 's/.*"\(Apple Development: [^"]*\)".*/\1/p' | head -1)"

MODE="adhoc"
SIGN_ID="-"
if [[ -n "$DEV_ID" ]]; then
  MODE="developerid"
  SIGN_ID="$DEV_ID"
elif [[ -n "$DEV_CERT" ]]; then
  MODE="development"
  SIGN_ID="$DEV_CERT"
fi
case "$MODE" in
  developerid)
    note "mode: Developer ID + hardened runtime"
    note "identity: $SIGN_ID"
    codesign --force --sign "$SIGN_ID" --options runtime --timestamp --identifier "$BUNDLE_ID" "$APP"
    ;;
  development)
    note "mode: Apple Development"
    note "identity: $SIGN_ID"
    codesign --force --sign "$SIGN_ID" --identifier "$BUNDLE_ID" "$APP"
    ;;
  *)
    note "mode: ad-hoc (no signing identities found)"
    codesign --force --sign - --identifier "$BUNDLE_ID" "$APP"
    ;;
esac

codesign --verify --deep --strict "$APP" && note "signature verifies"
if ! spctl -a -vv "$APP" 2>&1 | sed 's/^/  /'; then
  note "Gatekeeper rejection is expected unless the build is notarized."
fi

if [[ "$MODE" == "developerid" && -n "${NOTARY_PROFILE:-}" ]]; then
  step "Notarizing (profile: $NOTARY_PROFILE)"
  NOTARY_ZIP="$(mktemp -d)/notarize.zip"
  ditto -c -k --keepParent "$APP" "$NOTARY_ZIP"
  xcrun notarytool submit "$NOTARY_ZIP" --keychain-profile "$NOTARY_PROFILE" --wait
  xcrun stapler staple "$APP"
  xcrun stapler validate "$APP"
  note "notarized and stapled"
elif [[ "$MODE" == "developerid" ]]; then
  note "Developer ID present but NOTARY_PROFILE is unset — skipping notarization."
else
  note "Notarization skipped: needs a paid Developer ID certificate."
  note "A terminal install doesn't need it."
fi

step "Packaging"
rm -f "$ZIP"
ditto -c -k --sequesterRsrc --keepParent "$APP" "$ZIP"
note "$ZIP ($(du -h "$ZIP" | cut -f1))"

(
  cd "$DIST"
  shasum -a 256 "$(basename "$ZIP")" > SHA256SUMS
)

step "Done"
note "Version     $VERSION ($BUILD_NUMBER)"
note "Signing     $MODE"
note "App         $APP ($(du -sh "$APP" | cut -f1))"
note "Zip         $ZIP"
note "Checksums   $DIST/SHA256SUMS"
echo
echo "Install locally:  ./install.sh \"$ZIP\""
echo "Publish these for the one-line install:"
echo "  install.sh, $(basename "$ZIP"), SHA256SUMS"
