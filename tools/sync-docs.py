#!/usr/bin/env python3
"""sync-docs.py: gather every public cobolverse project's README and docs into
build/book/, an mdBook that `make docs` turns into dist/docs/ (cobolverse.github.io/docs/).

  data/projects.dat ──▶ one shallow, anonymous clone per project ──▶ build/book/src/<repo>/ ──mdbook──▶ dist/docs/

What it takes from each repository, at the tip of its default branch:
  README.md, FEATURES.md, ROADMAP.md and CHANGELOG.md at the top,
  every .md file under docs/, and the README.md of any other folder
  (not tests/, fuzz/, third_party/, vendor/, node_modules/, target/ or dot-folders).

Only public repositories get in. Each one is cloned with no credentials at all,
so a private repository can't be fetched, and in GitHub Actions the API is also
asked for its visibility; anything that isn't "public" is skipped and named only
in the build log. The catalog decides which projects exist; add one there first.

Links are rewritten so they still work off GitHub: a link to a page that made it
into the book stays a link inside the book, an image goes to raw.githubusercontent.com,
and anything else goes to the file on github.com. <script>, <iframe> and <style>
blocks are dropped, as GitHub drops them when it renders a README.
"""
import os
import posixpath
import re
import shutil
import subprocess
import sys
import urllib.parse
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
CATALOG = ROOT / "data" / "projects.dat"
DOCS = ROOT / "docs"  # book.toml and intro.md, kept in git
BOOK = ROOT / "build" / "book"
SRC = BOOK / "src"
CLONES = ROOT / "build" / "docs-repos"
ORG = "cobolverse"

TOP_LEVEL = {"README.md", "FEATURES.md", "ROADMAP.md", "CHANGELOG.md"}
SKIP_DIRS = {"tests", "test", "fuzz", "third_party", "vendor", "node_modules", "target"}
IMAGES = {".png", ".jpg", ".jpeg", ".gif", ".svg", ".webp", ".avif", ".ico"}
SCHEME = re.compile(r"^[a-zA-Z][a-zA-Z0-9+.-]*:|^//")
FENCE = re.compile(r"^\s{0,3}(`{3,}|~{3,})")
MD_LINK = re.compile(r"(!?\[(?:[^\[\]]|\[[^\[\]]*\])*\]\()(<[^>]*>|[^)\s]+)((?:\s+(?:\"[^\"]*\"|'[^']*'))?\s*\))")
REF_DEF = re.compile(r"^(\s{0,3}\[[^\]]+\]:\s*)(<[^>]*>|\S+)(.*)$")
HTML_ATTR = re.compile(r"""(\b(?:src|href)\s*=\s*)(["'])(.*?)\2""", re.IGNORECASE)
DROP_HTML = re.compile(r"<(script|iframe|style)\b.*?</\1\s*>|<(script|iframe|style)\b[^>]*/?>", re.IGNORECASE | re.DOTALL)
H1 = re.compile(r"^#\s+(.+?)\s*#*\s*$")


def log(msg):
    print(f"sync-docs: {msg}", file=sys.stderr)


def git(*args, cwd=None, binary=False):
    """Run git with no credential helper and no prompt, so only public repositories answer."""
    env = dict(os.environ, GIT_TERMINAL_PROMPT="0", GIT_ASKPASS="true", SSH_ASKPASS="true")
    out = subprocess.run(["git", "-c", "credential.helper=", *args], cwd=cwd, env=env,
                         capture_output=True, check=True)
    return out.stdout if binary else out.stdout.decode("utf-8", "replace")


def catalog():
    for line in CATALOG.read_text(encoding="utf-8").splitlines():
        if not line.strip() or line.startswith("*"):
            continue
        repo, owner, menu, menu_line, _card, desc = line.split("|", 5)
        yield {"repo": repo, "owner": owner, "menu": menu, "line": menu_line, "desc": desc}


def is_public(repo):
    """In Actions, ask the API too. Locally the anonymous clone is the only check."""
    if os.environ.get("GITHUB_ACTIONS") != "true":
        return True
    out = subprocess.run(["gh", "api", f"repos/{ORG}/{repo}", "--jq", ".visibility"],
                         capture_output=True, text=True)
    return out.returncode == 0 and out.stdout.strip() == "public"


