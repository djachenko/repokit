#!/usr/bin/env bash
set -euo pipefail

feed_repo=${1:?Missing owner/repository}
if [[ ! "$feed_repo" =~ ^[A-Za-z0-9][A-Za-z0-9-]*/[A-Za-z0-9][A-Za-z0-9_.-]*$ ]]; then
  echo 'Expected ALTSTORE_FEED_REPO in owner/repository form.' >&2
  exit 1
fi

printf 'owner=%s\nrepository=%s\n' "${feed_repo%%/*}" "${feed_repo#*/}" >> "$GITHUB_OUTPUT"
