#!/usr/bin/env bash
# repo-metadata.sh: give every cobolverse repository the same About box as the site.
#   description  = the description column of data/projects.dat (what the deck says)
#   homepage     = its own Pages site, else its world on cobolverse.github.io (#ourobol),
#                  else its card in the deck (#job-cobpkg)
#   topics       = cobol, cobolverse, then its line in data/topics.dat
# Prints the gh commands. Add --apply to run them (needs `gh auth login` as an org owner).
#   tools/repo-metadata.sh               # dry run, every repository
#   tools/repo-metadata.sh --apply cobls # just one
set -euo pipefail
cd "$(dirname "$0")/.."
apply=
if [ "${1:-}" = --apply ]; then apply=1; shift; fi
want=" $* "
SITE_DESC="Cobolverse: COBOL compilers, tools and worlds, most of them written in COBOL. The site is rendered by a COBOL program, and every world is drawn by COBOL running on your GPU."
worlds=$(sed -n 's/.*<section id="\([a-z0-9-]*\)" class="world">.*/\1/p' site/index.html.in)

run() {
  if [ -n "$apply" ]; then "$@" >/dev/null && echo "ok: $*" | cut -c1-110; else printf '%q ' "$@"; echo; fi
}

{ grep -v '^\*' data/projects.dat | awk -F'|' '$2 == "cobolverse" { print $1 "|" $6 }'
  echo "cobolverse.github.io|$SITE_DESC"; } |
while IFS='|' read -r repo desc; do
  [ "$want" = "  " ] || [[ "$want" == *" $repo "* ]] || continue
  if [ "$repo" = cobolverse.github.io ]; then home=https://cobolverse.github.io/
  elif [ "$(gh api "repos/cobolverse/$repo" --jq .has_pages)" = true ]; then home="https://cobolverse.github.io/$repo/"
  elif grep -qx "$repo" <<< "$worlds"; then home="https://cobolverse.github.io/#$repo"
  else home="https://cobolverse.github.io/#job-$repo"; fi
  topics=$(awk -F'|' -v r="$repo" '$1 == r { print $2 }' data/topics.dat)
  [ -n "$topics" ] || { echo "repo-metadata: $repo has no line in data/topics.dat. Add one." >&2; exit 1; }
  args=(-f 'names[]=cobol' -f 'names[]=cobolverse')
  IFS=, read -ra ts <<< "$topics"
  for t in "${ts[@]}"; do args+=(-f "names[]=$t"); done
  run gh api -X PATCH "repos/cobolverse/$repo" -f "description=$desc" -f "homepage=$home"
  run gh api -X PUT "repos/cobolverse/$repo/topics" "${args[@]}"
done
