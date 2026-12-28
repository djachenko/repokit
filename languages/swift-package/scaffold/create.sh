#!/bin/bash

set -euo pipefail

: "${REPO:?REPO is required}"
: "${SCRIPT_DIR:?SCRIPT_DIR is required}"
# shellcheck source=languages/swift-package/scaffold/common.sh
source "$SCRIPT_DIR/languages/swift-package/scaffold/common.sh"

name=$(swift_project_name "$REPO")
templates="$SCRIPT_DIR/languages/swift-package/scaffold"
for path in Package.swift Sources Tests; do
  if [[ -e "$path" || -L "$path" ]]; then
    printf 'Cannot scaffold: %s already exists\n' "$path" >&2
    exit 1
  fi
done

if ! git diff --cached --quiet; then
  printf 'Cannot scaffold: the git index contains staged changes\n' >&2
  exit 1
fi

mkdir -p "Sources/$name" "Tests/${name}Tests"
sed "s/__NAME__/$name/g" "$templates/Package.swift" > Package.swift
sed "s/__NAME__/$name/g" "$templates/Library.swift" > "Sources/$name/$name.swift"
sed "s/__NAME__/$name/g" "$templates/Tests.swift" > "Tests/${name}Tests/${name}Tests.swift"
sort_imports "Tests/${name}Tests/${name}Tests.swift"
git add -- Package.swift Sources Tests
repokit_commit "create Swift package"
