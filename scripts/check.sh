#!/usr/bin/env bash
set -uo pipefail
cd "$(dirname "$0")/.."
fail=0

echo "== contracts: build + test"
forge build && forge test || fail=1

echo "== dashboard: lint + production build"
(cd web && bun run lint && bun run build) || fail=1

echo "== secrets: files that look like they contain keys"
if git grep --untracked -lIE "PRIVATE_KEY=0x[0-9a-fA-F]{64}|alch_[A-Za-z0-9_-]{15,}|apikey=[A-Za-z0-9_]{12,}" -- . ; then
  echo "SECRET-LIKE TEXT FOUND in the files listed above"; fail=1
fi

if [ "$fail" = 0 ]; then echo "ALL CHECKS PASSED ✓"; else echo "SOME CHECKS FAILED ✗"; exit 1; fi
