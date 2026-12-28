#!/usr/bin/env bats

load helpers

setup() {
  setup_repokit_env
  setup_repo
  script_dir="$SCRIPT_DIR/languages/swift-app/templates/scripts"
  mkdir -p scripts
  cp "$SCRIPT_DIR/languages/swift-app/templates/scripts/"* scripts/
  fake_bin="$BATS_TEST_TMPDIR/fake-bin"
  mkdir -p "$fake_bin" Demo.xcworkspace

  cat > "$fake_bin/xcodebuild" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
archive=
version=0.1.0
while [[ $# -gt 0 ]]; do
  case "$1" in
    -archivePath) archive=$2; shift 2 ;;
    MARKETING_VERSION=*) version=${1#*=}; shift ;;
    *) shift ;;
  esac
done
mkdir -p "$archive/Products/Applications/Demo.app"
python3 - "$archive/Products/Applications/Demo.app/Info.plist" "$version" <<'PY'
import plistlib, sys
with open(sys.argv[1], "wb") as file:
    plistlib.dump({
        "CFBundleIdentifier": "example.demo",
        "CFBundleShortVersionString": sys.argv[2],
        "CFBundleVersion": "4",
        "MinimumOSVersion": "17.0",
        "CFBundleSupportedPlatforms": ["iPhoneOS"],
        "NSCameraUsageDescription": "Take a photo",
    }, file)
PY
EOF

  cat > "$fake_bin/ditto" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
if [[ "$1" == -c ]]; then
  source=$4
  destination=$5
  (cd "$(dirname "$source")" && zip -qr "$destination" "$(basename "$source")")
else
  cp -R "$1" "$2"
fi
EOF
  chmod +x "$fake_bin/xcodebuild" "$fake_bin/ditto"
  export PATH="$fake_bin:$PATH"
}

@test "build-release-ipa produces and validates an IPA and AltStore metadata" {
  export IPA_NAME=Demo
  export VERSION=0.1.0

  run bash scripts/build-release-ipa.sh "$BATS_TEST_TMPDIR/out" 0.1.0
  [ "$status" -eq 0 ]
  [ -s "$BATS_TEST_TMPDIR/out/Demo.ipa" ]
  [ -s "$BATS_TEST_TMPDIR/out/altstore.json" ]
  python3 - "$BATS_TEST_TMPDIR/out/altstore.json" <<'PY'
import json, sys
data = json.load(open(sys.argv[1], encoding="utf-8"))
assert data["bundleIdentifier"] == "example.demo"
assert data["buildVersion"] == "4"
assert data["minOSVersion"] == "17.0"
assert data["appPermissions"]["entitlements"] == []
assert data["appPermissions"]["privacy"]["NSCameraUsageDescription"] == "Take a photo"
PY
}

@test "IPA validation rejects a mismatched release version" {
  app="$BATS_TEST_TMPDIR/Payload/Demo.app"
  mkdir -p "$app"
  python3 - "$app/Info.plist" <<'PY'
import plistlib, sys
with open(sys.argv[1], "wb") as file:
    plistlib.dump({"CFBundleShortVersionString": "0.1.0", "CFBundleSupportedPlatforms": ["iPhoneOS"]}, file)
PY
  (cd "$BATS_TEST_TMPDIR" && zip -qr bad.ipa Payload)

  run python3 "$script_dir/validate_ipa.py" "$BATS_TEST_TMPDIR/bad.ipa" 0.2.0
  [ "$status" -ne 0 ]
  output_has "App version does not match 0.2.0"
}
