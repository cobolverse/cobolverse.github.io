# cobolverse.github.io

**[cobolverse.github.io](https://cobolverse.github.io/)**: the home page of [cobolverse](https://github.com/cobolverse), where
every pixel is computed by COBOL and every word is written by it.

The page has two halves, and both are COBOL:

- **The worlds.** A cathedral with COBOLVERSE in its great window, then one world per project. Each is a COBOL
  program in [`cob/`](cob/) that [cobgl](https://github.com/cobolverse/cobgl) compiles to a shader when the page loads,
  so your GPU CALLs it once for every pixel of every frame. There is no GLSL in this repository.
- **The words.** [`src/cobolverse.cbl`](src/cobolverse.cbl), a GnuCOBOL program, runs every night at 00:00 UTC. It reads
  one line per project and that night's numbers from the GitHub API, and writes the page, the deck of every project with
  its last CI run as a return code, the catalog the 3270 terminal reads, and the picture at the top of the organisation's
  GitHub page.

```
            ┌─cobgl──▶ GLSL ──your driver──▶ GPU ──▶ CHANGE ─▶ SHRINK ─▶ BLUR ─▶ GRADE ─▶ screen
NAVE.cob ───┤
            └─cobc───▶ GnuCOBOL ──▶ key/NAVE.png, the answer key

GitHub API ──fetch-stats.sh──▶ build/stats.dat ──cobolverse.cbl──▶ dist/index.html, catalog.json, banner.svg ──▶ Pages
data/projects.dat ────────────────────────────────┘          ▲
site/index.html.in ───────────────────────────────────────────┘
data/projects.dat ──sync-docs.py──▶ build/book/ ──mdbook──▶ dist/docs/
```

| Program | What it draws | For |
|---|---|---|
| `NAVE` | A cathedral whose windows are punched cards. The holes are `NAVE.cob` itself, in IBM 029 code | this page |
| `SERPENT` | The snake that eats its own tail, in gold on malachite | [ourobol](https://github.com/cobolverse/ourobol) |
| `SEA` | The C, and a boat folded from a card | [cobolc](https://github.com/cobolverse/cobolc) |
| `PATIO` | A courtyard of orange trees. The oranges in the channels are messages | [cobolpp](https://github.com/cobolverse/cobolpp) |
| `FERRO` | Ferrofluid. The pointer is the magnet | [ferrobol](https://github.com/cobolverse/ferrobol) |
| `CRUST` | A planet from every seed | [crustsmith](https://github.com/cobolverse/crustsmith) |
| `LOOM` | A Jacquard loom. The brocade it weaves is `LOOM.cob` itself, so edit the program and the cloth changes | [cobgl](https://github.com/cobolverse/cobgl) |
| `DANDELION` | 120 seeds, four for each step of a real recorded run. Scroll is time, so scrolling up brings them back | [cobrewind](https://github.com/cobolverse/cobrewind) |
| `STREAM` | An aurora with three partitions | [kafkafh](https://github.com/cobolverse/kafkafh) |
| `SCRATCH` | Whatever you write. It starts as 55 lines with no copybooks | you |
| `CHANGE` `SHRINK` `BLUR` `GRADE` `VERTEX` | The change between worlds, the glow, the film curve, the one triangle | |
| `ORGAN` | The music, compiled to JavaScript and CALLed 48,000 times a second | |


| File | What |
|---|---|
| `data/projects.dat` | The catalog, one line per project: repo, owner, menu name, menu line, punched-card text, description. |
| `src/cobolverse.cbl` | Reads the catalog and tonight's numbers; writes `dist/index.html`, `dist/catalog.json` and `dist/banner.svg`. |
| `site/index.html.in` | The page. `@@REPOS@@`, `@@COMMITS@@` and friends are tonight's numbers; a line that is only `@@DECK@@` becomes the deck. |
| `art/banner.scr` | The 80×24 screen in `banner.svg`, one line per field (columns explained at the top of the file). |
| `cob/`, `js/`, `css/` | The worlds, how they are drawn, the coding form, the organ, and the 3270 (`js/terminal.js`, no dependencies). |
| `key/`, `img/` | GnuCOBOL's answer key, and the stills shown while a GPU is compiling (and to browsers without WebGL 2). |
| `tools/fetch-stats.sh` | Stars, commits, last push, language, last CI run and whether Pages is on, per repository. |
| `js/agreement.js` | The compiler agreement board ("Do they agree?"). It reads `/crustsmith/agreement.json`, which [crustsmith's nightly cross-tool run](https://github.com/cobolverse/crustsmith/blob/main/.github/workflows/cross-tool.yml) writes and crustsmith's Pages site serves on this same host. |
| `data/topics.dat`, `tools/repo-metadata.sh` | Each repository's GitHub topics; the script gives every repository the deck's description, its page as homepage, and those topics (dry run unless `--apply`). |
| `tools/social.py`, `img/social/` | Each repository's social preview: its world, its name and its card, punched in 029 code. |
| `vendor/cobgl` | The compiler, as a submodule pinned to a commit, so the page only changes when the pin does. |
| `tools/sync-docs.py` | Copies each public project's `README.md`, `FEATURES.md`, `ROADMAP.md`, `CHANGELOG.md`, `docs/**/*.md` and folder READMEs into `build/book/`, with links rewritten to work off GitHub. |
| `docs/` | The book's `book.toml` and its front page, `intro.md`. |
The manuals at [cobolverse.github.io/docs/](https://cobolverse.github.io/docs/) are every public project's README and
docs in one searchable [mdBook](https://rust-lang.github.io/mdBook/), copied from each repository on every build. A
private repository never gets in: each one is cloned with no credentials, and in Actions the API is asked as well.


## How do we know it's right?

GnuCOBOL compiles the same files, unchanged, and [`tools/RENDER.cob`](tools/RENDER.cob) CALLs them once per
pixel on a CPU. The results are in [`key/`](key/), and the page compares them with what your GPU draws.

In headless Chromium on SwiftShader, `tools/behaviour.py` finds the cathedral, the loom, the dandelion and the
aurora matching at every one of 14,400 pixels to within 2 steps out of 255. The others differ at 1 to 137 pixels,
where something sharp like a coastline falls between one rounding and the next.

This is not a formality. The answer key caught cobgl reading `MIN(A,` / `- B)` split over two lines as two
arguments. To GnuCOBOL a comma at the end of a line is nothing at all, so it is a subtraction. Now it is
here too. It also caught a random-number hash that came out differently in binary and in decimal.

## Build it

```sh
git clone --recurse-submodules https://github.com/cobolverse/cobolverse.github.io
sudo apt install gnucobol3              # GnuCOBOL 3.x
make stats                              # needs gh; OFFLINE=1 make stats writes zeros
make docs                               # needs mdbook 0.4: the manuals in dist/docs/
make serve                              # http://localhost:8000
```

## Add a project

1. One line in `data/projects.dat`. The program checks the field lengths and stops with RC 12 if one is too long.
   It appears in the deck and on the terminal the next night.
2. If it belongs in the first 12, five lines in `art/banner.scr` for its row in the banner's menu (`@@Mnn@@` and
   `@@Rnn@@` are its commits and return code, where nn is its line number in the catalog).
3. If it gets a world: a COBOL program in `cob/`, a `<section>` in `site/index.html.in`, a line in `WORLDS` in
   `js/site.js`, then its answer key and its still (below).
4. Link it from the organisation README in `cobolverse/.github`.
5. Its About box: a line in `data/topics.dat`, then `tools/repo-metadata.sh --apply <repo>`.
   Its social preview: `python3 tools/social.py <repo>`, then upload `img/social/<repo>.jpg` under the
   repository's Settings, "Social preview" (GitHub has no API for that one).

## Change a world

```sh
vendor/cobgl/bin/cobgl.mjs --check -I cob/copy cob/[!O]*.cob  # compile the pictures, print errors
vendor/cobgl/bin/cobgl.mjs --check -t js cob/ORGAN.cob        # and the organ
tools/answer-key.sh [WORLD ...]         # re-render the key with GnuCOBOL (about 25 minutes for all of them)
python3 tools/posters.py                # the stills (needs Playwright; CHROME=/path/to/chrome)
make site && python3 tools/behaviour.py # does the page do what it says? (serves dist/)
make site && python3 tools/keeping.py   # is what you write kept, and can you share it?
git submodule update --remote vendor/cobgl   # move the compiler's pin to cobgl's main
```

If you change `NAVE.cob`, re-render `SEA` too: its boat is folded from one of the cathedral's cards. For `LOOM` even a
comment counts: the cloth is the text. `NAVE` is the only world with words in it (`COBOLVERSE`, `STOP RUN.`), so
`tools/deck.mjs` punches the same title for the key.

Links you can share: `?punch=ADA` puts a name in the great window, `?seed=42` picks a planet, and "Copy link" in the
editor makes `#cob=NAME.…`, which carries a whole program (`js/keep.js`). What you write is also kept in `localStorage`.

Somebody sent feedback that got used? Add them to "Thank you" (`#thanks` in `site/index.html.in`). Names and links they
gave for sharing only, never an email address.

Its README and docs reach the manuals on the next build by themselves, as long as the repository is public.

The terminal: type an option number, a project name, `J` (jobs), `H` (help) or `X` (log off). F3 or Esc goes back,
F7 and F8 move. It takes the keys only while it is on screen.

Type: [Jacquard 24](https://github.com/scfried/soft-type-jacquard), [Grenze](https://github.com/Omnibus-Type/Grenze),
[IBM Plex Mono](https://github.com/IBM/plex) and [3270](https://github.com/rbanffy/3270font), all under the
[SIL Open Font License](fonts/OFL.txt) (3270's is `fonts/3270-LICENSE.txt`).
## One manifest for both catalogs

Edit data/projects.dat here. The COBOL program emits the website and catalog.json. The organization profile consumes the published JSON each night. Run python3 tools/check_catalog.py after make site. CI also looks at the public Pages inventory: a project that is missing here is a warning, an archived one that is still here fails the build. Keep short menu names unique. The table holds 300 entries.
