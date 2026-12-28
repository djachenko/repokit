#!/usr/bin/env bash
set -euo pipefail

: "${REPO:?REPO is required}"
: "${SCRIPT_DIR:?SCRIPT_DIR is required}"
templates="$SCRIPT_DIR/languages/swift-app/scaffold/templates"
# shellcheck source=languages/swift-package/scaffold/common.sh
source "$SCRIPT_DIR/languages/swift-package/scaffold/common.sh"
name=$(swift_project_name "$REPO")

app="${name}App"
if [[ "$name" == *App ]]; then
  app="$name"
fi

paths=("Package.swift" "${name}Module" "$app" "${name}.xcworkspace")
for path in "${paths[@]}"; do
  if [[ -e "$path" || -L "$path" ]]; then
    printf 'Cannot scaffold: %s already exists\n' "$path" >&2
    exit 1
  fi
done

if ! git diff --cached --quiet; then
  printf 'Cannot scaffold: the git index contains staged changes\n' >&2
  exit 1
fi

mkdir -p "${name}Module/Sources" "${name}Module/Tests" "${app}/${app}.xcodeproj" "${app}/Configurations" "${name}.xcworkspace/xcshareddata/xcschemes"
render() {
  sed -e "s/__NAME__/$name/g" -e "s/__APP__/$app/g" "$templates/$1" > "$2"
}
render Package.swift Package.swift
render Module.swift "${name}Module/Sources/${name}Module.swift"
render Tests.swift "${name}Module/Tests/${name}ModuleTests.swift"
render App.swift "${app}/${app}.swift"
sort_imports "${name}Module/Tests/${name}ModuleTests.swift"
sort_imports "${app}/${app}.swift"
render Version.xcconfig "${app}/Version.xcconfig"
for config in Common Debug Release App; do
  render "$config.xcconfig" "${app}/Configurations/$config.xcconfig"
done
render project.pbxproj "${app}/${app}.xcodeproj/project.pbxproj"
render workspace.xml "${name}.xcworkspace/contents.xcworkspacedata"
render scheme.xml "${name}.xcworkspace/xcshareddata/xcschemes/${name}.xcscheme"
git add -- "${paths[@]}"
repokit_commit "scaffold swift app"
