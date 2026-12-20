# make          compile src/cobolverse.cbl and write the whole site to dist/
# make stats    ask GitHub for fresh numbers first (needs gh; OFFLINE=1 for zeros)
# make docs     gather every public project's README and docs into dist/docs/ (needs git and mdbook 0.4)
# make serve    look at it on http://localhost:8000
COBC ?= cobc
MDBOOK ?= mdbook
# The page's static half: the worlds (cob/), how they are drawn (js/, css/), the type,
# the stills, GnuCOBOL's answer key, and the compiler that runs them in the browser.
STATIC = cob css js fonts img key 404.html
COBGL = vendor/cobgl/src

all: site

build/cobolverse: src/cobolverse.cbl
	@mkdir -p build
	$(COBC) -x -free -Wall -o $@ $< 2>&1 | grep -v -e FORTIFY -e 'previous definition' -e 'RECORD VARYING' -e '^ *|' -e '^ *[0-9]* |' -e '^\s*$$' || true
	@test -x $@

build/stats.dat:
	tools/fetch-stats.sh

stats:
	tools/fetch-stats.sh

site: build/cobolverse build/stats.dat
	@test -f $(COBGL)/cobgl.js || { echo "cobolverse: vendor/cobgl is empty. Run: git submodule update --init" >&2; exit 1; }
	@mkdir -p dist/vendor/cobgl
	build/cobolverse
	cp -r $(STATIC) dist/
	rm -f dist/fonts/3270.woff2.b64
	cp -r $(COBGL) dist/vendor/cobgl/
	base64 -d fonts/3270.woff2.b64 > dist/fonts/3270.woff2
	touch dist/.nojekyll

docs:
	tools/sync-docs.py
	$(MDBOOK) build build/book

serve: site
	cd dist && python3 -m http.server 8000

clean:
	rm -rf build dist

.PHONY: all stats site docs serve clean
