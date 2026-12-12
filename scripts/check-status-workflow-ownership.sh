#!/usr/bin/env bash
set -euo pipefail

workflows=.github/workflows

for filename in {setup,site,update-template}.{yml,yaml}; do
  if [[ -e "$workflows/$filename" ]]; then
    printf 'Reserved Upptime workflow returned: %s\n' "$workflows/$filename" >&2
    exit 1
  fi
done

grep_status=0
grep -RnEi --include='*.yaml' --include='*.yml' \
  'peaceiris/actions-gh-pages|command:[[:space:]]*.*update-template' \
  "$workflows" || grep_status=$?

case "$grep_status" in
  0)
    echo 'Upptime template rewrites and legacy branch publishing must stay disabled.' >&2
    exit 1
    ;;
  1) ;;
  *) exit "$grep_status" ;;
esac
