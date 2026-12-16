#!/usr/bin/env bash
# 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.
# Runs every lab's verification script in order and lists the ones that failed.
# Run it from anywhere: the script moves to the repository root first, because
# the lab scripts use repository-root-relative paths.
set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# The lab scripts expect to run from the repository root.
REPO_ROOT="$(git -C "${SCRIPT_DIR}" rev-parse --show-toplevel 2>/dev/null || true)"
if [ -z "${REPO_ROOT}" ]; then
  REPO_ROOT="$(cd "${SCRIPT_DIR}/../.." && pwd)"
fi
cd "${REPO_ROOT}" || { echo "cannot enter the repository root: ${REPO_ROOT}" >&2; exit 1; }

failed=0
declare -a results

for lab in "${SCRIPT_DIR}"/[0-9][0-9]-*/; do
  name="$(basename "$lab")"
  script="${lab}verify.sh"
  [ -f "$script" ] || continue

  printf '\n=== %s ===\n' "$name"
  if bash "$script"; then
    results+=("PASS  ${name}")
  else
    results+=("FAIL  ${name}")
    failed=$((failed + 1))
  fi
done

printf '\n==================== SUMMARY ====================\n'
for line in ${results[@]+"${results[@]}"}; do printf '%s\n' "$line"; done
printf '\n%s lab(s) failing\n' "$failed"
[ "$failed" -eq 0 ]
