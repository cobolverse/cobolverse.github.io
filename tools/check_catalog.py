"""Check the manifest against the generated JSON and public Pages inventory."""

import json
import sys
from pathlib import Path

rows = [
    line.split("|")
    for line in Path("data/projects.dat").read_text().splitlines()
    if line and not line.startswith("*")
]
for index in (0, 2):
    if len(set(r[index].lower() for r in rows)) != len(rows):
        sys.exit("Duplicate repository or terminal menu name")
actual = json.loads(Path("dist/catalog.json").read_text())["projects"]
if [(p["owner"], p["repo"]) for p in actual] != [(r[1], r[0]) for r in rows]:
    sys.exit("Generated catalog differs from manifest")
if len(sys.argv) > 1:
    repos = json.loads(Path(sys.argv[1]).read_text())
    listed = {r[0] for r in rows if r[1] == "cobolverse"}
    missing = {
        r["name"]
        for r in repos
        if r["has_pages"] and not r["archived"] and r["name"] != "cobolverse.github.io"
    } - listed
    retired = {r["name"] for r in repos if r["archived"]} & listed
    if retired:
        sys.exit(f"Archived, take out of data/projects.dat: {sorted(retired)}")
    # A new repository must not stop the home page, so this is only said.
    if missing:
        print(
            f"::warning file=data/projects.dat::Not in the catalog yet: {', '.join(sorted(missing))}"
        )
print(f"Validated {len(rows)} projects")
