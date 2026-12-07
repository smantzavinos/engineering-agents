#!/usr/bin/env bash
# @pattern verification/shell-spec
# Verify tools/model-check.mjs: the model-to-code and approved-versus-shipped checks.
# The cases that run the diagram tool are skipped when `docent` is not on PATH, or is a version
# without the `profile` command. The git submodule cases are skipped when it does not look inside
# submodules.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../lib/common.sh
source "$SCRIPT_DIR/../lib/common.sh"

require_commands node git >/dev/null

REPO_ROOT="$(repo_root)"

if output="$(node --test "$REPO_ROOT/tools/model-check.test.mjs" 2>&1)"; then
  printf '  PASS: model-check tests (%s)\n' "$(printf '%s\n' "$output" | grep -E '^# pass ' | tr -d '#' | xargs)"
  if printf '%s\n' "$output" | grep -Eq '^# skipped [1-9]|# SKIP '; then
    printf '  NOTE: cases against a real repository were skipped (docent is not on PATH, or is a version without `profile` or without git submodule support)\n'
  fi
else
  printf '%s\n' "$output" | grep -E '^\s*not ok|^# (pass|fail)' >&2 || true
  printf '  FAIL: model-check tests\n' >&2
  exit 1
fi