def clone(repo):
    """A shallow, blob-less clone: the file list now, file contents only for the pages we take."""
    dest = CLONES / repo
    if dest.exists():
        shutil.rmtree(dest)
    git("clone", "--quiet", "--depth", "1", "--filter=blob:none", "--no-checkout", "--",
        f"https://github.com/{ORG}/{repo}.git", str(dest))
    branch = git("symbolic-ref", "--short", "HEAD", cwd=dest).strip()
    sha = git("rev-parse", "--short", "HEAD", cwd=dest).strip()
    files, dirs = {}, set()
    for entry in git("ls-tree", "-r", "-t", "-z", "HEAD", cwd=dest).split("\0"):
        if not entry:
            continue
        meta, path = entry.split("\t", 1)
        mode, kind, _obj = meta.split()
        if kind == "tree":
            dirs.add(path)
        elif kind == "blob" and mode in ("100644", "100755"):  # never a symlink (120000)
            files[path] = True
    return dest, branch, sha, files, dirs


def wanted(path):
    parts = path.split("/")
    name = parts[-1]
    if not name.endswith(".md"):
        return False
    folders = parts[:-1]
    if any(f.startswith(".") or f in SKIP_DIRS for f in folders):
        return False
    if not folders:
        return name in TOP_LEVEL
    if folders[0] == "docs":
        return "template" not in name.lower()
    return name == "README.md"


def out_path(path):
    """README.md becomes index.md, so cobolverse.github.io/docs/<repo>/ is the project's README."""
    head, name = posixpath.split(path)
    return posixpath.join(head, "index.md") if name == "README.md" else path


def order(paths):
    def key(p):  # the top level first, then folder by folder, each folder's README before its other pages
        folder, name = posixpath.split(p)
        return (folder != "", folder.lower(), name != "README.md", name.lower())
    return sorted(paths, key=key)


class Rewriter:
    def __init__(self, repo, branch, pages, dirs):
        self.repo, self.branch, self.pages, self.dirs = repo, branch, set(pages), dirs

    def target(self, url, here):
        """Where a relative link in file `here` should point once the file lives in the book."""
        raw = url[1:-1] if url.startswith("<") and url.endswith(">") else url
        if not raw or raw.startswith("#") or SCHEME.match(raw) or raw.startswith("mailto:"):
            return url
        path, sep, frag = raw.partition("#")
        path = path.split("?", 1)[0]
        if not path:
            return url
        joined = path.lstrip("/") if path.startswith("/") else posixpath.join(posixpath.dirname(here), path)
        resolved = posixpath.normpath(urllib.parse.unquote(joined))
        if resolved.startswith("..") or resolved == ".":
            return f"https://github.com/{ORG}/{self.repo}"
        suffix = (sep + frag) if sep else ""
        if resolved in self.pages:
            rel = posixpath.relpath(out_path(resolved), posixpath.dirname(out_path(here)) or ".")
            return urllib.parse.quote(rel) + suffix
        quoted = urllib.parse.quote(resolved)
        if posixpath.splitext(resolved)[1].lower() in IMAGES:
            return f"https://raw.githubusercontent.com/{ORG}/{self.repo}/{self.branch}/{quoted}"
        kind = "tree" if resolved in self.dirs else "blob"
        return f"https://github.com/{ORG}/{self.repo}/{kind}/{self.branch}/{quoted}{suffix}"

    def rewrite(self, text, here):
        text = DROP_HTML.sub("", text)
        out, fence = [], None
        for line in text.split("\n"):
            m = FENCE.match(line)
            if fence:
                if m and m.group(1)[0] == fence[0] and len(m.group(1)) >= len(fence):
                    fence = None
                out.append(line)
                continue
            if m:
                fence = m.group(1)
                out.append(line)
                continue
            line = MD_LINK.sub(lambda m: m.group(1) + self.target(m.group(2), here) + m.group(3), line)
            line = REF_DEF.sub(lambda m: m.group(1) + self.target(m.group(2), here) + m.group(3), line)
            line = HTML_ATTR.sub(lambda m: m.group(1) + m.group(2) + self.target(m.group(3), here) + m.group(2), line)
            out.append(line)
        return "\n".join(out)


