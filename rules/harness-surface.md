---
paths:
  - "CLAUDE.md"
  - "skills/**"
  - "agents/**"
  - "rules/**"
  - "hooks/**"
  - "commands/**"
  - "lessons/**"
---

# Editing the harness itself

You are changing what every later session sees. Each component has a different cost:

| component | in context | cost |
|---|---|---|
| `CLAUDE.md`, rules whose paths match any `.ahk` | every session, every edit | paid on every run |
| `rules/` with narrow paths | first edit of a matching file | paid when it fires |
| `skills/` | when invoked | nothing until used |
| `agents/` | its own context window | a boot cost per launch |
| `hooks/` | inside the tool loop | cannot be skipped; no context cost |
| `Tools/` scripts | on demand | none |

Where new instruction goes, in this order: a **hook** for a mechanical check the model could otherwise skip; a **script** for a deterministic operation that keeps being hand-rolled; a **skill** for a procedure with a recognisable trigger; an **agent** for a bounded investigation whose input is large and whose answer is small; **always-on text** last, only for a short rule that applies to every run. If you add always-on text, cut something to pay for it.

Change only what evidence argues for: a `lessons/` entry, error-log rows, or a run that went wrong. No evidence, no change; leaving the tree as it is counts as an answer.

Before finishing, `python Tools/lint_harness.py` must report no errors. It checks that each skill's name matches its directory and is advertised, that the session primer routes every skill and agent, that every script a hook or skill names exists, that each rule has a trigger (`paths:` or `contains:`) or is named by the primer, that lessons carry cue, lesson, evidence and confidence, and that the counts quoted in the docs match the tree.

A hook that reads a field the host does not send, or answers in a shape the host drops, passes that lint and does nothing in every session. After touching `hooks/`, run `bash Tools/tests/hooks_smoke.sh`: it feeds each hook the payload Claude Code sends and checks what comes back.

A skill's `description` decides whether a session ever opens it, and no lint can tell whether it works. Before and after changing one, run `bash Tools/tests/skill_triggers.sh` (billed per case; `--limit N` runs the first N of `skill_triggers.tsv`) and keep the change only if the trigger rate holds or improves. A skill, agent or command that names a module over 20 KB says to read it by section; the lint enforces it.

A change that comes out of a mistake gets a lesson (`python Tools/lessons.py add ...`, format in `lessons/INDEX.md`). A recurring error whose cause is not verified stays a `Tools/lessons.py propose` row, not a lesson.
