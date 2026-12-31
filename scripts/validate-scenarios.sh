#!/usr/bin/env bash
# Validate the scenario catalog before publishing it as an OCI artifact.
set -euo pipefail
dir="${1:-scenarios}"
count=0
fail=0
for d in "$dir"/*/; do
  id="$(basename "$d")"
  for f in scenario.yaml instructions.md setup.yaml; do
    if [[ ! -s "$d/$f" ]]; then
      echo "ERROR: $id is missing $f"
      fail=1
    fi
  done
  if [[ -s "$d/scenario.yaml" ]]; then
    if ! grep -Eq "^id:[[:space:]]*\"?${id}\"?[[:space:]]*$" "$d/scenario.yaml"; then
      echo "ERROR: $id/scenario.yaml does not declare id: $id"
      fail=1
    fi
    if ! grep -Eq '^title:' "$d/scenario.yaml"; then
      echo "ERROR: $id/scenario.yaml has no title"
      fail=1
    fi
    python3 -c 'import sys, yaml; yaml.safe_load(open(sys.argv[1]))' "$d/scenario.yaml" || { echo "ERROR: $id/scenario.yaml is not valid YAML"; fail=1; }
  fi
  if [[ -s "$d/setup.yaml" ]]; then
    python3 -c 'import sys, yaml; list(yaml.safe_load_all(open(sys.argv[1])))' "$d/setup.yaml" || { echo "ERROR: $id/setup.yaml is not valid YAML"; fail=1; }
  fi
  count=$((count + 1))
done
echo "checked $count scenarios"
exit $fail
