#!/usr/bin/env bash
set -euo pipefail

output_dir=${1:?Missing output directory}
version=${2:?Missing release version}
app_name=${IPA_NAME:?IPA_NAME is required}
VERSION="$version" bash scripts/build-ipa.sh "$output_dir" "$app_name"
python3 scripts/validate_ipa.py "$output_dir/$app_name.ipa" "$version"
python3 scripts/altstore_metadata.py "$output_dir/$app_name.ipa" "$output_dir/altstore.json" \
  --entitlements scripts/altstore-entitlements.json
