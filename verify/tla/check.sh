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
  AdapterInstallUninstall
)

check() {
  local spec="$1" expected="$2" out
  shift 2
  out="$("$BIN" "$DIR/$spec.tla" --cfg "$DIR/$spec.cfg" -json "$@")" || true
  python3 -c '
import json
import sys

spec, expected = sys.argv[1:]
raw = sys.stdin.read()
try:
    result = json.loads(raw)
    status = result["status"]
    distinct = result["distinct"]
    generated = result["generated"]
    if (status != expected or type(distinct) is not int or distinct <= 0
            or type(generated) is not int
            or (expected == "invariant" and result.get("name") != "SanityViolated")):
        raise ValueError("unexpected model-check result")
except (ValueError, TypeError, KeyError) as exc:
    sys.exit(f"FAIL: {spec} (expected {expected}): {exc}\n{raw}")
label = status if expected == "ok" else f"{status} ({result['"'"'name'"'"']})"
print(f"{spec}: {label}, distinct={distinct}, generated={generated}")
' "$spec" "$expected" <<< "$out"
}

for spec in "${SPECS[@]}"; do
  check "$spec" ok
  check "$spec" invariant --invariant SanityViolated
done

echo "All TLA+ modules checked."
