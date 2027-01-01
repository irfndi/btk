#!/usr/bin/env bash
# Model-check every BTK TLA+ module with tla-blood.
# Usage: verify/tla/check.sh /path/to/tla-blood
set -euo pipefail

BIN="${1:-./tla-blood}"
DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

if [ ! -x "$BIN" ]; then
  echo "tla-blood binary not found or not executable: $BIN" >&2
  exit 1
fi

SPECS=(
  ProxyCacheStateMachine
  LedgerCrashRecovery
  ReportAtMostOnce
  StoreConcurrency
)

for spec in "${SPECS[@]}"; do
  echo "=== $spec"
  out="$("$BIN" "$DIR/$spec.tla" --cfg "$DIR/$spec.cfg" 2>&1)" || {
    echo "$out" >&2
    echo "FAIL: $spec invariant violation (or error)" >&2
    exit 1
  }
  echo "$out"
  echo "$out" | grep -q "No error has been found." || {
    echo "FAIL: $spec did not report a clean proof" >&2
    exit 1
  }
done

# Negative checks: each module has a deliberately-too-strong invariant that the
# checker must find violated. This proves the model actually explores states and
# the safety invariants above are not vacuously true.
for spec in "${SPECS[@]}"; do
  echo "=== $spec negative check"
  set +e
  out="$("$BIN" "$DIR/$spec.tla" --cfg "$DIR/$spec.cfg" --invariant SanityViolated 2>&1)"
  code=$?
  set -e
  echo "$out"
  if [ "$code" -ne 12 ]; then
    echo "FAIL: $spec expected exit 12 from SanityViolated, got $code" >&2
    exit 1
  fi
done

echo "All TLA+ modules checked."
