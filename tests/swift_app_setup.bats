#!/usr/bin/env bats

# languages/swift-app/06_language_setup.sh, run with bash — the way the
# orchestrator runs it — against a real repository and the real repokore.

load helpers

setup() {
  setup_repokit_env
  export LANGUAGE=swift-app
  setup_repo
}

steps() {
  local step
  for step in "$@"; do
    run_step "$step"
  done
}

swift_app_setup() {
  bash "$SCRIPT_DIR/languages/swift-app/06_language_setup.sh"
}

# An app in a subfolder, the way photochem lies: a workspace over the project
# and a local package, one test plan covering the tests of both.
make_app() {
  mkdir -p App/App.xcworkspace App/App.xcodeproj App/AppTests App/Core/Tests/CoreTests
  printf 'MARKETING_VERSION = 0.0.0;\nCURRENT_PROJECT_VERSION = 1;\nMARKETING_VERSION = 0.0.0;\n' > App/App.xcodeproj/project.pbxproj
  cat > App/App.xctestplan << 'EOF'
{
  "testTargets" : [
    { "target" : { "containerPath" : "container:App.xcodeproj", "name" : "AppTests" } },
    { "target" : { "containerPath" : "container:Core", "name" : "CoreTests" } }
  ]
}
EOF
  touch App/AppTests/AppTests.swift App/Core/Tests/CoreTests/CoreTests.swift
  git add App
  git commit -qm "feat: app"
}

@test "first run writes the tooling next to the project and in every test folder" {
  make_app

  run swift_app_setup
  [ "$status" -eq 0 ]

  for file in App/.swiftlint_base.yml App/.swiftlint.yml App/AppTests/.swiftlint.yml \
    App/Core/Tests/CoreTests/.swiftlint.yml cog.toml AGENTS.md .gitignore \
    scripts/release.py scripts/update_version.py scripts/prepare-release.sh scripts/build-ipa.sh \
    scripts/build-release-ipa.sh scripts/validate_ipa.py scripts/altstore_metadata.py \
    scripts/publish_ipa.py scripts/parse-feed-repo.sh scripts/altstore-entitlements.json; do
    [ -f "$file" ]
    [ "$(last_author "$file")" = repokit@djachenko ]
  done
}

@test "AltStore repository parser passes owner and repository as separate outputs" {
  export GITHUB_OUTPUT="$BATS_TEST_TMPDIR/github-output"
  : > "$GITHUB_OUTPUT"

  run bash "$SCRIPT_DIR/languages/swift-app/templates/scripts/parse-feed-repo.sh" owner/custom-feed
  [ "$status" -eq 0 ]
  [ "$(cat "$GITHUB_OUTPUT")" = $'owner=owner\nrepository=custom-feed' ]

  run bash "$SCRIPT_DIR/languages/swift-app/templates/scripts/parse-feed-repo.sh" owner/a.b_feed
  [ "$status" -eq 0 ]
  [ "$(tail -2 "$GITHUB_OUTPUT")" = $'owner=owner\nrepository=a.b_feed' ]

  run bash "$SCRIPT_DIR/languages/swift-app/templates/scripts/parse-feed-repo.sh" owner/nested/repo
  [ "$status" -ne 0 ]
}

@test "swift app wrappers expose release IPA and manual AltStore build" {
  make_app

  steps 06_workflows.sh

  grep -q 'swift-app-ipa-release.yml@master' .github/workflows/release.yml
  grep -q 'workflow_dispatch:' .github/workflows/altstore.yml
  grep -q 'swift-app-ipa-build.yml@master' .github/workflows/altstore.yml
  grep -q 'app_name:.*RELEASE_IPA_NAME' .github/workflows/release.yml
}

@test "a re-run adds no commits" {
  make_app
  swift_app_setup
  before=$(commit_count)

  run swift_app_setup
  [ "$status" -eq 0 ]
  [ "$(commit_count)" -eq "$before" ]
}

@test "a project without a workspace is found the same way" {
  make_app
  rmdir App/App.xcworkspace

  run swift_app_setup
  [ "$status" -eq 0 ]
  [ -f App/.swiftlint_base.yml ]
}

