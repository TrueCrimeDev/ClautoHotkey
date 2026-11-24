<div align="center">

  <h1>ClautoHotkey</h1>

  <p>
    <strong>An AI-native AutoHotkey v2 development system — a Claude Code harness, a console-enabled engine, structured knowledge modules, and an MCP docs server</strong>
  </p>

  <p>
    <a href="https://www.autohotkey.com/docs/v2/"><img src="https://img.shields.io/badge/AutoHotkey-v2-blue?style=flat-square&logo=autohotkey&logoColor=white" alt="AHK v2"></a>
    <a href="https://opensource.org/licenses/MIT"><img src="https://img.shields.io/badge/License-MIT-green?style=flat-square" alt="MIT License"></a>
    <a href="https://github.com/TrueCrimeDev/ahk-mcp"><img src="https://img.shields.io/badge/MCP_Server-ahk--mcp-purple?style=flat-square" alt="MCP Server"></a>
  </p>

  <p>
    <a href="#the-system"><img src="https://img.shields.io/badge/The_System-1F6FEB?style=for-the-badge" alt="The System"></a>
    <a href="#the-harness"><img src="https://img.shields.io/badge/Harness-8B5CF6?style=for-the-badge" alt="Harness"></a>
    <a href="#autohotkey-console-fork"><img src="https://img.shields.io/badge/Console_Fork-F59E42?style=for-the-badge" alt="Console Fork"></a>
    <a href="#modules"><img src="https://img.shields.io/badge/Modules-0078D4?style=for-the-badge" alt="Modules"></a>
    <a href="#setup"><img src="https://img.shields.io/badge/Setup-2EA043?style=for-the-badge" alt="Setup"></a>
  </p>

</div>

---

> [!IMPORTANT]
> This is only for AHK v2. No v1 support.

ClautoHotkey is an **AI-native AutoHotkey v2 development system**. Its centerpiece is
a **Claude Code harness** that validates every `.ahk` edit, auto-loads the right rules,
and routes work to AHK-specific skills and agents — backed by a console-enabled engine,
structured knowledge modules, and an MCP docs server.

---

<div align="center">
  <h2>Install</h2>
  <p><em>Three routes. The Claude Code plugin is the one you want; OpenCode users clone.</em></p>
</div>

### As a Claude Code plugin (recommended)

```
/plugin marketplace add TrueCrimeDev/ClautoHotkey
/plugin install clautohotkey@clautohotkey
```

That's it. The skills, agents, rules and validation hooks now apply to **your** AutoHotkey
scripts wherever they live — you don't clone anything into your project, and there's
nothing to configure. On first use the harness probes the standard AutoHotkey install
locations and uses what it finds.

Point it at a specific interpreter, or opt into the +Console fork's richer diagnostics, by
dropping a `harness.env` in your own project root:

```bash
AHK_BIN_WIN="${WIN_HOME}\Documents\AutoHotkey\bin\AutoHotkey64.exe"   # empty = auto-detect
AHK_DIAG_JSON=0     # 1 only on the +Console fork
```

`${WIN_HOME}` is your Windows profile folder, so one file works on every machine;
anything that still differs goes in `harness.local.env`, read after it. Every key is
optional — see [`harness.env.example`](harness.env.example) for the full set.

### As a cloned repo

If you'd rather have the files in your tree — to edit the knowledge modules, work offline,
or vendor a pinned copy:

```bash
git clone https://github.com/TrueCrimeDev/ClautoHotkey.git
cd ClautoHotkey && ./setup.sh
```

`setup.sh` writes a `harness.env` from the example, makes the hooks executable, and tells
you what to fill in.

**Requires** Git Bash or WSL, AutoHotkey v2, and `jq` or Python 3.8+ (without `jq` the
hooks fall back to the bundled `hooks/_jqlite.py`). Python 3 also runs the module lint
and the harness checker. `./Tools/verify.sh` confirms the hooks really block a broken edit.

