// terminal.js: the 3270 on cobolverse.github.io, after the last world. 80 columns, 24 rows
// and an operator information area. It reads catalog.json, which src/cobolverse.cbl writes
// every night. It keeps to itself: no URL changes, and the keys only while you can see it.
// Panels: LOGON (VTAM), MENU (ISPF), BROWSE (one project), JOBS (SDSF), HELP.
(() => {
  "use strict";
  const screen = document.getElementById("tty");
  let inView = false;      // is the terminal on screen? (it starts below the worlds)
  let touched = false;     // has anyone typed or clicked in it?
  const COLS = 80;
  const LOGO = [
    "▄█▀▀▀▀ ▄█▀▀█▄ ██▀▀█▄ ▄█▀▀█▄ ██      ██  ██ ██▀▀▀▀ ██▀▀█▄ ▄█▀▀▀▀ ██▀▀▀▀",
    "██     ██  ██ ██▄▄█▀ ██  ██ ██      ██  ██ ██▄▄▄  ██▄▄█▀ ▀█▄▄▄  ██▄▄▄ ",
    "██     ██  ██ ██  ██ ██  ██ ██      ▀█▄▄█▀ ██     ██ ▀█▄     ██ ██    ",
    " ▀▀▀▀▀  ▀▀▀▀  ▀▀▀▀▀   ▀▀▀▀  ▀▀▀▀▀▀    ▀▀   ▀▀▀▀▀▀ ▀▀  ▀▀ ▀▀▀▀▀  ▀▀▀▀▀▀",
  ];
  const RULE = "-".repeat(78);
  const reduced = matchMedia("(prefers-reduced-motion: reduce)").matches;

  let cat = null;          // catalog.json
  let panel = "logon";     // which panel is up
  let current = null;      // the project on the BROWSE panel
  let sel = -1;            // highlighted line on MENU and JOBS
  let top = 0;             // first project shown on MENU and JOBS (they page, 12 and 13 at a time)
  const MENU_PAGE = 12, JOBS_PAGE = 13;
  let hot = [];            // the selectable lines on the panel
  let input = null;        // the panel's input field
  let message = null;      // [text, colour] for the message line
  let auto = null;         // the logon screen's typing, until someone touches a key
  let inhibit = false;     // "X ()": the terminal is busy

  // ---- helpers -----------------------------------------------------------
  const pad = (s, n) => String(s).padEnd(n).slice(0, n);
  const lpad = (s, n) => String(s).padStart(n).slice(-n);
  const num = (n) => Number(n).toLocaleString("en-US");
  const rcColour = (rc) => (rc === "00" ? "G" : rc === "08" ? "R" : "Y");
  const safe = (u) => (/^https:\/\//.test(u) ? u : null);
  const short = (u) => u.replace(/^https:\/\//, "").replace(/\/$/, "");
  const wrap = (text, width) => {
    const out = [];
    let line = "";
    for (const w of text.split(/\s+/)) {
      if (line && (line + " " + w).length > width) { out.push(line); line = w; }
      else line = line ? line + " " + w : w;
    }
    if (line) out.push(line);
    return out;
  };
  // Menu options: 1-9 and 10 for the org's own projects, then A, B ... for the rest.
  const options = () => {
    let n = 0, a = 0;
    return cat.projects.map((p) =>
      p.owner === "cobolverse" ? String(++n) : String.fromCharCode(65 + a++));
  };
  const find = (word) => {
    const w = word.trim().toUpperCase();
    const opts = options();
    const i = cat.projects.findIndex((p, k) =>
      opts[k] === w || p.name === w || p.repo.toUpperCase() === w);
    return i < 0 ? null : cat.projects[i];
  };

  // ---- drawing -------------------------------------------------------------
  // A panel is a list of fields: [row, column, text, colour, extra]. extra can hold
  // {go: function} for a selectable field, or {input: width} for the input field.
  function paint(fields, cursorAt) {
    screen.textContent = "";
    hot = [];
    input = null;
    const rows = [];
    for (let r = 1; r <= 25; r++) {
      const div = document.createElement("div");
      div.className = "row" + (r === 25 ? " oia" : "");
      div.style.top = (r - 1) * 1.25 + (r === 25 ? 0.3 : 0) + "em";
      screen.appendChild(div);
      rows[r] = div;
    }
    for (const [r, c, text, colour, extra] of fields) {
      let el;
      if (extra && extra.input) {
        el = document.createElement("input");
        el.type = "text";
        el.maxLength = extra.input;
        el.spellcheck = false;
        el.autocomplete = "off";
        el.setAttribute("aria-label", extra.label || "Command");
        el.style.width = extra.input + "ch";
        input = el;
      } else if (extra && extra.go) {
        el = document.createElement(extra.href ? "a" : "button");
        if (extra.href) el.href = extra.href;
        else el.type = "button";
        el.className = "hot";
        el.textContent = text;
        el.addEventListener("click", (e) => {
          if (!extra.href) e.preventDefault();
          stopAuto();
          extra.go();
        });
        el.addEventListener("mouseenter", () => { sel = hot.indexOf(el); mark(); });
        hot.push(el);
      } else {
        el = document.createElement("span");
        el.textContent = text;
      }
      el.classList.add(colour || "G");
      el.style.left = (c - 1) + "ch";
      rows[r].appendChild(el);
    }
    // the operator information area
    oia(rows[25]);
    if (input) {
      const cur = document.createElement("span");
      cur.className = "cursor";
      input.parentNode.appendChild(cur);
      const place = () => {
        cur.style.left = `calc(${input.style.left} + ${Math.min(input.value.length, input.maxLength - 1)}ch)`;
      };
      input.addEventListener("input", () => { input.value = input.value.toUpperCase(); place(); });
      place();
      // Take the focus only from someone using the terminal, never from the rest of the page.
      if (touched && !matchMedia("(pointer: coarse)").matches) input.focus({ preventScroll: true });
    }
    mark();
    if (cursorAt) cursorAt();
  }

  function oia(row) {
    const parts = [
      [1, "4A", "B"], [5, "COBOLVERSE", "W"],
      [18, inhibit ? "X ()" : "", "W"],
      [52, cat ? `RC=${cat.green === cat.projects.length ? "00" : "04"}` : "", "B"],
      [62, "", "B", "clock"], [73, panel === "logon" ? "021/025" : "018/014", "B"],
    ];
    for (const [c, text, colour, id] of parts) {
      const s = document.createElement("span");
      s.className = colour;
      s.style.left = (c - 1) + "ch";
      s.textContent = text;
      if (id) s.dataset.id = id;
      row.appendChild(s);
    }
    tick();
  }
  function tick() {
    const s = screen.querySelector('[data-id="clock"]');
    if (s) s.textContent = new Date().toTimeString().slice(0, 8);
  }
  setInterval(tick, 1000);

  function mark() {
    hot.forEach((el, i) => el.classList.toggle("sel", i === sel));
  }

  // The PF key line at row 23, and the message line at row 21.
  const pfLine = (text) => [23, 2, text, "B"];
  const msgLine = () => (message ? [[21, 2, message[0], message[1]]] : []);

  // ---- panels ----------------------------------------------------------------
  function logon() {
    panel = "logon";
    const f = [
      [1, 2, "COBOLVERSE NETWORK SOLICITOR", "W"],
      [1, 63, "TERMINAL L42T3270", "T"],
      [2, 2, RULE, "B"],
    ];
    LOGO.forEach((l, i) => {
      f.push([4 + i, 6, l.slice(0, 34), "T"]);
      f.push([4 + i, 42, l.slice(36), "G"]);
    });
    f.push(
      [9, 6, `Compilers for a ${cat.age}-year-old language, in COBOL, Rust and Python,`, "W"],
      [10, 6, "and the fuzzers, tests and benchmarks that make them all agree.", "W"],
      [12, 6, "Projects  . . . :", "G"], [12, 24, String(cat.projects.length), "T"],
      [13, 6, "Commits . . . . :", "G"], [13, 24, num(cat.commits), "T"],
      [14, 6, "CI green  . . . :", "G"], [14, 24, `${cat.green} of ${cat.projects.length}`, "T"],
      [15, 6, "Source  . . . . :", "G"], [15, 24, `${num(cat.kb)} KB`, "T"],
      [16, 6, "Catalog as of . :", "G"], [16, 24, cat.generated.replace("T", " ").replace("Z", " UTC"), "T"],
      [18, 6, "Every tool here checks the others. GnuCOBOL is the answer key.", "Y"],
      [21, 2, "ENTER APPLICATION ===>", "G"],
      [21, 25, "", "T", { input: 20, label: "Application name. Type COBOLVERSE and press Enter." }],
      [23, 2, "Type COBOLVERSE and press Enter, or just press Enter.", "W"],
    );
    paint(f);
    if (!auto && !reduced && inView) startAuto();
  }

  function menu() {
    panel = "menu";
    const opts = options();
    const f = [
      [1, 3, "Menu  Compilers  Fuzzers  Tests  Help", "W"],
      [2, 2, RULE, "B"],
      [3, 27, "COBOLVERSE Application Menu", "W"],
      [5, 2, "Opt  Project   What it is", "G"],
      [5, 54, "Commits    Last CI", "G"],
    ];
    const n = cat.projects.length;
    top = Math.max(0, Math.min(top, n - 1));
    top -= top % MENU_PAGE;
    const page = cat.projects.slice(top, top + MENU_PAGE);
    f.push([3, 62, `${top + 1}-${top + page.length} of ${n}`, "W"]);
    page.forEach((p, k) => {
      const i = top + k;
      const text = `${lpad(opts[i], 2)}   ${pad(p.name, 8)}  ${pad(p.menu, 34)}  ${lpad(num(p.commits), 7)}    RC ${p.rc}`;
      f.push([6 + k, 2, text, "T", { go: () => go(p.repo) }]);
    });
    f.push(
      [18, 2, " J   JOBS      Tonight's batch run, one job per project", "T", { go: () => go("jobs") }],
      [19, 2, " H   HELP      How the projects fit together", "T", { go: () => go("help") }],
      [20, 2, "Option ===>", "G"],
      [20, 14, "", "T", { input: 40, label: "Option. Type a number, a letter or a project name and press Enter." }],
      ...msgLine(),
      pfLine(`F1=Help   F3=Exit   F7=Backward   F8=Forward   F10=Jobs   ${n > MENU_PAGE ? "(page " + (top / MENU_PAGE + 1) + " of " + Math.ceil(n / MENU_PAGE) + ")" : ""}`),
    );
    paint(f);
    // recolour each project's return code: G, R or Y
    hot.forEach((el, k) => {
      const p = k < page.length ? cat.projects[top + k] : null;
      if (!p) return;
      const head = el.textContent.slice(0, -2);
      el.textContent = head;
      const rc = document.createElement("span");
      rc.className = rcColour(p.rc);
      rc.style.position = "static";
      rc.textContent = p.rc;
      el.appendChild(rc);
    });
  }

  function browse(p) {
    panel = "browse";
    current = p;
    sel = -1;
    const i = cat.projects.indexOf(p);
    const f = [
      [1, 2, `BROWSE    COBOLVERSE.PROJECTS(${p.name})`, "W"],
      [1, 54, `Line 00000000 Col 001 080`, "W"],
      [2, 2, "Command ===>", "G"],
      [2, 15, "", "T", { input: 40, label: "Command. S opens the source, W the website, F3 goes back." }],
      [2, 66, "Scroll ===> CSR", "G"],
      [3, 2, "*".repeat(30) + " Top of Data " + "*".repeat(35), "B"],
    ];
    let r = 5;
    f.push([r++, 3, p.repo, "W"], [r - 1, 3 + p.repo.length + 2, "· " + p.menu, "T"]);
    r++;
    for (const line of wrap(p.description, 74).slice(0, 5)) f.push([r++, 3, line, "G"]);
    r++;
    const kv = [
      ["Language  . . :", p.language], ["Commits . . . :", num(p.commits)],
      ["Stars . . . . :", num(p.stars)], ["Source  . . . :", `${num(p.kb)} KB`],
      ["Last push . . :", p.pushed],
    ];
    for (const [k, v] of kv) f.push([r, 3, k, "G"], [r++, 19, v, "T"]);
    f.push([r, 3, "Last CI . . . :", "G"], [r, 19, `RC ${p.rc}  (${p.ci})`, rcColour(p.rc)]);
    r += 2;
    const src = safe(p.url), site = safe(p.site);
    if (src) f.push([r++, 3, `S  Source    ${short(src)}`, "T", { go: () => {}, href: src }]);
    if (site) f.push([r++, 3, `W  Website   ${short(site)}`, "T", { go: () => {}, href: site }]);
    f.push(
      [r + 1, 2, "*".repeat(28) + " Bottom of Data " + "*".repeat(34), "B"],
      ...msgLine(),
      pfLine(`F3=Exit   F7=Previous   F8=Next   S=Source${site ? "   W=Website" : ""}   (${i + 1} of ${cat.projects.length})`),
    );
    paint(f);
  }

  function jobs() {
    panel = "jobs";
    const f = [
      [1, 2, "SDSF STATUS DISPLAY ALL CLASSES", "W"],
      [1, 55, `LINE ${top - top % JOBS_PAGE + 1}-${Math.min(top - top % JOBS_PAGE + JOBS_PAGE, cat.projects.length)} (${cat.projects.length})`, "W"],
      [2, 2, "COMMAND INPUT ===>", "G"],
      [2, 21, "", "T", { input: 30, label: "Command. Type a job name and press Enter." }],
      [2, 62, "SCROLL ===> CSR", "G"],
      [4, 2, "NP   JOBNAME  JOBID    OWNER     LANG        COMMITS  SOURCE KB  LAST PUSH   RC", "W"],
    ];
    const n = cat.projects.length;
    top = Math.max(0, Math.min(top, n - 1));
    top -= top % JOBS_PAGE;
    cat.projects.slice(top, top + JOBS_PAGE).forEach((p, k) => {
      const i = top + k;
      const id = "JOB" + String(i + 1).padStart(5, "0");
      const text = `     ${pad(p.name, 8)} ${id} ${pad(p.owner.toUpperCase(), 8)}  ${pad(p.language.toUpperCase(), 10)} ${lpad(num(p.commits), 8)} ${lpad(num(p.kb), 10)}  ${pad(p.pushed, 10)}  ${p.rc}`;
      f.push([5 + k, 2, text, "T", { go: () => go(p.repo) }]);
    });
    const green = cat.projects.filter((p) => p.rc === "00").length;
    f.push(
      [19, 2, `${green} of ${cat.projects.length} jobs ended RC 00. ${num(cat.commits)} commits, ${num(cat.kb)} KB of source.`, "G"],
      [20, 2, `Catalog written ${cat.generated.replace("T", " ").replace("Z", " UTC")} by COBOLVERSE.CBL.`, "G"],
      ...msgLine(),
      pfLine("F3=Exit   F7=Backward   F8=Forward   Enter=Browse the job"),
    );
    paint(f);
  }

  function help() {
    panel = "help";
    const lines = [
      ["COBOLVERSE TUTORIAL", "W", 31],
      ["Open-source COBOL tools that check each other's work.", "G"],
      ["", "G"],
      ["  COMPILERS  cobolc (C to COBOL, in COBOL), ourobol (self-hosting),", "T"],
      ["             ferrobol (Rust), cobol2rust, cobgl (your GPU), cobolpp,", "T"],
      ["             cobasm (straight to assembly), cobqed (with a proof)", "T"],
      ["  FRONT END  cobfront, the parser the others share; cobls, the editor's", "T"],
      ["             language server; cobredef, cobprune: static checks", "T"],
      ["  RUNNING    cobcov (coverage), cobrewind (step backward), cutlass (tests)", "T"],
      ["  FUZZING    crustsmith and cobsmith write random programs; cobreduce", "T"],
      ["             shrinks a failure; cobol-bench and cobol-in-the-wild measure", "T"],
      ["  LIBRARIES  cobpkg (packages), cobstd (strings, JSON, maps), kafkafh", "T"],
      ["  ELSEWHERE  punchcard (Actions steps), couple-relay (MCP), cobweb, gcobol", "T"],
      ["", "G"],
      ["The loop: crustsmith writes a program, GnuCOBOL runs it for the answer,", "Y"],
      ["and every other compiler must print the same thing. When one doesn't,", "Y"],
      ["cobreduce shrinks it and the bug goes to the repository that owns it.", "Y"],
    ];
    const f = [[1, 2, "Tutorial", "W"], [2, 2, RULE, "B"]];
    lines.forEach(([t, c, col], i) => f.push([3 + i, col || 3, t, c]));
    f.push(
      [21, 3, "The full flowchart is further down: ", "G"],
      [21, 39, "show it", "T", { go: () => document.getElementById("map").scrollIntoView({ behavior: reduced ? "auto" : "smooth" }) }],
      pfLine("F3=Exit   Enter=Back to the menu"),
    );
    paint(f);
  }

  // ---- the logon screen types for you, unless you'd rather -------------------
  function startAuto() {
    let k = 0;
    const word = "COBOLVERSE";
    auto = setTimeout(function step() {
      if (!input || panel !== "logon") return;
      if (k < word.length) {
        input.value += word[k++];
        input.dispatchEvent(new Event("input"));
        auto = setTimeout(step, 85);
      } else {
        auto = setTimeout(() => submit(), 450);
      }
    }, 2600);
  }
  function stopAuto() {
    if (auto) clearTimeout(auto);
    auto = -1;
  }

  // ---- routing: menu, jobs, help, <repo>. The page's own #anchors are the worlds,
  // so the terminal keeps where it is to itself.
  let where = "logon";
  function go(w) {
    message = null;
    where = w;
    route();
  }
  function route() {
    const h = where;
    const p = cat.projects.find((q) => q.repo === h);
    sel = -1;
    if (p) top = cat.projects.indexOf(p); // so F3 goes back to the page it was on
    if (p) browse(p);
    else if (h === "menu") menu();
    else if (h === "jobs") jobs();
    else if (h === "help") help();
    else logon();
  }

  // Enter: what the panel's input says, else the highlighted line, else the obvious.
  function submit() {
    if (inhibit) return;
    const v = input ? input.value.trim().toUpperCase() : "";
    inhibit = true;
    const x = screen.querySelector(".oia span:nth-child(3)");
    if (x) x.textContent = "X ()";
    setTimeout(() => {
      inhibit = false;
      act(v);
    }, reduced ? 0 : 220);
  }
  function act(v) {
    message = null;
    if (panel === "logon") {
      try { sessionStorage.setItem("cobolverse", "on"); } catch (e) { /* private mode */ }
      if (v === "" || v === "COBOLVERSE" || v === "ISPF" || v === "TSO") return go("menu");
      message = null;
      return refuse(`IST453I LOGON REJECTED, ${v.slice(0, 20)} IS NOT AN APPLICATION`, logon);
    }
    if (v === "" && sel >= 0 && hot[sel]) return hot[sel].click();
    if (v === "") return panel === "help" ? go("menu") : null;
    if (v === "X" || v === "=X" || v === "LOGOFF") return go("logon");
    if (v === "J" || v === "JOBS" || v === "ST") return go("jobs");
    if (v === "H" || v === "HELP" || v === "TUTOR") return go("help");
    if (v === "M" || v === "MENU" || v === "=0") return go("menu");
    if (panel === "browse" && (v === "S" || v === "W")) {
      const u = safe(v === "S" ? current.url : current.site);
      if (u) { location.href = u; return; }
      return refuse(`${current.name} has no website yet`, () => browse(current));
    }
    const p = find(v.replace(/^=/, ""));
    if (p) return go(p.repo);
    const back = { menu, jobs, help, browse: () => browse(current) }[panel];
    refuse(`ISR0016 Invalid option: ${v.slice(0, 30)}`, back);
  }
  function refuse(text, redraw) {
    message = [text, "R"];
    redraw();
  }

  // ---- keys ---------------------------------------------------------------------
  function key(name) {
    if (!cat) return;
    stopAuto();
    const n = hot.length;
    switch (name) {
      case "Enter": return submit();
      case "F1": return go("help");
      case "F10": return go("jobs");
      case "F3": case "F12":
        if (panel === "menu") return go("logon");
        if (panel === "logon") return;
        return go("menu");
      case "F7": case "F8": {
        const d = name === "F7" ? -1 : 1;
        if (panel === "browse") {
          const i = cat.projects.indexOf(current);
          const j = (i + d + cat.projects.length) % cat.projects.length;
          return go(cat.projects[j].repo);
        }
        if (panel === "menu" || panel === "jobs") {
          const size = panel === "menu" ? MENU_PAGE : JOBS_PAGE;
          const next = top + d * size;
          if (next < 0 || next >= cat.projects.length) return;
          top = next; sel = -1;
          return panel === "menu" ? menu() : jobs();
        }
        return;
      }
      case "UP": case "DOWN": {
        const d = name === "UP" ? -1 : 1;
        if (n) { sel = sel < 0 ? (d > 0 ? 0 : n - 1) : (sel + d + n) % n; mark(); hot[sel].focus({ preventScroll: true }); }
        return;
      }
    }
  }
  // F keys work anywhere on the page (only the ones the terminal uses: F5 still
  // reloads). Enter, Esc and the arrows only while the terminal has the focus.
  const FKEYS = new Set(["F1", "F3", "F7", "F8", "F10", "F12"]);
  const KEYS = { Escape: "F3", PageUp: "F7", PageDown: "F8", ArrowUp: "UP", ArrowDown: "DOWN" };
  document.addEventListener("keydown", (e) => {
    if (e.altKey || e.ctrlKey || e.metaKey) return;
    const el = document.activeElement;
    const inside = screen.contains(el);
    let name = FKEYS.has(e.key) && (inside || inView) ? e.key : null;
    if (!name && inside) {
      name = KEYS[e.key] || (e.key === "Enter" && !el.classList.contains("hot") ? "Enter" : null);
    }
    if (!name) { if (inside) { stopAuto(); touched = true; } return; }
    touched = true;
    e.preventDefault();
    key(name);
  });
  document.getElementById("pf").addEventListener("click", (e) => {
    const b = e.target.closest("button");
    if (b) { touched = true; key(b.dataset.key); }
  });
  screen.addEventListener("pointerdown", (e) => {
    stopAuto();
    touched = true;
    if (input && !e.target.closest(".hot")) setTimeout(() => input.focus({ preventScroll: true }), 0);
  });

  // ---- go -------------------------------------------------------------------------
  fetch("catalog.json", { cache: "no-cache" })
    .then((r) => { if (!r.ok) throw new Error(r.status); return r.json(); })
    .then((c) => {
      cat = c;
      let seen = false;
      try { seen = sessionStorage.getItem("cobolverse") === "on"; } catch (e) { /* private mode */ }
      if (seen) where = "menu";
      route();
      // The logon screen types for you once you scroll down to it.
      new IntersectionObserver(([e]) => {
        inView = e.isIntersecting;
        if (inView && panel === "logon" && !auto && !reduced) startAuto();
      }, { threshold: 0.5 }).observe(screen);
    })
    .catch(() => {
      screen.textContent = "";
      const pre = document.createElement("pre");
      pre.className = "fallback R";
      pre.textContent = "IEC141I 013-18 CATALOG.JSON NOT FOUND\n\n  The terminal is down. The catalog below is not.";
      screen.appendChild(pre);
    });
})();