def title_of(text, fallback):
    fence = None
    for line in text.split("\n"):
        m = FENCE.match(line)
        if m:
            fence = None if fence else m.group(1)
            continue
        if fence:
            continue
        h = H1.match(line)
        if h:
            plain = re.sub(r"!?\[([^\]]*)\]\([^)]*\)", r"\1", h.group(1))
            plain = re.sub(r"<[^>]+>|[`*_]", "", plain).strip()
            if plain:
                return plain
    return fallback


def summary_text(s):
    return s.replace("\\", "\\\\").replace("[", "\\[").replace("]", "\\]")


def build_project(p):
    repo = p["repo"]
    dest, branch, sha, files, dirs = clone(repo)
    pages = order([f for f in files if wanted(f)])
    rw = Rewriter(repo, branch, pages, dirs)
    entries = []
    for page in pages:
        text = git("show", f"HEAD:{page}", cwd=dest)
        body = rw.rewrite(text, page).rstrip() + "\n"
        source = f"https://github.com/{ORG}/{repo}/blob/{branch}/{urllib.parse.quote(page)}"
        body += (f"\n---\n\n<small>Copied from [`{page}`]({source}) in "
                 f"[{ORG}/{repo}](https://github.com/{ORG}/{repo}) at `{sha}`. "
                 f"Edit it there; this page is rebuilt every night.</small>\n")
        target = SRC / repo / out_path(page)
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_text(body, encoding="utf-8")
        fallback = repo if page == "README.md" else posixpath.splitext(posixpath.basename(page))[0]
        entries.append((page, out_path(page), title_of(text, fallback)))
    if "README.md" not in pages:  # e.g. a repository with no README yet: the catalog says what it is
        (SRC / repo).mkdir(parents=True, exist_ok=True)
        (SRC / repo / "index.md").write_text(
            f"# {repo}\n\n{p['desc']}\n\nThe repository has no README yet. "
            f"Its source is at [github.com/{ORG}/{repo}](https://github.com/{ORG}/{repo}).\n",
            encoding="utf-8")
        entries.insert(0, ("README.md", "index.md", repo))
    shutil.rmtree(dest, ignore_errors=True)
    return entries


def main():
    if SRC.exists():
        shutil.rmtree(SRC)
    SRC.mkdir(parents=True)
    shutil.copy(DOCS / "book.toml", BOOK / "book.toml")
    summary = ["# Summary", "", "[cobolverse manuals](index.md)", ""]
    rows, skipped = [], []
    for p in catalog():
        repo = p["repo"]
        if p["owner"] != ORG:
            log(f"{p['owner']}/{repo}: not in {ORG}, left out")
            continue
        if not is_public(repo):
            skipped.append(repo)
            log(f"{ORG}/{repo}: not public, left out")
            continue
        try:
            entries = build_project(p)
        except subprocess.CalledProcessError as e:
            skipped.append(repo)
            log(f"{ORG}/{repo}: anonymous clone failed, left out ({e.stderr.decode(errors='replace').strip()[:200]})")
            continue
        summary.append(f"- [{summary_text(repo)}]({repo}/index.md)")
        for _page, out, title in entries[1:]:
            summary.append(f"  - [{summary_text(title)}]({repo}/{out})")
        rows.append(f"| [{repo}]({repo}/index.md) | {p['line'].replace('|', '/')} |")
        log(f"{ORG}/{repo}: {len(entries)} page(s)")
    intro = (DOCS / "intro.md").read_text(encoding="utf-8")
    intro = intro.replace("@@PROJECTS@@", "\n".join(["| Project | What it is |", "|---|---|", *rows]))
    (SRC / "index.md").write_text(intro, encoding="utf-8")
    (SRC / "SUMMARY.md").write_text("\n".join(summary) + "\n", encoding="utf-8")
    log(f"{len(rows)} projects in the book, {len(skipped)} left out")
    if not rows:
        sys.exit("sync-docs: no projects made it into the book")


if __name__ == "__main__":
    main()