### In OpenCode

One line in `opencode.json` installs it from npm:

```json
{ "plugin": ["opencode-clautohotkey"] }
```

then `npx opencode-clautohotkey skills` copies the skills where OpenCode's skill tool
looks. Or clone and point OpenCode at the clone, which makes `git pull` the upgrade:

```bash
git clone https://github.com/TrueCrimeDev/ClautoHotkey.git
cd ClautoHotkey && ./opencode/install.sh            # every project
./opencode/install.sh --project ~/path/to/MyScripts  # or just one project
```

The installer adds one `plugin` entry to `opencode.json` that loads
[`opencode/clautohotkey.ts`](opencode/clautohotkey.ts) straight from the clone, and copies
the skills where OpenCode's skill tool finds them. The plugin registers the agents, turns
every skill into a `/<name>` command (`/ahk-gui`, `/ahk-fix`, `/ahk-oop`, …), and runs the
same hook scripts Claude Code runs: each `.ahk` edit is validated and a failure lands in
the tool result for the model to fix, path-scoped rules load on the first matching edit,
the interpreter guard blocks stray `AutoHotkey*.exe` runs, and v1 syntax in a prompt is
flagged. `--project` also renders an `AGENTS.md` and a `harness.env` into that project.
`git pull` is the upgrade; re-run the installer to refresh the skill copies.

Targets the OpenCode **1.x** API (tested on 1.1.25). `node opencode/selftest.mjs` drives
the plugin's hooks against a scratch project without a model. Details:
[`opencode/README.md`](opencode/README.md).

> [!NOTE]
> The knowledge modules were written and verified against the **v2.1-alpha.30 +Console
> fork**, so their examples use alpha and fork constructs freely. The `ahk-target` rule
> keeps generated code on the build *you* actually have — stock v2.0 by default, with a
> portable substitute documented for every gated construct.

---

<div align="center">
  <h2>The System</h2>
  <p><em>An AI-native AutoHotkey v2 development system — four parts that fit together.</em></p>
</div>

<div align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="Assets/system-diagram-dark.svg">
    <img src="Assets/system-diagram-light.svg" alt="Knowledge modules and the ahk-mcp docs server feed the Claude Code harness, which validates every .ahk edit against the AutoHotkey +Console fork engine." width="480">
  </picture>
</div>

