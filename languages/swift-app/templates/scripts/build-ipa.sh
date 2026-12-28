#!/usr/bin/env bash
set -euo pipefail

output_dir=${1:?Usage: build-ipa.sh OUTPUT_DIR APP_NAME}
app_name=${2:?Usage: build-ipa.sh OUTPUT_DIR APP_NAME}
mkdir -p "$output_dir"
output_dir=$(cd "$output_dir" && pwd)

project=$(find . -maxdepth 2 -name '*.xcworkspace' -not -name project.xcworkspace -print -quit)
kind=workspace
if [[ -z "$project" ]]; then
  project=$(find . -maxdepth 2 -name '*.xcodeproj' -print -quit)
  kind=project
fi
if [[ -z "$project" ]]; then
  echo 'No .xcworkspace or .xcodeproj found within two levels.' >&2
  exit 1
fi
project="$(cd "$(dirname "$project")" && pwd)/$(basename "$project")"
scheme=$(basename "${project%.*}")
build_dir=$(mktemp -d)
trap 'rm -rf "$build_dir"' EXIT

version_setting=()
if [[ -n ${VERSION:-} ]]; then
  version_setting=("MARKETING_VERSION=$VERSION")
fi

xcodebuild archive "-$kind" "$project" -scheme "$scheme" \
  -configuration Release -destination 'generic/platform=iOS' \
  -archivePath "$build_dir/$app_name.xcarchive" -derivedDataPath "$build_dir/DerivedData" \
  -clonedSourcePackagesDirPath "$build_dir/SourcePackages" -packageCachePath "$build_dir/PackageCache" \
  -skipPackagePluginValidation -skipMacroValidation \
  ${version_setting[@]+"${version_setting[@]}"} \
  CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO

apps=("$build_dir/$app_name.xcarchive/Products/Applications/"*.app)
if [[ ${#apps[@]} -ne 1 || ! -d ${apps[0]} ]]; then
  echo 'Expected exactly one app in the Xcode archive.' >&2
  exit 1
fi
mkdir "$build_dir/Payload"
ditto "${apps[0]}" "$build_dir/Payload/${apps[0]##*/}"
ditto -c -k --keepParent "$build_dir/Payload" "$build_dir/$app_name.ipa"
mv -f "$build_dir/$app_name.ipa" "$output_dir/$app_name.ipa"
