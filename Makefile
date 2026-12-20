# make          compile src/cobolverse.cbl and write the whole site to dist/
# make stats    ask GitHub for fresh numbers first (needs gh; OFFLINE=1 for zeros)
# make serve    look at it on http://localhost:8000
COBC ?= cobc
STATIC = site/style.css site/app.js site/favicon.svg site/og.png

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
	@mkdir -p dist/fonts
	build/cobolverse
	cp $(STATIC) dist/
	base64 -d fonts/3270.woff2.b64 > dist/fonts/3270.woff2
	cp fonts/3270-LICENSE.txt dist/fonts/
	touch dist/.nojekyll

serve: site
	cd dist && python3 -m http.server 8000

clean:
	rm -rf build dist

.PHONY: all stats site serve clean