# At the root, the project.xcworkspace Xcode keeps inside every .xcodeproj is
# within reach of the workspace search — and must not pass for one.
@test "a project at the root is found past its inner project.xcworkspace" {
  mkdir -p App.xcodeproj/project.xcworkspace

  run swift_app_setup
  [ "$status" -eq 0 ]
  [ -f .swiftlint_base.yml ]
}

@test "no project is an error" {
  run swift_app_setup
  [ "$status" -ne 0 ]
  output_has "found: none"
}

@test "two workspaces are an error, not a guess" {
  make_app
  mkdir Other.xcworkspace

  run swift_app_setup
  [ "$status" -ne 0 ]
  output_has "Other.xcworkspace"
}

@test "a test target without its folder is a note, and the run goes on" {
  make_app
  git rm -rq App/Core
  git commit -qm "chore: drop core"

  run swift_app_setup
  [ "$status" -eq 0 ]
  output_has "no folder named CoreTests"
  [ -f App/AppTests/.swiftlint.yml ]
}

# SwiftPM checks dependencies out with their own test plans, the way Yams
# lies in photochem — their targets are not the app's.
@test "a test plan in a SwiftPM checkout is not read" {
  make_app
  mkdir -p App/Core/.build/checkouts/Dep/DepTests
  echo '{ "testTargets" : [ { "target" : { "name" : "DepTests" } } ] }' > App/Core/.build/checkouts/Dep/Dep.xctestplan

  run swift_app_setup
  [ "$status" -eq 0 ]
  [ "$(grep -c 'DepTests' <<< "$output")" -eq 0 ]
}

# Unlike a package, an app commits its pinned dependencies.
@test "Package.resolved stays tracked, the build folders are ignored" {
  make_app
  swift_app_setup

  [ "$(grep -cx 'Package.resolved' .gitignore)" -eq 0 ]
  [ "$(grep -cx '.build/' .gitignore)" -eq 1 ]
}

# The hook as cog runs it: from cog.toml, with {{version}} filled in. Run
# here directly — the bats job has no cog — so this checks the command, not
# cog's handling of it.
@test "the bump hook writes the version to every MARKETING_VERSION and nothing else" {
  make_app
  swift_app_setup
  hook=$(grep -o '"find .*"' cog.toml)
  hook=${hook:1:${#hook}-2}

  eval "${hook//\{\{version\}\}/1.2.3}"

  [ "$(grep -c 'MARKETING_VERSION = 1.2.3;' App/App.xcodeproj/project.pbxproj)" -eq 2 ]
  grep -qx 'CURRENT_PROJECT_VERSION = 1;' App/App.xcodeproj/project.pbxproj
}

@test "version updater supports one Version.xcconfig and increments an optional build number" {
  make_app
  mkdir -p App/App.xcodeproj
  printf 'MARKETING_VERSION = 0.1.0\nCURRENT_PROJECT_VERSION = 7\n' > App/Version.xcconfig

  run python3 "$SCRIPT_DIR/languages/swift-app/templates/scripts/update_version.py" 1.2.3
  [ "$status" -eq 0 ]
  [ "$(cat App/Version.xcconfig)" = $'MARKETING_VERSION = 1.2.3\nCURRENT_PROJECT_VERSION = 8' ]
}

@test "version updater supports project settings with repeated build configurations" {
  make_app
  printf 'CURRENT_PROJECT_VERSION = 1;\n' >> App/App.xcodeproj/project.pbxproj

  run python3 "$SCRIPT_DIR/languages/swift-app/templates/scripts/update_version.py" 1.2.3
  [ "$status" -eq 0 ]
  [ "$(grep -c 'MARKETING_VERSION = 1.2.3;' App/App.xcodeproj/project.pbxproj)" -eq 2 ]
  [ "$(grep -c 'CURRENT_PROJECT_VERSION = 2;' App/App.xcodeproj/project.pbxproj)" -eq 2 ]
}

@test "version updater rejects ambiguous project settings" {
  make_app
  mkdir Other.xcodeproj
  echo 'MARKETING_VERSION = 0.1.0;' > Other.xcodeproj/project.pbxproj

  run python3 "$SCRIPT_DIR/languages/swift-app/templates/scripts/update_version.py" 1.2.3
  [ "$status" -ne 0 ]
  output_has "Expected one project.pbxproj, found 2"
}
