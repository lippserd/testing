#!/usr/bin/env bash
#
# Print a greeting.

set -euo pipefail

main() {
  local name="${1:-world}"

  printf 'Hello, %s!\n' "$name"
}

main "$@"
