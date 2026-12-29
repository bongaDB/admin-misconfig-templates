#!/usr/bin/env bash
#
# Validate every template in this collection against the Nuclei engine schema.
# Requires nuclei v3 in PATH (https://github.com/projectdiscovery/nuclei).
#
# Usage:  ./validate.sh
#
set -u

ROOT="$(cd "$(dirname "$0")" && pwd)"

if ! command -v nuclei >/dev/null 2>&1; then
  echo "ERROR: nuclei not found in PATH."
  echo "Install it: go install github.com/projectdiscovery/nuclei/v3/cmd/nuclei@latest"
  exit 1
fi

echo "nuclei version:"
nuclei -version 2>&1 | head -2
echo

fail=0
pass=0

# Find every YAML template, skip this script and non-template files.
while IFS= read -r tpl; do
  if nuclei -validate -t "$tpl" >/tmp/nuclei_val.out 2>&1; then
    echo "  OK    $tpl"
    pass=$((pass + 1))
  else
    echo "  FAIL  $tpl"
    sed 's/^/        /' /tmp/nuclei_val.out
    fail=$((fail + 1))
  fi
done < <(find "$ROOT" -type f \( -name '*.yaml' -o -name '*.yml' \) | sort)

echo
echo "-------------------------------------------"
echo "passed: $pass   failed: $fail"
[ "$fail" -eq 0 ] && echo "All templates valid." || echo "Some templates failed validation."
exit "$fail"