| Part | What it is |
|------|-----------|
| **Tooling** — the harness (`skills/`, `agents/`, `rules/`, `hooks/`) | Claude Code hooks, rules, skills, and agents that validate every `.ahk` edit and route AHK work. Ships as an installable plugin. **The main feature.** |
| **Engine** — [AutoHotkey +Console fork](https://github.com/TrueCrimeDev/AutoHotkey) | Console-enabled AHK v2: real stdout, `Print`, `Eval`, JSON diagnostics, structured exit codes. |
| **Knowledge** — this repo's `Modules/` | The structured AHK v2 instruction set the AI reads (start with `Module_Instructions.md`). |
| **Docs server** — [ahk-mcp](https://github.com/TrueCrimeDev/ahk-mcp) | MCP server providing docs, code completion, and diagnostics. |

**New here?** Follow **[GETTING-STARTED.md](GETTING-STARTED.md)** for the zero-to-coding path.

---

<div align="center">
  <h2>The Harness</h2>
  <p><em>The main feature — a Claude Code environment that validates every edit, loads the right knowledge, and runs the tools.</em></p>
</div>

The harness auto-validates each `.ahk` edit, auto-loads the relevant rule when you touch
a matching file, and routes work to AHK-specific skills and investigation agents. See
[Install](#install) — the plugin route needs no configuration.

It lives in four directories at the repo root, which is also the plugin layout:

| Directory | Contents |
|-----------|----------|
| `skills/` | 19 skills — 9 that load a knowledge module, 10 that drive the interpreter |
| `agents/` | 9 fresh-context investigators |
| `rules/` | 11 rules: 8 injected on the first edit of a matching file, 3 reference rules the session primer points to |
| `hooks/` | 12 lifecycle hooks, wired by `hooks/hooks.json` |

A leaner, AHK-agnostic version of the same harness is published separately as
[ahk-claude-harness](https://github.com/TrueCrimeDev/ahk-claude-harness).

### Skills

Invoke with `/<name>`:

| Skill | Use it for | Skill | Use it for |
|-------|-----------|-------|-----------|
| `/ahk-gui` | GUIs, controls, dark mode | `/ahk-convert` | Convert v1 → v2 |
| `/ahk-gui-gen` | Generate a GUI from a description | `/ahk-modernize` | Upgrade outdated v2 patterns |
| `/ahk-oop` | Classes, objects, Map, properties | `/ahk-new-class` | Scaffold a new class |
| `/ahk-text` | Strings, regex, escaping, parsing | `/ahk-docs` | Search the AHK v2 docs |
| `/ahk-fix` | Diagnose errors, debug, fix | `/ahk-ref` | Broad multi-domain reference |
| `/ahk-run` | Run headlessly, capture output | `/ahk-audit-errors` | Find silent failures / empty catches |
| `/ahk-eval` | Live REPL via the fork's `repl` subcommand | `/ahk-mistakes` | Recurring mistakes from the log, recorded as lessons |
| `/ahk-com` | COM automation (Excel / WMI / events) | `/ahk-debug-dashboard` | Live debug state in a session |
| `/ahk-dllcall` | DllCall, Buffer, Struct, callbacks | `/ahk-winapi` | Messages, subclassing, DWM, WinRT |
| `/ahk-versions` | Version / portability, fork features | | |

### Agents

Fresh-context investigators — launched when a task needs its own window:

| Agent | Purpose |
|-------|---------|
| `ahk-analysis` | Code-quality, performance, and pattern analysis with recommendations |
| `ahk-context` | Project state, variable scope, and object-lifecycle tracking |
| `ahk-dependency-graph` | Parse `#Include` chains into a dependency map ("what breaks if I edit X?") |
| `ahk-uia-explorer` | Dump a window's UI Automation tree and generate interaction code |
| `ahk-orchestrator-v2` | Launch / stop / restart multiple scripts as one system |
| `ahk-profiler` | Instrument a script with timing and report the slowest methods |
| `ahk-test-generator` | Extract classes/methods and generate a test suite |
| `ahk-com-explorer` | Introspect a COM object's members; generate typed wrappers |
| `layout` | GUI layout enforcement — overlap-free mathematical positioning |

### Rules

Eight notes in `rules/` load themselves when you edit a matching file:
`ahk-v2-syntax` (any `.ahk`), `ahk-target` (keeps generated code on the build you have),
`ahk-fork-features` (any `.ahk`, on the +Console fork only), `gui-work` (GUI files, matched
by name or because the file calls `Gui(`), `lib-development` (`Lib/`), `main-script`,
`test-scripts`, and `harness-surface` (editing the harness itself: the cost order for new
instruction and the lint that must pass).

Three more are reference rules that no edit loads: `ahk-interpreter`, `demo-location` and
`no-banner-comments`. The session primer carries a line for each and the path to the full
text.

A rule's frontmatter says when it fires: `paths:` globs (matched without regard to case),
`contains:` strings looked for in the `.ahk` file being edited, and `build: fork` to keep a
rule off stock AutoHotkey.

### Hooks

Fire automatically across the Claude Code lifecycle:

| Event | Hook | What it does |
|-------|------|--------------|
| SessionStart | `ahk-session-primer` | Loads AHK context + the skill/agent routing table |
| SessionStart · compact | `post-compact-state` | After compaction: lists the scripts still running and lets the rules load again |
| UserPromptSubmit | `detect-v1-syntax` | Warns when your prompt contains AHK v1 syntax |
| PreToolUse · edit | `inject-rules` | Auto-loads the rule matching the edited file (once per session) |
| PreToolUse · Bash | `check-ahk-binary` | Blocks any AutoHotkey binary other than the configured one, including a bare name that PATH resolves elsewhere |
| PreToolUse · Bash | `check-git-account` | Opt-in guard against pushing as a blocklisted identity |
| PostToolUse · edit | `ahk-post-edit` | Syntax + runtime validation; **blocks** a broken edit, and restarts a running copy once the edit passes |
| PostToolUse · Bash | `ahk-auto-reload` | Restarts a running script that the command modified (naming a script is not enough) |
| PostToolUseFailure | `error-logger` | Appends failed interpreter runs and edits to `error-log.jsonl` (feeds `/ahk-mistakes`) |
| Stop / Notification | `session-event-logger` | Session-event logging |

(`check-ahk-connection` and `post-capture-guidance` add hints for the optional debug MCP; `_harness-env.sh` is the shared config loader every hook sources. `Tools/tests/hooks_smoke.sh` feeds every one of them a payload and checks what comes back; `Tools/tests/reload_logic.sh` does the same for the reload's PowerShell. `Tools/tests/skill_triggers.sh` sends the prompts in `skill_triggers.tsv` to a headless `claude -p` with only this plugin loaded and checks which skill each session invokes; every case is a billed session, so `--limit N` runs the first N.)

### Analysis Harness

The static-analysis core lives in `Lib/` and the tiered grading gates in
`Tools/harness/`. Everything runs on the interpreter itself — no external
toolchain. Scripts move through four tiers in order — **static → pure →
dry-run → live** — and a failed tier ends that script's branch.

The gates and the `Lib/` analysis need the **+Console fork** (v2.1-alpha.30 or
later): they are written with `#Import` and `Print` and call the fork's `check`.
On stock AutoHotkey the hooks still validate every edit; the gates do not load.

| Piece | What it is |
|-------|------------|
| `Lib/TreeSitter.ahk` | Native binding to the holy-tao tree-sitter-autohotkey grammar (`Lib/tree-sitter-ahk.dll`, x64, kept next to it) |
| `Lib/Lint.ahk` | Structural lint — empty catches, v1-isms, shape problems |
| `Lib/CodeIntel.ahk` | Scope-aware semantics: symbol table, call graph, references, plus diagnostics (`unused-function`, `undefined-call`, `property-called-as-method`, opt-in `unknown-member`) with built-in member sets read off the running interpreter |
| `Tools/harness/GateStatic.ahk` | Tier 1: fork `check` + `/validate` + Lint + CodeIntel + a v1-API scan, one NDJSON result per script |
| `Tools/harness/GatePure.ahk` + `TestKit.ahk` | Tier 2: finds a script's unit tests (`<name>.test.ahk`, `Test_<name>.ahk`, `<name>_Test.ahk`, beside it or in `Tests\`) and runs them under the shim. `TestKit` (`Assert.ahk` alias) is the assertion library |
| `Tools/harness/GateDryRun.ahk` + `DryRunShim.ahk` + `ShimRun.ahk` | Tier 3: runs each candidate **in place** with the shim injected — input, windows, messages, `Gui`, dialogs, hotkeys, `Run`, `Shutdown`, and file/registry/download writes are recorded instead of performed; `FileOpen` writes go to a sink; risky `DllCall`/`ComObject` targets get stand-ins — inside a kill-on-close job with a memory cap, while a window watch and a clipboard guard catch what no shadow can. A candidate that uses `#Import`, `#Module` or an `Import` statement is refused, not run: module code calls the real built-ins past the shim |
| `Tools/harness/GateLive.ahk` | Tier 4: an adapter over [ahkh](https://github.com/owhs/AHKTestHarness)'s hidden desktop, pinned to the same interpreter and serialised by lock. Reports `error` (never `pass`) until ahkh is built and `AHKH_HOME` points at it |
| `Tools/harness/HarnessCore.ahk` | The shared result emitter plus the containment every tier uses: job objects, file-backed stdio, deadlines, the window watch and the clipboard guard |
| `Tools/harness/CheckResults.py` | Drops empty, timed-out, contradictory and malformed results before synthesis; reports scripts with no unit tests and, given `--expect-tiers` and `--expect-count`, scripts that stopped short of a tier without failing or never got a row |
| `Tools/harness/Report.py` | SARIF 2.1.0, JUnit XML, GitHub annotations or Markdown, with baselines that survive line shifts |
| `Tools/harness/Reduce.ahk` | Delta-debugs a failing script down to the fewest lines that still fail the same way |
| `Tools/harness/SelfTest.ahk` | `--run` proves the harness works on this machine: every gate against canaries with known verdicts, including that their attempted side effects never landed |
| `Tools/harness/CONTRACT.md` | The result schema every tier obeys |
| `Tools/harness/ADAPT.md` | How the harness improves from evidence: propose, probe, compose over the runway benchmark, with lessons as the library |
| `Tools/lint_harness.py` | Validates the harness tree itself: skill and agent wiring, hook scripts that exist, rule paths, lesson fields, the counts in the docs and on the Pages site, and the always-on budget |
| `Tools/lessons.py` | The lesson library under `lessons/`: `propose` turns the error log into candidate rows, `add` refuses an entry without cue, lesson, evidence and confidence, `index` rebuilds `lessons/INDEX.md` |

```bash
AutoHotkey64.exe Tools/harness/GateStatic.ahk MyScript.ahk        # tier 1
AutoHotkey64.exe Tools/harness/GatePure.ahk MyScript.ahk          # tier 2
AutoHotkey64.exe Tools/harness/GateDryRun.ahk MyScript.ahk        # tier 3
AutoHotkey64.exe Tools/harness/SelfTest.ahk --run                 # prove the gates on this machine
python Tools/harness/CheckResults.py results.ndjson --out clean.ndjson
python Tools/harness/Report.py clean.ndjson --format sarif --out results.sarif
```

Gates exit `0` when every script passes, `1` on failure, `2` on usage error.
A parse failure ends that script's branch — later checks record `"skipped"`,
never a silent zero. Relative script paths resolve against the directory you
ran the command from. From PowerShell, pipe a gate's output
(`... | Set-Content results.ndjson`): the fork is a GUI-subsystem exe, and a
plain `>` redirect returns before it has run. Details: `Tools/harness/CONTRACT.md`.

### Commands

Slash commands in `commands/`:

| Command | What it does |
|---------|--------------|
| `/prime-ahk` | Prime AHK project context — recent work, running scripts, modified files, recent failures |

ClautoHotkey has no planning workflow of its own. For brainstorm, plan, execute and
review, install [superpowers](https://github.com/obra/superpowers) next to it:
superpowers supplies the process skills, ClautoHotkey the AHK knowledge and the edit
validation.

---

<div align="center">
  <h2>AutoHotkey Console Fork</h2>
  <p><em>The recommended interpreter — console-enabled AHK v2 for AI workflows.</em></p>
</div>

The harness is built around the **[AutoHotkey v2 +Console fork](https://github.com/TrueCrimeDev/AutoHotkey)**,
a console-enabled build that makes AHK far more AI-friendly:

- **Real stdout/stderr + `Print(fmt, vals*)`** — scripts emit output an AI reads directly, no GUI round-trip.
- **`Eval(expr)`** — runtime expression evaluator; the fork's `repl` subcommand wraps it in a
  persistent stdin/stdout session, which is what the `/ahk-eval` skill drives.
- **JSON diagnostics** (`check /Diag=json`) — structured syntax errors the post-edit hook parses.
- **Structured crash logs + exit codes** — `/CrashLog`, exit `130` on Ctrl+C, and more.

Build it from source (branch `alpha`), point `AHK_BIN_WIN` at it, and set `AHK_DIAG_JSON=1`.
Stock AutoHotkey v2 also works — the harness falls back to `/validate` — but without `Print`/`Eval` or JSON diagnostics.

**Command-line modes**

| Mode | Command |
|------|---------|
| Standard run | `AutoHotkey64.exe script.ahk` |
| Debugger | `AutoHotkey64.exe /Debug script.ahk` |
| Headless error output | `AutoHotkey64.exe /ErrorStdOut script.ahk` |
| Hard headless | `AutoHotkey64.exe /Headless script.ahk` |
| JSON diagnostics | `AutoHotkey64.exe /Headless /Diag=json script.ahk` |
| Colored errors | `AutoHotkey64.exe /ErrorStdOut:color script.ahk` |
| Encoding override | `AutoHotkey64.exe /ErrorStdOut=UTF-8 script.ahk` |
| Check (syntax only) | `AutoHotkey64.exe check script.ahk` (or `/Check script.ahk`) |
| Test | `AutoHotkey64.exe test script.ahk` (or `/Test script.ahk`) |

---

<div align="center">
  <h2>Setup</h2>
</div>

```bash
git clone https://github.com/TrueCrimeDev/ClautoHotkey.git
```

| Requirement | For |
|-------------|-----|
| AutoHotkey v2 (the [+Console fork](https://github.com/TrueCrimeDev/AutoHotkey) recommended) | Running and validating scripts |
| [Claude Code](https://claude.com/claude-code) | The harness — hooks, skills, agents |
| Git Bash or WSL, plus `jq` or Python 3.8+ | The harness hooks (written in bash; the bundled jqlite stands in for `jq`) |
| Node.js | Optional — the [ahk-mcp](https://github.com/TrueCrimeDev/ahk-mcp) docs server |

Then follow **[GETTING-STARTED.md](GETTING-STARTED.md)** for the full zero-to-coding path.

---

<div align="center">
  <h2>Modules</h2>
  <p><em>The knowledge the AI reads. All modules live in <code>Modules/</code>. Start with <strong>Module_Instructions.md</strong>, then reference others by keyword.</em></p>
</div>

| Keyword | Module | Covers |
|---------|--------|--------|
| class, inheritance | `Module_Classes.md` | OOP, meta-functions, factory/observer patterns |
| object, HasProp | `Module_Objects.md` | Object hierarchy, descriptors, method binding |
| array, collection | `Module_Arrays.md` | 1-based indexing, functional patterns, sorting |
| gui, window, dialog | `Module_GUI.md` | GUI construction, ListView/TreeView, resize |
| error, try, catch | `Module_Errors.md` | Error hierarchy, diagnostics, custom exceptions |
| map, data, storage | `Module_DataStructures.md` | Array vs Map, nested structures, safe access |
| string, regex | `Module_TextProcessing.md` | String ops, regex, escapes, continuations |
| property, DefineProp | `Module_DynamicProperties.md` | Descriptors, closures, computed properties |
| prototype, ObjSetBase | `Module_ClassPrototyping.md` | Runtime class creation, decorators |
| escape, backtick | `Module_Escapes.md` | Quote/regex/path escaping rules |
| dllcall, buffer, struct | `Module_DllCall.md` | Native calls, marshalling, CallbackCreate |
| com, Excel, WMI | `Module_COM.md` | IDispatch automation, events, SafeArrays, ComCall |
| onmessage, subclass, WinRT | `Module_WinAPI.md` | Messages, subclassing, owner-draw, DWM, WinRT |
| version, fork, portable | `Module_Versions.md` | v2.0 / alpha / fork matrix + portable fallbacks |
| standards, syntax, keywords | `Module_Instructions.md` | Baseline standards and the keyword reference |

Additional modules in `Modules/Supplemental/`.

---

<div align="center">
  <h2>Showcase</h2>
  <p><em>GUIs built with this harness.</em></p>
  <h3>WinUI3 in AHK v2</h3>
</div>

**[WinUI3](https://github.com/TrueCrimeDev/WinUI3)** puts native WinUI3 controls in
AutoHotkey v2 via XAML Islands and direct WinRT interop. It was developed end-to-end
inside ClautoHotkey's harness: every edit validated on save against the +Console fork,
GUI work auto-routed through the `gui-work` rules and skills, and each window
screenshot-reviewed by the AI itself via `Tools/CaptureWindow.ahk`.

<table>
  <tr>
    <td align="center"><strong>Toolkit Showcase — DataTable</strong></td>
    <td align="center"><strong>Acrylic + Dark Mode Split</strong></td>
  </tr>
  <tr>
    <td><img src="https://github.com/TrueCrimeDev/WinUI3/raw/main/Toolbar.png" alt="Toolkit Showcase with a sortable DataTable" width="450"></td>
    <td><img src="https://github.com/TrueCrimeDev/WinUI3/raw/main/Split.png" alt="DWM Acrylic backdrop beside an opaque dark surface" width="450"></td>
  </tr>
  <tr>
    <td align="center"><strong>SettingsCard</strong></td>
    <td align="center"><strong>TabbedCommandBar</strong></td>
  </tr>
  <tr>
    <td><img src="https://github.com/TrueCrimeDev/WinUI3/raw/main/Settings.png" alt="SettingsCard page with grouped options" width="450"></td>
    <td><img src="https://github.com/TrueCrimeDev/WinUI3/raw/main/CommandBar.png" alt="CommandBar organized in switchable tabs" width="450"></td>
  </tr>
</table>

<div align="center">
  <h3>Dark Mode Win32</h3>
  <p><em>Classic Win32 controls, fully dark-themed by <a href="https://github.com/TrueCrimeDev/DarkMode">DarkMode</a> a standalone library, not bundled here.</em></p>
</div>

<table>
  <tr>
    <td align="center"><strong>Modular Dark Mode System — Blue preset</strong></td>
    <td align="center"><strong>Pipeline Monitor</strong></td>
  </tr>
  <tr>
    <td><img src="https://github.com/TrueCrimeDev/DarkMode/raw/main/screenshots/DarkModeModular_Fable_Blue.png" alt="Full dark control set: menu bar, ListView, TreeView, tabs, DatePicker, and MonthCal in the Blue preset" width="450"></td>
    <td><img src="https://github.com/TrueCrimeDev/DarkMode/raw/main/screenshots/App_PipelineMonitor.png" alt="Dark pipeline monitor streaming command output" width="450"></td>
  </tr>
  <tr>
    <td align="center"><strong>DarkPropertyGrid</strong></td>
    <td align="center"><strong>DarkRichEdit</strong></td>
  </tr>
  <tr>
    <td><img src="https://github.com/TrueCrimeDev/DarkMode/raw/main/screenshots/App_PropertyGrid.png" alt="Editable property grid with change log" width="450"></td>
    <td><img src="https://github.com/TrueCrimeDev/DarkMode/raw/main/screenshots/App_RichEdit.png" alt="Styled RichEdit log with palette swap" width="450"></td>
  </tr>
</table>

---

<div align="center">
  <h2>Contributing</h2>
  <p>Contributions welcome. Also check out the <a href="https://github.com/TrueCrimeDev/ahk-mcp">AHK MCP Server</a>.</p>
</div>

---

<div align="center">
  <h2>Credits</h2>
  <p>
    <a href="https://www.autohotkey.com/docs/v2/">AHK v2 Docs</a> &bull;
    <a href="https://github.com/G33kDude">g.ahk</a> &bull;
    <a href="https://github.com/Descolada">Descolada</a> &bull;
    <a href="https://github.com/The-CoDingman">Panaku</a> &bull;
    <a href="https://github.com/0w0Demonic/AquaHotkey.git">0w0Demonic</a>
  </p>
</div>
