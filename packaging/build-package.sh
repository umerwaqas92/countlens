#!/bin/bash
# Builds the CodeCanyon release ZIP for CountLens.
# Produces:
#   dist/countlens_flutter.zip
#   ├── countlens/          (clean Flutter project, no build/IDE/local artifacts)
#   ├── documentation/      (index.html + screenshots)
#   ├── Changelog.html
#   └── LICENSES.md
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
OUT="$ROOT/dist/countlens_flutter.zip"
STAGE="$(mktemp -d)"
trap 'rm -rf "$STAGE"' EXIT

mkdir -p "$STAGE/countlens" "$STAGE/documentation" "$ROOT/dist"

rsync -a \
  --exclude='.git' --exclude='build' --exclude='.dart_tool' \
  --exclude='.idea' --exclude='*.iml' --exclude='.DS_Store' --exclude='*.log' --exclude='*.zip' \
  --exclude='.flutter-plugins' --exclude='.flutter-plugins-dependencies' \
  --exclude='android/.gradle' --exclude='android/.kotlin' --exclude='android/app/.cxx' \
  --exclude='android/build' --exclude='android/app/build' \
  --exclude='android/local.properties' --exclude='android/key.properties' \
  --exclude='*.jks' --exclude='*.keystore' \
  --exclude='GeneratedPluginRegistrant.java' \
  --exclude='ios/Pods' --exclude='ios/.symlinks' --exclude='ios/Flutter/ephemeral' \
  --exclude='ios/Flutter/Generated.xcconfig' --exclude='ios/Flutter/flutter_export_environment.sh' \
  --exclude='ios/Runner/GeneratedPluginRegistrant.*' \
  --exclude='ios/Runner.xcworkspace/xcuserdata' --exclude='ios/Runner.xcodeproj/xcuserdata' \
  --exclude='*.xcuserdatad' \
  --exclude='macos/Pods' --exclude='macos/Flutter/ephemeral' \
  --exclude='linux/flutter/ephemeral' --exclude='windows/flutter/ephemeral' \
  --exclude='*ephemeral*' --exclude='*symlinks*' --exclude='*.symlinks*' \
  --exclude='swiftpm' --exclude='*/swiftpm*' \
  --exclude='.serve_tls' --exclude='serve.sh' --exclude='tool' \
  --exclude='docs' --exclude='documentation' --exclude='packaging' --exclude='dist' \
  --exclude='node_modules' --exclude='.fvm' --exclude='build.sh' --exclude='description.html' \
  --exclude='Changelog.html' --exclude='LICENSES.md' --exclude='CODECANYON_DESCRIPTION.md' \
  "$ROOT/" "$STAGE/countlens/"

# Copy offline documentation and top-level release files
cp -R "$ROOT/documentation/"* "$STAGE/documentation/"
cp "$ROOT/Changelog.html" "$ROOT/LICENSES.md" "$STAGE/"

# Recursively prune every empty directory from the staged package
while [ -n "$(find "$STAGE" -type d -empty)" ]; do
  find "$STAGE" -type d -empty -delete
done

rm -f "$OUT"
( cd "$STAGE" && zip -r -X "$OUT" . -x '*.DS_Store' >/dev/null )

echo "Successfully built package: $OUT"
echo "---- top-level contents ----"
unzip -Z1 "$OUT" | awk -F/ '{if (NF<=2) print}' | sort -u
echo "---- sanity checks ----"
echo "empty dirs in zip: $(unzip -Z1 "$OUT" | grep -c '/$' || true)"
echo "symlinks in zip:   $(unzip -Z1 "$OUT" | grep -c '^l' || true)"
echo "nested zips:       $(unzip -Z1 "$OUT" | grep -ci '\.zip$' || true)"
