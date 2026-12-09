#!/usr/bin/env bash
# Runs every tests/*_test.sh and fails if any of them fails.
set -euo pipefail

cd "$(dirname "$0")/.."
failed=0
for test_file in tests/*_test.sh; do
  echo "== $test_file"
  bash "$test_file" || failed=1
done
if [ "$failed" -ne 0 ]; then
  echo "TESTS FAILED"
  exit 1
fi
echo "All tests passed."
