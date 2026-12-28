#!/usr/bin/env bats

load helpers

setup() {
  setup_repokit_env
  setup_repo
  echo tester > "$GH_RESPONSE_DIR/api"
  git config --global --add repokit.allowedEmail repokit@djachenko
}

@test "help lists swift and app" {
  run "$REPOKIT_ROOT/repokit" --help
  [ "$status" -eq 0 ]
  output_has "swift"
  output_has "--app"
}

@test "app rejects a different language before calling gh" {
  run "$REPOKIT_ROOT/repokit" --language python --app
  [ "$status" -ne 0 ]
  output_has "--app requires"
  [ ! -e "$GH_CALLS_LOG" ]
}

@test "app rejects a partial project before calling gh" {
  touch Package.swift
  run "$REPOKIT_ROOT/repokit" --language swift --app
  [ "$status" -ne 0 ]
  output_has "requires both"
  [ ! -e "$GH_CALLS_LOG" ]
}

@test "swift app installs test lint and updates only its version file" {
  export LANGUAGE=swift-app CONFIG_LANGUAGE=swift
  mkdir -p App/App.xcodeproj PhotochemModule/Sources PhotochemModule/Tests Other
  touch Package.swift
  printf 'MARKETING_VERSION = 0.1.0\n' > App/Version.xcconfig
  printf 'MARKETING_VERSION = keep\n' > Other/Version.xcconfig
  git add Package.swift App/Version.xcconfig Other/Version.xcconfig
  git commit -qm 'feat: add package'

  run bash "$SCRIPT_DIR/languages/swift-app/06_language_setup.sh"
  [ "$status" -eq 0 ]
  [ -f PhotochemModule/Tests/.swiftlint.yml ]
  [ ! -f PhotochemModule/.swiftlint_base.yml ]
  hook=$(python3 -c 'import json; print(json.loads(open("cog.toml").read().splitlines()[3].strip().rstrip(",")))')
  eval "${hook//\{\{version\}\}/1.2.3}"
  grep -qx 'MARKETING_VERSION = 1.2.3' App/Version.xcconfig
  grep -qx 'MARKETING_VERSION = keep' Other/Version.xcconfig
}

@test "swift package is created once and survives a rerun from master" {
  run "$REPOKIT_ROOT/repokit" --language swift
  [ "$status" -eq 0 ]
  [ -f Package.swift ]
  [ "$("$REPOKORE" config get language)" = swift ]
  [ "$("$REPOKORE" config get app)" = false ]
  before=$(git rev-parse HEAD)
  git checkout -q master
  run "$REPOKIT_ROOT/repokit"
  [ "$status" -eq 0 ]
  [ "$(git rev-parse HEAD)" = "$before" ]
  [ -f Package.swift ]
  [ -z "$(git status --porcelain)" ]
}

@test "swift app is created once and survives a rerun from master" {
  run "$REPOKIT_ROOT/repokit" --language swift --app
  [ "$status" -eq 0 ]
  [ -f Package.swift ]
  [ -d DemoApp/DemoApp.xcodeproj ]
  [ "$("$REPOKORE" config get language)" = swift ]
  [ "$("$REPOKORE" config get app)" = true ]
  before=$(git rev-parse HEAD)
  git checkout -q master
  run "$REPOKIT_ROOT/repokit"
  [ "$status" -eq 0 ]
  [ "$(git rev-parse HEAD)" = "$before" ]
  [ -f Package.swift ]
  [ -z "$(git status --porcelain)" ]
}

@test "package scaffold refuses collisions and staged changes" {
  mkdir Sources
  run bash "$SCRIPT_DIR/languages/swift-package/scaffold/create.sh"
  [ "$status" -ne 0 ]
  [ ! -e Package.swift ]
  rmdir Sources
  touch unrelated
  git add unrelated
  run bash "$SCRIPT_DIR/languages/swift-package/scaffold/create.sh"
  [ "$status" -ne 0 ]
  [ ! -e Package.swift ]
  [ "$(git diff --cached --name-only)" = unrelated ]
}

@test "package scaffold sorts imports for names after XCTest" {
  export REPO=zulu
  run bash "$SCRIPT_DIR/languages/swift-package/scaffold/create.sh"
  [ "$status" -eq 0 ]
  [ "$(head -n 1 Tests/ZuluTests/ZuluTests.swift)" = 'import XCTest' ]
}
