#!/usr/bin/env bats

setup() {
  export SCRIPT_DIR="$(cd "$BATS_TEST_DIRNAME/.." && pwd)"
  export REPO="my-cool-app"
  repo="$BATS_TEST_TMPDIR/client"
  mkdir -p "$repo"
  cd "$repo"
  git init -q
  repokit_commit() { :; }
  export -f repokit_commit
}

@test "creates a Swift package and app with normalized names" {
  run bash "$SCRIPT_DIR/languages/swift-app/scaffold/create.sh"
  [ "$status" -eq 0 ]
  [ -f Package.swift ]
  [ -f MyCoolAppModule/Sources/MyCoolAppModule.swift ]
  [ -f MyCoolAppModule/Tests/MyCoolAppModuleTests.swift ]
  [ -f MyCoolApp/MyCoolApp.xcodeproj/project.pbxproj ]
  [ -f MyCoolApp/Configurations/Debug.xcconfig ]
  [ -f MyCoolApp.xcworkspace/xcshareddata/xcschemes/MyCoolApp.xcscheme ]
  git diff --cached --name-only | grep -q '^Package.swift$'
}

@test "refuses partial collisions without writing other files" {
  mkdir MyCoolAppModule
  printf 'keep\n' > MyCoolAppModule/existing
  run bash "$SCRIPT_DIR/languages/swift-app/scaffold/create.sh"
  [ "$status" -ne 0 ]
  [ ! -e Package.swift ]
  [ "$(cat MyCoolAppModule/existing)" = keep ]
}

@test "prefixes names starting with a digit" {
  export REPO=123-example
  run bash "$SCRIPT_DIR/languages/swift-app/scaffold/create.sh"
  [ "$status" -eq 0 ]
  [ -f App123ExampleApp/App123ExampleApp.xcodeproj/project.pbxproj ]
}

@test "refuses to commit unrelated staged changes" {
  printf 'keep\n' > existing
  git add existing
  run bash "$SCRIPT_DIR/languages/swift-app/scaffold/create.sh"
  [ "$status" -ne 0 ]
  [ ! -e Package.swift ]
  [ "$(git diff --cached --name-only)" = existing ]
}
