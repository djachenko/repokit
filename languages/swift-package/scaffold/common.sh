#!/bin/bash

swift_project_name() {
  local name
  name=$(printf '%s' "$1" | awk 'BEGIN { FS="[^a-zA-Z0-9]+" } { for (i=1; i<=NF; i++) if (length($i)) printf "%s%s", toupper(substr($i,1,1)), substr($i,2) }')
  if [[ ! "$name" =~ ^[A-Za-z] ]]; then
    name="App${name}"
  fi
  printf '%s\n' "$name"
}

sort_imports() {
  local file="$1"
  local imports rest
  imports=$(head -n 2 "$file" | LC_ALL=C sort -f)
  rest=$(tail -n +3 "$file")
  printf '%s\n%s\n' "$imports" "$rest" > "$file"
}
