# cobolverse.github.io

The home page of [cobolverse](https://github.com/cobolverse): a 3270 terminal you can type into, a JES2 job log of
every project, and the picture at the top of the organisation's GitHub page. All of it is written every night by
[`src/cobolverse.cbl`](src/cobolverse.cbl), a GnuCOBOL program.

```
GitHub API ──fetch-stats.sh──▶ build/stats.dat ──cobolverse.cbl──▶ dist/ ──▶ GitHub Pages
data/projects.dat ────────────────────────────────┘
```

| File | What |
|---|---|
| `data/projects.dat` | The catalog, one line per project: repo, owner, menu name, menu line, punched-card text, description. |
| `src/cobolverse.cbl` | Reads the catalog and tonight's numbers; writes `dist/index.html`, `dist/catalog.json` and `dist/banner.svg`. |
| `art/banner.scr` | The 80×24 screen in `banner.svg`, one line per field (columns explained at the top of the file). |
| `site/` | The page template, the terminal (`app.js`, no dependencies), the stylesheet. |
| `tools/fetch-stats.sh` | Stars, commits, last push, language, last CI run and whether Pages is on, per repository. |

## Build it

```
sudo apt install gnucobol3    # GnuCOBOL 3.x
make stats                    # needs gh; OFFLINE=1 make stats writes zeros
make serve                    # http://localhost:8000
```

## Add a project

1. One line in `data/projects.dat`. The program checks the field lengths and stops with RC 12 if one is too long.
2. If it belongs in the first 12, five lines in `art/banner.scr` for its row in the banner's menu (`@@Mnn@@` and
   `@@Rnn@@` are its commits and return code, where nn is its line number in the catalog). The site pages through all of them.
3. Link it from the organisation README in `cobolverse/.github`.

The terminal: type an option number, a project name, `J` (jobs), `H` (help) or `X` (log off). F3 or Esc goes back,
F7 and F8 move. The font is [3270](https://github.com/rbanffy/3270font) (SIL OFL, `fonts/3270-LICENSE.txt`).
