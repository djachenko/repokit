#!/usr/bin/env bash
set -euo pipefail

tag=${1:?Missing release tag}
base_sha=${2:?Missing base SHA}
settings=$(python3 scripts/update_version.py "$tag")

git config user.name repokit
git config user.email repokit@djachenko
commit_date=$(git show -s --format=%cI HEAD)
git add -- "$settings"
GIT_AUTHOR_DATE="$commit_date" GIT_COMMITTER_DATE="$commit_date" \
  git commit -m "chore(version): $tag [skip ci]"
echo "sha=$(git rev-parse HEAD)" >> "$GITHUB_OUTPUT"
git bundle create "$RUNNER_TEMP/release-commit.bundle" HEAD "^$base_sha"
