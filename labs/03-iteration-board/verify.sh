#!/usr/bin/env bash
# 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.
set -uo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/../../scripts/verify-harness.sh"
source "${SCRIPT_DIR}/../../scripts/env.sh" || exit 1

api() { gh api "$@" 2>/dev/null; }

projects_json="$(gh project list --owner "$ORG" --format json 2>/dev/null || echo '{"projects":[]}')"

proj_num="$(printf '%s' "$projects_json" | jq -r '.projects[]? | select(.title | startswith("Northwind")) | .number' | head -1)"

if [ -z "$proj_num" ]; then
  bad "a project titled 'Northwind ...' exists" "one project" "(none found)"
  finish "Lab 03"
  exit 1
fi
ok "a project titled 'Northwind ...' exists (number ${proj_num})"

fields_json="$(gh project field-list "$proj_num" --owner "$ORG" --format json 2>/dev/null || echo '{"fields":[]}')"

for fld in Status Iteration Estimate; do
  found="$(printf '%s' "$fields_json" | jq -r --arg f "$fld" '.fields[]? | select(.name == $f) | .name' | head -1)"
  check "field '${fld}' exists" "$fld" "${found:-none}"
done

# The Iteration field must really be an iteration field, and Estimate a number
# field — match on the type as well as the name, so a field with the right
# name and the wrong type cannot pass.
iteration_field="$(printf '%s' "$fields_json" | jq -r '.fields[]? | select(.name == "Iteration" and ((.type // "") | test("iteration"; "i"))) | .name' | head -1)"
check "field 'Iteration' is an iteration field" "Iteration" "${iteration_field:-none}"

# `gh project field-list --format json` reports every scalar field —
# text, number and date alike — as "ProjectV2Field" and does not expose
# dataType, so the Estimate type check goes through GraphQL instead.
estimate_field="$(api graphql -f query='
  query($org:String!,$num:Int!){
    organization(login:$org){ projectV2(number:$num){ field(name:"Estimate"){ ... on ProjectV2Field { name dataType } } } }
  }' -f org="$ORG" -F num="$proj_num" --jq '.data.organization.projectV2.field | select(.dataType == "NUMBER") | .name' 2>/dev/null | head -1)"
check "field 'Estimate' is a number field" "Estimate" "${estimate_field:-none}"

# The single-select field carries the four options: either the built-in
# "Status" field, edited in the web UI, or a distinctly-named field such as
# "Stage" created with --single-select-options.
status_options="$(printf '%s' "$fields_json" | jq -r '[.fields[]? | select(((.type // "") | test("single.?select"; "i"))) | select(.name == "Status" or .name == "Stage") | (.options // .singleSelectOptions // [])[]?.name] | unique | sort | join(",")')"
for opt in "Done" "In Progress" "In Review" "Todo"; do
  case ",${status_options}," in
    *",${opt},"*) ok "the status field has the option '${opt}'" ;;
    *)             bad "the status field has the option '${opt}'" "${opt}" "${status_options:-none}" ;;
  esac
done

items="$(gh project item-list "$proj_num" --owner "$ORG" --format json 2>/dev/null || echo '{"items":[]}')"
item_count="$(printf '%s' "$items" | jq -r '.items | length')"
if [ "${item_count:-0}" -ge 1 ]; then
  ok "the board has at least one item"
else
  bad "the board has at least one item" ">= 1" "${item_count:-0}"
fi

# The board's own automation must have moved a card: GitHub enables the
# built-in "Item closed" workflow when a project is created, and it sets the
# built-in Status field to Done when an issue in the project is closed. The
# JSON key is the field name in camelCase, so "Status" becomes "status".
done_cards="$(printf '%s' "$items" | jq -r '[.items[]? | select(((.status // "") | ascii_downcase) == "done")] | length')"
if [ "${done_cards:-0}" -ge 1 ]; then
  ok "a card was moved to Done by the board's automation"
else
  bad "a card was moved to Done by the board's automation" ">= 1 card with Status = Done" "${done_cards:-0}"
fi

finish "Lab 03"
