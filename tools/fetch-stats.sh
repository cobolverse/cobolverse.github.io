#!/usr/bin/env bash
# fetch-stats.sh: ask GitHub for each project's numbers and write build/stats.dat,
# one line per project in data/projects.dat order, for src/cobolverse.cbl to read:
#   repo|stars|commits|last push (YYYY-MM-DD)|language|CI (success, failure or none)|source KB|pages (Y or N)
# Needs `gh` with a token (GH_TOKEN in Actions). Offline? OFFLINE=1 writes zeros.
set -euo pipefail
mkdir -p build
out=build/stats.dat
: > "$out.tmp"
grep -v '^\*' data/projects.dat | cut -d'|' -f1,2 | while IFS='|' read -r repo owner; do
  if [ -n "${OFFLINE:-}" ]; then
    echo "$repo|0|0|0000-00-00|COBOL|none|0|Y" >> "$out.tmp"; continue
  fi
  meta=$(gh api "repos/$owner/$repo" \
         --jq '[.stargazers_count, .pushed_at[0:10], (.language // "NONE"), .default_branch, (if .has_pages then "Y" else "N" end)] | @tsv')
  IFS=$'\t' read -r stars pushed lang branch pages <<< "$meta"
  # The commit count is the page number of the last page, one commit per page.
  last=$(gh api -i "repos/$owner/$repo/commits?sha=$branch&per_page=1" 2>/dev/null \
         | sed -n 's/^[Ll]ink:.*page=\([0-9]*\)>; rel="last".*/\1/p')
  commits=${last:-1}
  ci=$(gh api "repos/$owner/$repo/actions/runs?branch=$branch&status=completed&per_page=1" \
         --jq '.workflow_runs[0].conclusion // "none"' 2>/dev/null || echo none)
  kb=$(gh api "repos/$owner/$repo/languages" --jq '[.[]] | add // 0 | . / 1024 | floor')
  echo "$repo|$stars|$commits|$pushed|$lang|$ci|$kb|$pages" >> "$out.tmp"
done
mv "$out.tmp" "$out"
cat "$out"
