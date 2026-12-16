#!/usr/bin/env bash
# 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.
# Verifies that every file under docs/ carries a provenance footer naming a
# real lab. Exits non-zero if any file is missing one.
set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/../.." && pwd)"
DOCS_DIR="${REPO_ROOT}/docs"
LABS_DIR="${REPO_ROOT}/curriculum/labs"

fail=0
checked=0

while IFS= read -r file; do
  checked=$((checked + 1))
  # -m1 takes the FIRST matching footer only. A document may also show the
  # footer as an example; matching several lines would splice several lab
  # numbers into one and make the lab lookup below meaningless.
  if ! footer="$(grep -m1 -E '^<!-- produced-by: Lab [0-9]{2} — [a-z0-9-]+ -->$' "$file")"; then
    printf 'MISSING FOOTER  %s\n' "${file#"${REPO_ROOT}/"}"
    fail=$((fail + 1))
    continue
  fi
  lab_num="$(printf '%s' "$footer" | sed -n -E 's/^<!-- produced-by: Lab ([0-9]{2}) .*/\1/p' | head -n 1)"
  # The labs directory does not exist until Phase 4; skip the existence check
  # until then rather than failing the whole check on an empty tree.
  if [ -d "$LABS_DIR" ]; then
    if ! ls -d "${LABS_DIR}/${lab_num}-"* >/dev/null 2>&1; then
      printf 'UNKNOWN LAB     %s (references Lab %s)\n' "${file#"${REPO_ROOT}/"}" "$lab_num"
      fail=$((fail + 1))
      continue
    fi
  fi
done < <(find "$DOCS_DIR" -type f -name '*.md' | sort)

printf '\nchecked %d file(s), %d problem(s)\n' "$checked" "$fail"
[[ $fail -eq 0 ]]
