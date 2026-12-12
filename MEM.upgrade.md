# MEM Upgrade Guide

This file describes operational steps for upgrading an existing MEM knowledge base from one MEM version to another.

## Upgrade Order

Apply upgrades sequentially, one version step at a time, in ascending version order.

For MEM versions using `MAJOR.MINOR.BUILD`:

1. apply all missing BUILD upgrades within the current MINOR;
2. then apply each missing MINOR upgrade in order;
3. then apply MAJOR upgrades in order.

Do not skip intermediate upgrade notes unless the target upgrade explicitly says it supersedes earlier steps. "Prose
hops in a run", below, says which actions of the older hops a newer core supersedes.

Before applying an upgrade, identify the current local MEM version and the target MEM version. After applying an upgrade, update links and indexes touched by the migration.

## Documented baseline

**1.0.4 is the earliest documented baseline.** Upgrade notes exist from 1.0.3 onwards; there are none for
1.0.0 through 1.0.2. A knowledge base on a base earlier than 1.0.3 should be re-initialized against the current
MEM version rather than migrated step by step.

## Running an upgrade

Hops up to `1.2.3 -> 1.2.4` are prose: apply their **Required actions** as written, except where "Prose hops in a run"
below says a newer core supersedes them. From `1.2.4 -> 1.3.0` a hop is a list of **steps**, and an extension's
`UPGRADE.md` uses the same format. `MEM.md`, "Upgrade steps and ledgers",
defines the ledgers and when a plan is built; this section defines the steps and the run. Continuous duties — keeping
this checkout's row in `projects.md`, merging the legacy machine file — are not steps: `MEM.md`, "Machine base",
defines them.

### Steps

Each step is a heading that begins with its id, followed by bold-label fields:

```markdown
#### core/1.3.0/example — What the step does

- **scope**: host
- **applies if**: the condition under which the step concerns this KB or machine
- **done when**: the state that proves it applied
- **after**: core/1.3.0/other-step
- **asks**: no
- **blocked if**: a condition that suspends it, with the reason to show
- **action**: what to do.
- **verify**: the check that proves it worked.
```

| Field | Meaning |
|---|---|
| id | `<owner>/<version>/<step>[/<param>]` — owner `core` or an extension id. Stable: it is the ledger key. `<param>` makes one instance per source, such as one per host |
| scope | `project` · `host` · `checkout` — selects the ledger, see `MEM.md` |
| applies if | False → the result is `not-applicable` |
| done when | Every step is **idempotent**: run on a done state, it changes nothing |
| after | Steps that must be `done` first; otherwise this one stays pending |
| asks | `no` — listed in the plan and run with "apply all"; `yes` — needs the user's approval in the plan; `answer` — needs a value, asked in the same round |
| blocked if | Optional. While true, the step is `blocked` and shown with its reason |
| action / verify | What to do, and the check that proves it. A failed check makes the result `failed` |

### Results

| Result | Meaning | Pending |
|---|---|---|
| `done` | applied **and verified** | no — skipped from then on |
| `failed: <reason>` | attempted, not verified | **yes**, even at an unchanged version |
| `deferred` | the user chose "later" | **yes**; offered at most once per session |
| `declined` | the user refused | no — a decision, kept. The change is **not** applied, so the steps after it are not applied either; offered again only on request |
| `blocked: <reason>` | `blocked if` holds | **yes**; re-checked at every plan |
| `not-applicable` | `applies if` is false | re-evaluated at every plan |

A hop is complete for a scope when each of its steps is `done`, `declined` or currently `not-applicable`. A complete
hop is not read again.

### Ledgers

`MEM.upgrades.md` (project scope, in `KB_ROOT`, committed) and `~/.mem/hosts/<hostname>/upgrades.md` (host and
checkout scope) share one format:

```markdown
# MEM upgrades

| key | value |
|---|---|
| planned | core 1.3.0, mem-toolbox 1.1.0 |

| step | result | date |
|---|---|---|
| core/1.3.0/project-id | done | 2026-11-08 |
```

In the host ledger a checkout-scope step is keyed `<step id>@<checkout>`. Every ledger write uses the script in
`MEM.md`, "Writing shared files": `create` with the skeleton above, then one `row` per result. New rows are appended,
so two clones recording steps conflict in git; `MEM.md` gives the rule that resolves it.

### Prose hops in a run

A prose hop between the `planned` core version and the installed one is **one plan item**, applied in version order
before the step hops, and recorded as one ledger row keyed `core/<version>/hop`, where `<version>` is the hop's target
version (`core/1.2.1/hop` for `1.2.0 -> 1.2.1`). Its result is `done` when every action that still applies is in place,
`deferred` or `declined` as the user chooses for the actions that need approval, and `failed` when a check fails. A
knowledge base with no ledger yet plans from the version its `MEM.md` reported before the update.

The installed core is usually newer than the hop — `MEM.md` is replaced first, and a partial upgrade can leave older
hops for a later session. Apply a prose hop **against the installed versions**:

- **Never install an older `MEM.md`.** "Replace `MEM.md` with version X" is satisfied by the installed core: skip it.
- **Extensions go to the version the manifest lists now.** An action that updates an extension to an intermediate
  version proposes, once, the update to the current one; its follow-up actions (re-running a setup, the answers it
  reuses) apply to that version as its own `index.md` describes. Clean-up of what an older version left behind — a
  renamed catalogue entry to delete, a section to rename — still applies.
- **Machine facts belong to the machine base.** Under core 1.3.0 or later, skip every action that creates, imports
  into, keeps or asks questions for a per-knowledge-base host file or the legacy machine file:
  `extensions/mem-toolbox/custom/installed/<host>.md` (`1.1.3 -> 1.1.4`, `1.2.0 -> 1.2.1`), `~/.mem/mem-toolbox/host.md`,
  `extensions_mem_toolbox_kb_copy`, the tools-root and source-control questions. `core/1.3.0/host-tree`,
  `core/1.3.0/machine-summary` and the `UPGRADE.md` of `mem-toolbox` 1.1.0 supersede them, and a later session must not
  recreate what they removed.
- **Everything else applies as written**, read against the installed core: where the hop and the installed `MEM.md` or
  extension disagree, the installed text wins; an action whose result is already in place changes nothing. A
  configuration key a later hop removes is not added.
- **Verification** checks only what the installed versions still define: a check of `MEM.md`'s version is met by any
  later version, and checks on superseded files are skipped.

### The run

1. **Plan** — the candidates are: every prose hop and every step of every step hop between the `planned` versions and
   the installed ones, core and extensions; **every step or prose hop recorded `failed`, `deferred` or `blocked`,
   whatever its version**; and, when a reconciliation asked for the plan, every instance of that extension's
   parameterised steps with no row yet. Drop `done` and `declined`; evaluate `applies if` and `blocked if`; order
   prose hops by version, then steps by `after`.
2. **Confirm once** — automatic steps, steps needing approval, blocked steps with their reason, steps done elsewhere;
   apply all, choose, or later. Values for `asks: answer` steps are asked in the same round.
3. **Apply** in order; **verify** each; **record** each result as soon as it is known, so that an interrupted run
   resumes from the ledgers.
4. **Close** — set `planned` to the installed versions in both ledgers, last. Pending rows keep triggering a plan on
   their own, so nothing else has to be counted; a run interrupted before this point is planned again from the old
   versions, and its recorded results are skipped.
5. **Report** — the daily log line defined in `MEM.md`.

## 1.5.0 -> 1.5.1

### Summary

mem-guard 1.5.1 fixes what a review of 1.5.0 found. `uninstall-repo` in a linked worktree took the shared hooks out of
every checkout while the list kept them: it now names the worktrees that lose the guard and forgets them all.
`uninstall` deleted the script even when a settings file could not be changed, leaving hooks that ran a missing file:
it now reports the file, exits 1 and keeps the script; likewise `uninstall-repo` and `uninstall-template` keep a
folder's script copy, its list entry and `init.templateDir` while a hook there could not be taken out. A settings file that cannot be read or written is reported as
such, no longer taken for a missing Python. A global `core.hooksPath`, which every repository uses, gets the guard only
with `--template`. A copy of the script with `CRLF` line endings runs under any `sh`. The steps of `1.4.2 -> 1.5.0`
are corrected: `guard-machine` also covers a machine without the guard, is done only when `check --machine` agrees
with the version, and dropping the guard gives commands that work with the script core 1.4.2 left on the machine.

### Required actions

- Replace `MEM.md` with version 1.5.1, update mem-guard from the manifest where it is installed, then run the steps
  below as described in "Running an upgrade".
- Where `1.4.2 -> 1.5.0` has not run yet, it runs first, with its corrected steps.

### Configuration changes

None.

### Steps

#### core/1.5.1/guard-machine — Refresh this machine's guard

- **scope**: host
- **applies if**: mem-guard is `active` in this project and `~/.mem/guard/mem-guard.sh` exists
- **done when**: `sh ~/.mem/guard/mem-guard.sh version` prints the version of `extensions/mem-guard/index.md`, **and**
  `sh ~/.mem/guard/mem-guard.sh check --machine` reports nothing missing beyond a setting the user left switched off
  and the Codex trust that only the user gives. The version alone does not prove it: `install` copies the script
  first, so an install that failed afterwards — a hooks file that is not valid JSON — leaves the new version in place
  with the hooks missing, and the step must run again
- **asks**: yes
- **action**: from `KB_ROOT`, run `sh extensions/mem-guard/runner/mem-guard.sh install`, with no option: it keeps the
  earlier answers. When it exits 1, the result is `failed` with what it reported; show it to the user. When a global `core.hooksPath` holds the guard's hooks — 1.5.0 put them there without asking — say
  that they act in every repository, and that `uninstall-template` takes them out if the user does not want that.
  Hooks copied into repositories are refreshed by the next session check there.
- **verify**: `sh ~/.mem/guard/mem-guard.sh check --machine` reports nothing missing beyond a setting the user left
  switched off and the Codex trust that only the user gives.

### Verification

- `MEM.md` reports 1.5.1.
- With mem-guard `active`: `extensions/mem-guard/index.md` reports 1.5.1, and `sh ~/.mem/guard/mem-guard.sh version`
  prints it.

## 1.4.2 -> 1.5.0

### Summary

"The guard becomes an extension". The agent-credit guard that core 1.4.2 installed on every machine and in every
repository is now the optional extension `mem-guard`: nothing is installed unless the user chooses it, the git
template is offered instead of assumed, a setting that switches every hook off is set back on only when the user
agrees, the session check looks after a repository only where the guard belongs, and `uninstall` takes it all out. The
rule itself stays in the core: `MEM.md`, "Agent credit". See `extensions/mem-guard/index.md`.

### Required actions

- Replace `MEM.md` with version 1.5.0, then run the steps below as described in "Running an upgrade".
- Under core 1.5.0 or later, the steps of `1.4.1 -> 1.4.2` that have not run are `not-applicable`: the steps below
  take their place.

### Configuration changes

- Removed `mem_guard_url`: mem-guard's files come from the manifest, like every extension's.
- Removed the core command `MEM GUARD`: it is mem-guard's command now, with the subcommands `CHECK`, `INSTALL`,
  `REMOVE`.

### Steps

#### core/1.5.0/guard-config — Remove `mem_guard_url`

- **scope**: project
- **applies if**: `MEM.config.md` sets `mem_guard_url`
- **done when**: it does not
- **asks**: no
- **action**: remove the line.
- **verify**: the key is absent.

#### core/1.5.0/guard-extension — Keep or drop the guard, now an extension

- **scope**: project
- **applies if**: `EXT.md` does not register `mem-guard` under any status, and the guard was in use: a ledger records a
  `core/1.4.2/guard-*` step `done`, `~/.mem/guard/mem-guard.sh` exists, or a repository of the project has the
  guard's hooks. Otherwise the catalogue offer proposes mem-guard like any extension new to the manifest
- **done when**: `EXT.md` registers `mem-guard`, `active` or `declined`
- **asks**: yes
- **action**: say that the guard core 1.4.2 installed is now the optional extension `mem-guard`, and that nothing of it
  changes until the user chooses:
  - **keep** — install mem-guard from the manifest, with the confirmation "Installing an extension from the manifest"
    requires, naming `runner/mem-guard.sh` as executable; it needs `extensions_allow_executable_content: true`, so when
    that is false explain it and ask to enable it, and on a refusal treat the answer as drop. Register it `active`.
  - **drop** — register it `declined`. The machine still runs the script core 1.4.2 installed, which has no
    `uninstall` and puts the hooks back into every repository at session start; and with the extension declined, the
    knowledge base gets no copy of the new one. So download `extensions/mem-guard/runner/mem-guard.sh` from the
    distribution the manifest comes from (under `src/`, beside the manifest) into a temporary folder outside the
    repository — it is run once, not installed — and give the user the commands to run with it, from
    `extensions/mem-guard/index.md`, "Removing" (the agent hooks refuse an agent's `uninstall`). Ask whether another
    project on this machine keeps the guard — the agent hooks serve every project on it:
    - **no** — `sh <file> uninstall <repository>...`, naming each repository of the project: core 1.4.2 kept no list
      of the repositories it set up, so `uninstall` alone would leave their hooks;
    - **yes** — `sh <file> install-machine` first, which brings the machine to the extension's script, whose session
      check leaves a project that declined it alone, then `sh <file> uninstall-repo <repository>...`.
- **verify**: `EXT.md` registers `mem-guard`; when `active`, `extensions/mem-guard/index.md` reports 1.5.0.

#### core/1.5.0/guard-machine — Bring this machine's guard to the extension

- **scope**: host
- **applies if**: mem-guard is `active` in this project
- **done when**: `sh ~/.mem/guard/mem-guard.sh version` prints the version of `extensions/mem-guard/index.md`, and
  `sh ~/.mem/guard/mem-guard.sh check --machine` reports nothing missing beyond a setting the user left switched off
  and the Codex trust that only the user gives — the version alone does not prove it, see `core/1.5.1/guard-machine`
- **after**: core/1.5.0/guard-extension
- **asks**: yes
- **action**: from `KB_ROOT`, run `sh extensions/mem-guard/runner/mem-guard.sh install`, with no option: a git
  template that 1.4.2 set up stays, kept current, and no setting is switched back on. The hook commands keep their
  path, so Codex keeps trusting them. Say that the template is optional from now on, and that the user removes it with
  `uninstall-template` if they do not want it. When this machine has no `~/.mem/guard/mem-guard.sh` — a machine 1.4.2
  never reached, or one where the guard was removed — this is the guard's first install here: show the confirmation
  of `extensions/mem-guard/index.md`, "Installing", with its two questions, and add the options the user chooses. A
  refusal is `declined`, and `core/1.5.0/guard-repositories` is not applied either.
- **verify**: `sh ~/.mem/guard/mem-guard.sh check --machine` reports nothing missing beyond a setting the user left
  switched off and the Codex trust that only the user gives.

#### core/1.5.0/guard-repositories — Refresh the git hooks in this checkout

- **scope**: checkout
- **applies if**: mem-guard is `active` in this project, and no committed `MEM.config.md` of the repository sets
  `agent_credit: true`
- **done when**: `sh ~/.mem/guard/mem-guard.sh check <repository>...` reports `ok` for the git hooks of each repository
- **after**: core/1.5.0/guard-machine
- **asks**: no
- **blocked if**: a repository's hooks folder is versioned in its working tree (local `core.hooksPath`): adding the
  guard there changes the project for everyone, so the user decides
- **action**: run `sh ~/.mem/guard/mem-guard.sh install-repo` on the repository containing `KB_ROOT` and on every other
  repository of the project, so that `uninstall` will find them.
- **verify**: the check reports `ok` for each repository.

### Verification

- `MEM.md` reports 1.5.0, and `MEM.config.md` does not set `mem_guard_url`.
- `EXT.md` registers `mem-guard`, `active` or `declined`.
- With mem-guard `active`: `sh ~/.mem/guard/mem-guard.sh check` exits 0, or lists only what the user declined or what
  is blocked.

## 1.4.1 -> 1.4.2

> Superseded by `1.4.2 -> 1.5.0` for a knowledge base that has not run these steps: under core 1.5.0 or later they
> are `not-applicable`, and the guard is the extension `mem-guard`.

### Summary

"Agent credit guard". `agent_credit: false` is enforced, not only stated: `mem-guard.sh`, published beside `MEM.md`
at `mem_guard_url`, installs git hooks, agent hooks and instruction blocks that refuse a line crediting an AI agent,
model or tool. See "Agent credit" and "Agent credit guard" in `MEM.md`.

### Required actions

- Replace `MEM.md` with version 1.4.2, then run the steps below as described in "Running an upgrade".
- Add `mem_guard_url` to `MEM.config.md` only if the project already lists the other URLs explicitly; the default
  applies otherwise.

### Configuration changes

- Added `mem_guard_url`, default `https://raw.githubusercontent.com/Ryadel/MEM/main/src/guard/mem-guard.sh`.

### Steps

#### core/1.4.2/guard-script — Fetch the guard

- **scope**: host
- **applies if**: always. The two steps after it need it `done`, so a machine that already has the right script
  records it `done` with nothing to do, never `not-applicable`
- **done when**: it exists, and `sh ~/.mem/guard/mem-guard.sh version` prints `MEM.md`'s version
- **asks**: no
- **action**: when the script is missing or its `MEM_GUARD_VERSION` differs from `MEM.md`'s version, download
  `mem_guard_url` to a temporary file under `~/.mem/guard/`, check that it starts with `#!/bin/sh`
  and that its `MEM_GUARD_VERSION=` line carries `MEM.md`'s version, then move it to `~/.mem/guard/mem-guard.sh`
  with `LF` line endings. When the download fails, the result is `failed` with the reason, and no file is replaced.
- **verify**: `sh ~/.mem/guard/mem-guard.sh version` prints `mem-guard` followed by `MEM.md`'s version.

#### core/1.4.2/guard-machine — Install the guard on this machine

- **scope**: host
- **applies if**: always
- **done when**: `sh ~/.mem/guard/mem-guard.sh check --machine` exits 0
- **after**: core/1.4.2/guard-script
- **asks**: yes
- **action**: show what `install-machine` changes — `init.templateDir` in the global git configuration (only when not
  set already; otherwise the hooks go into the template that is set), the hook settings of each client installed
  (Claude Code `settings.json`, Codex `hooks.json`, Factory Droid, Qwen Code, Cursor `hooks.json`, the OpenCode and
  Kilo Code plugins), each client's global instruction file, the notes in Claude Code's project memories — and, after
  approval, run `sh ~/.mem/guard/mem-guard.sh install-machine`. Name in the plan any setting that switches every hook
  off — `disableAllHooks: true` in Claude Code's or Factory Droid's settings, `[features] hooks = false` in Codex's
  `config.toml` — since the install sets it back on. A client's hooks file that is not valid JSON, or a machine
  without Python 3, is reported and makes the install exit 1, and that client's hooks are added by hand as
  "Agent credit guard" describes.
  Remove hand-made hooks and instruction lines that did the same job, after showing them, once the guard's are in
  place. Codex asks the user to trust a new hook (`/hooks`): say so.
- **verify**: `sh ~/.mem/guard/mem-guard.sh check --machine` exits 0.

#### core/1.4.2/guard-repositories — Install the git hooks in this checkout

- **scope**: checkout
- **applies if**: no committed `MEM.config.md` of the repository sets `agent_credit: true`
- **done when**: `sh ~/.mem/guard/mem-guard.sh check <repository>...` reports `ok` for the git hooks of each repository
- **after**: core/1.4.2/guard-script
- **asks**: no
- **blocked if**: a repository's hooks folder is versioned in its working tree (local `core.hooksPath`): adding the
  guard there changes the project for everyone, so the user decides
- **action**: run `sh ~/.mem/guard/mem-guard.sh install-repo` on the repository containing `KB_ROOT` and on every other
  repository of the project — the code repositories of a `mem-workspace` layout included. Hooks already there keep
  running.
- **verify**: the check reports `ok` for each repository, and a test message crediting an AI is refused:
  `printf 'x\n\nGenerated with Claude Code\n' > <tmp> && sh <hooks>/mem-guard.sh commit-msg <tmp>` exits 1.

#### core/1.4.2/guard-project-files — Put the rule in the project's instruction files

- **scope**: project
- **applies if**: the repository has one of `CLAUDE.md`, `AGENTS.md`, `GEMINI.md`, `QWEN.md`,
  `.github/copilot-instructions.md`, `.windsurfrules` or a `.cursor/rules/` folder, and no `MEM.config.md` sets
  `agent_credit: true`
- **done when**: each of them carries the guard's rule block at its top
- **asks**: yes
- **action**: run `sh ~/.mem/guard/mem-guard.sh install-project`, show the diff, and commit it with the knowledge base
  changes of the upgrade.
- **verify**: `sh ~/.mem/guard/mem-guard.sh check` reports no missing rule.

### Verification

- `MEM.md` reports 1.4.2.
- `sh ~/.mem/guard/mem-guard.sh check` exits 0, or lists only what the user declined or what is blocked.
- `MEM.upgrades.md` records `core/1.4.2/guard-project-files`; the host ledger records the host and checkout steps.

## 1.4.0 -> 1.4.1

### Summary

Corrections to "Text files" and "Text file conventions" after review: Python must pass `newline=""` when reading as
well as writing; `sed -i` in Git for Windows' shell drops `CR`; the normalization stages `.gitattributes` and
`.editorconfig` explicitly, since `git add --renormalize` stages only tracked files; `.editorconfig` repeats the
`.gitattributes` exceptions; the recorded state gains **pending**, so a postponed normalization is not lost. The step
`core/1.4.0/text-files` was corrected in place for the same reason.

### Required actions

- Replace `MEM.md` with version 1.4.1. No steps: `core/1.4.0/text-files` is re-planned from its `deferred` row with
  the corrected definition. If the ledger records it `not-applicable` while the "Text files" section records no final
  state, plan it again.
- A normalization committed under 1.4.0: if `.gitattributes` or `.editorconfig` is untracked (`git status` shows
  `??`), propose committing it; if `.editorconfig` lacks the exception sections, propose adding them.

### Configuration changes

- None.

### Verification

- `MEM.md` reports 1.4.1.

## 1.3.0 -> 1.4.0

### Summary

"Text files". The agent keeps each file's line endings, BOM and encoding while it edits, and the project is offered a
lasting fix: `.gitattributes` and `.editorconfig` that its own tools enforce, and a one-time normalization commit. See
"Text files" and "Text file conventions" in `MEM.md`.

### Required actions

- Replace `MEM.md` with version 1.4.0, then run the step below as described in "Running an upgrade".

### Configuration changes

- None.

### Steps

#### core/1.4.0/text-files — Check and record the text-file conventions

- **scope**: project
- **applies if**: `conventions/coding-style.md` has no "Text files" section, or the section's state is **pending**
- **done when**: the section records a final state: **normalized** with the commit, **nothing to fix**, or **declined**
- **asks**: yes
- **action**: run the check in "Text file conventions" on each repository of the project and show its outcome. When it
  finds something to fix, propose the normalization as that section describes. Record the outcome in
  `conventions/coding-style.md`, creating the file if needed. If the user postpones it, or work in progress is
  uncommitted, record the state **pending** and the step `deferred`: the step is planned again, and still applies,
  until the state is final.
- **verify**: the section records a final state. After a normalization, `.gitattributes` and `.editorconfig` are in
  the commit, and `git ls-files --eol` lists no `i/crlf` or `i/mixed` file outside the exceptions it declares.

### Verification

- `MEM.md` reports 1.4.0.
- `MEM.upgrades.md` records `core/1.4.0/text-files` and, once the run has closed, `planned: core 1.4.0` with the
  installed extensions.

## 1.2.4 -> 1.3.0

### Summary

"User-host scopes and shared tooling". Facts about the machine move to **one machine base per OS account per
machine**, `~/.mem/hosts/<hostname>/`, which every MEM reads through the core — so all the projects on a machine agree
on which runtimes and tools exist and where. Committed KB content becomes host-neutral. Upgrades become scoped,
idempotent steps recorded in ledgers, applied once per project, machine or checkout. This is the first hop written as
steps. `mem-toolbox` 1.1.0 ships with it and brings its own `UPGRADE.md`.

### Required actions

- Replace `MEM.md` with version 1.3.0, then run the steps below as described in "Running an upgrade".
- The extension version check reports `mem-toolbox` 1.1.0 where it is installed. Propose the update as usual; once it
  is applied, its `UPGRADE.md` steps join the plan.

### Configuration changes

- Added: `project_id` (default `null`) — set by `core/1.3.0/project-id`.
- `extensions_mem_toolbox_kb_copy` is retired by `mem-toolbox` 1.1.0 — see its `UPGRADE.md`.

### Steps

#### core/1.3.0/mem-readme — Describe the per-user folder

- **scope**: host
- **applies if**: `~/.mem/README.md` does not exist
- **done when**: it exists
- **asks**: no
- **action**: write it with the `create` mode: "This folder holds MEM's machine base: one `hosts/<hostname>/` per
  machine, written only by that machine, and extensions' runtime state in `<extension-id>/` (never to be synced). It is
  in no repository. See the "Machine base" section of `MEM.md`."
- **verify**: the file exists and names `hosts/`.

#### core/1.3.0/host-tree — Create this machine's tree

- **scope**: host
- **applies if**: `~/.mem/hosts/<hostname>/machine.md` does not exist
- **done when**: it exists and its summary names this host and its machine id; with a legacy file, every imported
  fact is in it
- **after**: core/1.3.0/mem-readme
- **asks**: no
- **action**: create `~/.mem/hosts/<hostname>/`. **With** `~/.mem/mem-toolbox/host.md`: copy its header into the
  summary (OS, tools root, `<runtime> env` lines) and each of its tool sections into a `## <tool-id>` section, turning
  an `outdated` status into `confirmed` with the observed version; set `legacy merged` to now. Leave the legacy file
  untouched. **Without** it — a new collaborator, a new PC: write a summary with hostname, machine id, OS and date only,
  and ask nothing.
- **verify**: `machine.md` names this host. With a legacy file, compare **by key**: every (tool id, field) of the legacy
  file is in `machine.md` with the same value, or superseded by a newer observation of the same key; anything dropped
  is listed, and the result is `failed`.

#### core/1.3.0/machine-summary — Probe the machine once

- **scope**: host
- **applies if**: the summary has no `shells`, `python` or `node` row
- **done when**: those rows exist, each with a date and the method used
- **after**: core/1.3.0/host-tree
- **asks**: no
- **action**: probe, read-only and without installing anything: the shells; Python (`py -0p` on Windows, then
  `python3`/`python --version` resolved to absolute paths; an App Execution Alias under `WindowsApps\` counts only if
  it answers `--version`, and is never run without arguments); Node; then each runtime and tool of the `mem-toolbox`
  catalogue when it is installed. Record what is found with its absolute path, version
  and date, and what is not found with the method and date.
- **verify**: the rows exist and every recorded path answers its version command.

#### core/1.3.0/project-id — Give the project an identity

- **scope**: project
- **applies if**: `MEM.config.md` has no `project_id`, or it is `null`
- **done when**: `project_id` is set to a non-empty slug
- **asks**: answer — propose a slug, recommended first: the one the project already documents for itself (in a
  decision record, a domain, a package or build name) when there is one; otherwise the product's name — not a role
  folder such as `private` or `dev` — in lower case, each run of separators (space, `.`, `_`, `-`) becoming one `-`,
  CamelCase not split (`Myst.WebSite` → `myst-website`, `RoleMaze` → `rolemaze`)
- **action**: add `project_id: "<slug>"` to `MEM.config.md`.
- **verify**: `MEM.config.md` carries the value.

#### core/1.3.0/leak-report — Make the knowledge base host-neutral

- **scope**: project
- **applies if**: always
- **done when**: the report has been shown and the approved changes applied
- **asks**: yes
- **action**: run the host-neutral check of "Linting the knowledge base". List, as well, every file outside `KB_ROOT`
  that reads a KB file to find tools (for example a script looking up `custom/installed/<host>.md`): a **consumer**.
  Propose one batch of rewrites or moves for operative pages — a page like `references/local-tools.md` becomes a
  pointer to the machine base — and apply only what the user approves. Never edit product code; recommend.
- **verify**: approved changes are in place; no rewritten page still names a machine path.

### Verification

- `MEM.md` reports 1.3.0.
- `~/.mem/hosts/<hostname>/machine.md` exists with a dated summary; the host ledger and `MEM.upgrades.md` record the
  results of the steps above and, once the run has closed, `planned: core 1.3.0` with the installed extensions. Until
  then `planned` keeps the older version, and the hops still pending are planned again from it.
- No `extensions/mem-toolbox/custom/installed/<host>.md` was created or recreated by an older hop applied in the same
  run or later.
- `MEM.config.md` has `project_id`, or the step is recorded `declined`.
- `projects.md` has a row for this checkout.

## 1.2.3 -> 1.2.4

### Summary

A build release for one extension. `mem-optimize` 0.3.1 measures a compacted conversation on its summary, leaves a
pause to Claude Code's idle compaction when its conditions hold, never stops `/clear`, `/new` or `/compact`, and never
stops Codex signed in with ChatGPT. The core text is unchanged apart from the version.

### Required actions

- Replace `MEM.md` with version 1.2.4.
- The extension version check now reports `mem-optimize` 0.3.1 where it is installed. Propose the update as usual;
  never apply it without approval. No base file is added or removed.
- After `mem-optimize` is updated: run `MEM OPTIMIZE SETUP` again with the recorded answers, so that the hooks move to
  the runners in `~/.mem/mem-optimize/0.3.1/runner/` (project scope: the KB's own runner folder). No new question. On
  Codex, tell the user to approve the changed hooks with `/hooks`; OpenCode and Kilo load the plugin when restarted.

### Configuration changes

- None in `MEM.md`.

### Verification

- `MEM.md` reports version 1.2.4; `extensions/mem-optimize/index.md` reports 0.3.1.
- The hook commands in the clients' settings point to the 0.3.1 runners.

## 1.2.2 -> 1.2.3

### Summary

A build release for one extension. `mem-optimize` moves from 0.1.2 to 0.3.0: support for Factory Droid, Qwen Code,
OpenCode and Kilo Code (0.2.0); restart state isolated per project and per conversation, so that a `/clear` in one
project never carries over what another left (0.2.1); and the last exchanges of a conversation restored
automatically after every `/clear` (0.3.0): on Claude Code only in the chat that typed it, on the other clients from
a checkpoint saved at the end of each turn by the same client process. The core text is unchanged apart
from the version.

### Required actions

- Replace `MEM.md` with version 1.2.3.
- The extension version check now reports `mem-optimize` 0.3.0 where it is installed. Propose the update as usual;
  never apply it without approval. The manifest adds `runner/clients.py`, `runner/opencode-plugin.js` and
  `runner/resume.py`; no base file is removed.
- After `mem-optimize` is updated: run `MEM OPTIMIZE SETUP` again with the recorded answers, adding the new question
  on restoring after `/clear` (answer key `clear_restore`, default `auto` when the guided restart is on). On Codex,
  tell the user to approve the changed hooks with `/hooks`; OpenCode and Kilo load the plugin when restarted. If the
  client refuses the agent's write to its own settings, give the user the exact command to run.
- Nothing to migrate by hand: the user-scope setup log moves to `~/.mem/mem-optimize/` at the next `apply` or `reset`,
  and the advisor's earlier state file is still read. A shared `~/.mem/mem-optimize/state/handoff.md` left by an
  earlier version is no longer delivered; `MEM OPTIMIZE STATUS` lists it so that the user can recover or delete it.

### Configuration changes

- None in `MEM.md`.

### Verification

- `MEM.md` reports version 1.2.3; `extensions/mem-optimize/index.md` reports 0.3.0 and `runner/resume.py` exists.
- Where the guided restart is enabled for Claude Code, its settings file holds the same `hook_session.py` command
  under `SessionStart` (matchers `clear`, `startup`) and `SessionEnd`, with `--packages` and `--restore`; for Codex,
  Droid and Qwen under `SessionStart` and `Stop`; the OpenCode and Kilo plugins handle the `session.idle` event.

## 1.2.1 -> 1.2.2

### Summary

A build release for one extension. `mem-optimize` 0.1.2 carries the guided restart into a new conversation opened
instead of `/clear` (SessionStart source `startup`), but only from a recent note left by the same project, and a held
prompt only in the folder it was stopped in. The core text is unchanged apart from the version.

### Required actions

- Replace `MEM.md` with version 1.2.2.
- The extension version check now reports `mem-optimize` 0.1.2 where it is installed. Propose the update as usual;
  never apply it without approval.
- After `mem-optimize` is updated: run `MEM OPTIMIZE SETUP` again with the recorded answers, so that the restart hook
  is also registered for the `startup` source. On Codex, tell the user to approve the changed hooks with `/hooks`.

### Configuration changes

- None.

### Verification

- `MEM.md` reports version 1.2.2.
- Where the guided restart is enabled, the client's settings file (`.claude/settings*.json` or `.codex/hooks.json`)
  holds the same `hook_session.py` command under two `SessionStart` groups, matchers `clear` and `startup`.

## 1.2.0 -> 1.2.1

### Summary

A build release that gives a version to changes made after 1.2.0 was published, so existing installations notice
them. The core text is unchanged apart from the version and one rule already listed under 1.2.0: scripts, tests and
helpers the agent writes **should** start their child processes without visible windows ("Code modification
rules"). Three extensions move: `mem-toolbox` 1.0.3 keeps machine facts — tools root, agent environments, where each
tool is — in one file per host, `~/.mem/mem-toolbox/host.md`, instead of one per knowledge base, adds
`MEM TOOLS SETUP`, and makes the knowledge base copy optional (`extensions_mem_toolbox_kb_copy`, default `false`);
`mem-stats` 0.1.1 and `mem-optimize` 0.1.1 carry fixes and the "unused tools" rules described in the changelog.

### Required actions

- Replace `MEM.md` with version 1.2.1.
- The extension version check now reports `mem-toolbox` 1.0.3, `mem-stats` 0.1.1 and `mem-optimize` 0.1.1 where they
  are installed. Propose each update as usual; never apply one without approval.
- After `mem-toolbox` is updated: when `~/.mem/mem-toolbox/host.md` is missing and this knowledge base holds
  `extensions/mem-toolbox/custom/installed/<host>.md` for the current host, propose importing it into the machine
  file with one confirmation, as "Existing host files" describes. Do **not** ask the tools root or environment
  questions again. Leave the knowledge base file in place, and say it is no longer updated unless the user sets
  `extensions_mem_toolbox_kb_copy: true`. Do not set it unasked.
- After `mem-stats` is updated: run `runner/setup.py apply` again with the recorded answers. The hook runs from a
  versioned copy, so its command changes; on Codex, tell the user to approve the changed hook with `/hooks`.
- After `mem-optimize` is updated: run `MEM OPTIMIZE SETUP` again with the same answers, for the same reason, and
  offer the unused-tools question again, now with `Artifact` always among the options.

### Configuration changes

- `mem-toolbox` adds `extensions_mem_toolbox_kb_copy: false`. No core option was added, removed or renamed.

### Verification

- `MEM.md` reports version 1.2.1.
- On a host where `mem-toolbox` is active, `~/.mem/mem-toolbox/host.md` exists after the first tool lookup or
  `MEM TOOLS SETUP`, and the tools root was not asked again when a host file already existed.
- `mem-stats` STATUS shows hooks pointing to `~/.mem/mem-stats/0.1.1/runner/`.

## 1.1.8 -> 1.2.0

### Summary

The core gains reading rules, under "When to read", "How to read": KB pages are read one at a time and only as the
request needs; with a file-reading tool, never through shell commands such as `cat`; and a page still in the
conversation is not read again unless it changed, the context was compacted, its exact text is needed, or under
`MEM FORCE`. A second subsection, "Delegating exploratory work", asks agents that can use subagents to delegate
exploration with large raw output and keep only its conclusions. Under "Extension rules", a new subsection, "Help
requests", makes a prompt that names an extension and asks nothing else of it — `mem-cleaner`, `mem-cleaner ?`,
`explain mem-cleaner` — return that extension's full help, read-only; `MEM HELP <extension-id>` is its explicit
form. A third subsection, "Offering the catalogue", asks the user which extensions to install — at first-time
initialization and after an update that brings an extension not registered in `EXT.md` — with one confirmation
naming the files before anything is written, and records the ones not chosen as `declined`. Two extensions join the
manifest, `mem-stats` 0.1.0 and `mem-optimize` 0.1.0, both shipping executable content; they are offered, never
installed by the upgrade. Executable content must now start no visible window (on Windows `CREATE_NO_WINDOW`,
never `DETACHED_PROCESS`); `mem-cleaner`'s runner was brought in line, with no change to its behavior or files. No
configuration or layout change.

### Required actions

- Replace `MEM.md` with version 1.2.0.
- If a project file — an assistant instruction file, a script, a hook — tells the agent to read KB pages through the
  shell (for example "`cat` the index"), **tell the user** that it now contradicts `MEM.md`, and propose rewording it.
  Do not change it unasked.
- Unless `extensions_enabled` is false, offer the catalogue as "Offering the catalogue" in `MEM.md` describes: on an
  existing installation, every manifest extension not registered in `EXT.md` is offered once, now.

### Configuration changes

- None. No option was added, removed or renamed.

### Verification

- `MEM.md` reports version 1.2.0.
- `MEM.md` contains the "How to read" and "Delegating exploratory work" subsections under "When to read".
- `MEM.md` contains the "Help requests" subsection under "Extension rules", and its `MEM HELP` row accepts an
  optional extension id.
- `MEM.md` contains "Offering the catalogue" under "Extension rules".
- After the offer, every manifest extension is registered in `EXT.md` (`active` or `declined`), unless the user
  dismissed the question or the manifest could not be fetched.
- `MEM.config.md` is unchanged by the upgrade.

## 1.1.7 -> 1.1.8

### Summary

The core gains one rule: with `agent_credit: false`, the default, the agent adds no line crediting an AI agent,
model or tool to commits, tags, pull request descriptions, release notes or code comments; and, whatever the
setting, it commits and pushes under the user's configured git identity and credentials. A new extension,
`mem-workspace` 1.0.0, is available from the manifest. No existing extension changes.

### Required actions

- Replace `MEM.md` with version 1.1.8.
- Add `agent_credit` to `MEM.config.md` only to change it. Omitting it is fine: the default is `false`.
- If the project documents a policy of disclosing AI assistance in commits, **tell the user** that the new default
  contradicts it and propose `agent_credit: true`. Do not set it unasked.
- Do **not** rewrite existing history to remove credit lines already committed.
- If a project file — a script, a hook, an assistant instruction file — sets a git identity naming an agent,
  **tell the user**. Do not change it unasked: it may be a deliberate bot account.
- Do **not** install `mem-workspace` during the upgrade. It is proposed the first time `MEM WORKSPACE` is used, like
  any extension in the manifest.

### Configuration changes

- Added `agent_credit` (default `false`).
- No option was removed or renamed.

### Verification

- `MEM.md` reports version 1.1.8.
- `MEM.config.md` either omits `agent_credit` or sets it explicitly; it was not changed unasked.
- `git config user.name` and `git config user.email` are unchanged by the upgrade.

## 1.1.6 -> 1.1.7

### Summary

Agent temporary files gain retention: at the start of a session, top-level entries of `agent_tmp_dir` unused for
`agent_tmp_retention_days` days (default 7) are deleted whole. Inside the folder, a reused cache keeps a fixed
name and everything else goes in a dated folder per task. The location rule now recommends a leading dot and
covers a root that is a project folder, a multi-repository workspace and a folder outside any repository. No
extension changes.

### Required actions

- Replace `MEM.md` with version 1.1.7.
- Add `agent_tmp_retention_days` to `MEM.config.md` only to change it. Omitting it is fine: the default is `7`;
  `0` disables retention.
- If `MEM.config.md` sets `agent_tmp_dir` to a name that does not begin with a dot, **tell the user** and propose
  renaming it. Never rename or move the folder unasked.
- Do **not** run a retention pass during the upgrade. If `<agent_tmp_dir>/` exists and is the agent's, list for the
  user the entries the first pass will delete — those unused for longer than `agent_tmp_retention_days` days.
- Leave loose files and undated folders already in `<agent_tmp_dir>/` where they are. The layout applies to new
  work; retention removes old entries whatever their names.

### Configuration changes

- Added `agent_tmp_retention_days` (default `7`).
- No option was removed or renamed.

### Verification

- `MEM.md` reports version 1.1.7.
- `agent_tmp_dir` begins with a dot, or the user has been told that it does not.
- If `<agent_tmp_dir>/` exists, it contains its `.gitignore` with `*`, or the user has confirmed the folder as the
  agent's.

## 1.1.5 -> 1.1.6

### Summary

The core gains one rule: everything an agent produces for its own use goes in a single folder at the repository
root, `agent_tmp_dir` (default `.tmp`), excluded from git before it is created. Isolated builds redirect
intermediates as well as outputs. No extension changes.

### Required actions

- Replace `MEM.md` with version 1.1.6.
- Add `agent_tmp_dir` to `MEM.config.md` only to change the name. Omitting it is fine: the default is
  `.tmp`.
- If a `.tmp` folder already exists at the repository root, **ask the user** whether it may become the agent's.
  If not, set `agent_tmp_dir` to another name. Never empty or re-purpose it unasked.
- Do **not** create the folder during the upgrade. It is created the first time the agent needs it, with its
  exclusion as the first file.
- If agent-created build or scratch folders already exist in the repository, **list them for the user** and
  propose moving their useful content into `agent_tmp_dir` or deleting them. Never delete them unasked: a folder
  that looks like debris may be something a person relies on.

### Configuration changes

- Added `agent_tmp_dir` (default `".tmp"`).
- No option was removed or renamed.

### Verification

- `MEM.md` reports version 1.1.6.
- If `<agent_tmp_dir>/` exists, `git check-ignore -q <agent_tmp_dir>/probe` succeeds and `git status` does not
  list it.
- No agent-created build or scratch folder exists outside `agent_tmp_dir`, or the user has been told about each
  one.

## 1.1.4 -> 1.1.5

### Summary

`mem-toolbox` 1.0.2 adds libraries and the runtimes they need, an agent environment per runtime and per host,
approved package installs into a dedicated environment, `min version` with an `outdated` status, `MEM TOOLS
CHECK`, and a catalogue widened to media, documents and data. The core changes only its version.

### Required actions

- Update `MEM.md` to 1.1.5. No core rule changed.
- If `mem-toolbox` is installed, update it to 1.0.2 from the manifest. The update **adds** files and deletes none;
  `catalog/index.md` is rewritten and now points to three sub-indexes.
- Update the `mem-toolbox` row in `extensions/EXT.md`: it now performs external actions (`yes`) — the approved
  package install, and nothing else.
- `custom/index.md` needs no change. Every capability of the 1.0.1 catalogue keeps its wording, now in
  `catalog/index.media.md`, and custom still wins.
- Do **not** add `<runtime> env` lines to host files during the upgrade. The question is asked the first time a
  runtime is needed on a host, with its trade-offs; an absent line means "not yet asked", never `system`.
- If a project installed libraries for the agent into its own virtual environment before this version, leave
  them: that environment belongs to the project. Record nothing about it in the host file.

### Configuration changes

- None.

### Verification

- `MEM.md` reports version 1.1.5.
- `extensions/mem-toolbox/index.md` declares version 1.0.2, the subcommand `CHECK`, and `external actions: yes`;
  `EXT.md` agrees.
- `extensions/mem-toolbox/catalog/` contains `index.media.md`, `index.documents.md`, `index.data.md`,
  `python.md` and `node.md`, and every link in the sub-indexes resolves.
- `MEM TOOLS` still writes nothing. `MEM TOOLS CHECK` writes only `custom/installed/<current-host>.md`.
- No host file gained a `<runtime> env` line from the upgrade itself.

## 1.1.3 -> 1.1.4

### Summary

The command grammar gains optional **subcommands**, declared as a closed set by the extension that provides
them. Extension versions are now checked whenever `MEM.md` is updated, and reported rather than applied.
Extensions may declare a **bootstrap entry**, one file under their own `custom/` created at installation.
`mem-toolbox`
goes to 1.0.1: it uses that mechanism for its per-host file, asks where tools live and whether that folder is
committed, adds a
tools-directory convention, gains `ffmpeg`, and renames one catalogue entry.

### Required actions

- Replace `MEM.md` with version 1.1.4.
- Add `extensions_check_updates: true` to `MEM.config.md` if that file pins extension options explicitly.
  Omitting it is fine: the default is `true`.
- **`extensions_allow_executable_content` defaults to `false`, and no action is needed to stay safe.** An
  extension may now declare that some of its base files are run rather than read. None is installed in your
  project today, none will be proposed while this option is false, and no existing extension declares it.
  Set it to `true` only after reading the executable files of the extension you are about to install: the
  specification no longer claims MEM can constrain what code does, because it cannot.
- **No action is required for the grammar change.** A command with no declared subcommands parses exactly as
  before. If a project-authored extension already documents a second uppercase token, declare that set in its
  base `index.md` so it resolves as a subcommand rather than as a target.
- If a project-authored extension adds options to `MEM.config.md`, rename them to `extensions_<id>_<option>`.
  Nothing enforces this and no shipped extension is affected, but an unprefixed option can be shadowed by a
  future core key.
- For each extension registered in `EXT.md`, confirm its `version` matches the version declared in that
  extension's own `index.md`. From 1.1.4 the `index.md` is authoritative and `EXT.md` is a copy; correct
  `EXT.md` where they differ.
- If `mem-toolbox` is installed, update it to 1.0.1 from the manifest, then:
  - **delete `extensions/mem-toolbox/catalog/realesrgan-ncnn-vulkan.md` by hand.** It was renamed to
    `realesrgan.md`. An update writes the manifest paths and never deletes, so the old file survives the update
    and would otherwise remain as a second, stale entry for the same tool;
  - update any `custom/index.md` row or `custom/installed/<host>.md` section naming
    `realesrgan-ncnn-vulkan` to `realesrgan`. The executable keeps its own name — only the catalogue id changed;
  - create `custom/installed/<host>.md` for the current host if it is missing. It is now a bootstrap entry and
    is expected to exist before any tool is looked up;
  - answer the **tools root** question and record it. The agent asks where portable tools live on this host and
    must not guess; `none` is a valid answer, meaning every tool comes from a platform installer or a package
    manager. On an existing installation the answer can usually be read off the paths already recorded — confirm
    it rather than inferring it silently;
  - answer the source-control question for `custom/installed/` and record it in the host file. **The default is
    unchanged, `yes`.** Nothing is gitignored by this upgrade; if the project already gitignored that folder,
    record `source control: no` so the choice is visible rather than inferred.
- Existing tool folders are **not** rearranged by this upgrade. The `<tool-id>/<version>/` convention describes
  where new installs should land; reorganising an existing tools directory is proposed to the user, never done
  automatically, and `PATH` is checked first.

### Configuration changes

- Added `extensions_check_updates` (default `true`). Set it to `false` to suppress the check.
- Added `extensions_allow_executable_content` (default `false`). Leave it false unless you deliberately want
  extensions that ship code.
- No option was removed or renamed.

### Verification

- `MEM.md` reports version 1.1.4.
- `MEM STATUS` lists each extension with both an installed and an available version.
- Creating a new daily log reports any extension behind the manifest, and changes no extension file.
- An extension not present in the manifest is reported as unchecked, not as outdated.
- `extensions/mem-toolbox/catalog/` contains `realesrgan.md` and **not** `realesrgan-ncnn-vulkan.md`.
- `custom/installed/<host>.md` exists for the current host and carries `tools root` and `source control`.

## 1.1.2 -> 1.1.3

### Summary

Publishes the `mem-toolbox` extension: a registry of which CLI tool to use for a task, and of what is actually
available on each host. Nothing is installed automatically.

### Required actions

- Replace `MEM.md` with version 1.1.3.
- No installation is required. Accept the proposal raised on first use, or install the base files listed in the
  manifest entry for `mem-toolbox`.
- If installed, register it in `EXT.md` with `status: active`, its version, and the trigger `TOOLS`.
- Note that this extension declares **custom wins**, the opposite of `mem-commands`. Do not normalise the two:
  each extension declares its own direction.
- If the project already records CLI tooling elsewhere, split it. Portable facts — which tool, which invocation,
  which licence — go to `custom/tools/`; per-machine facts — path, version, availability — go to
  `custom/installed/<host>.md`. Availability recorded as a portable fact is the failure this extension exists to
  prevent.
- Decide whether `custom/installed/` is committed. It is by default; a project that keeps host facts out of its
  history may gitignore that folder alone.

### Configuration changes

None.

### Verification

- `MEM.md` reports version 1.1.3.
- A capability lookup resolves from one index read, without opening every tool page.
- On a host with no `custom/installed/<host>.md`, the agent probes and records rather than trusting another
  host's data.
- A tool recorded `declined` is not proposed again in a later session.
- `MEM TOOLS` lists entries without re-probing.
- No catalogue entry contains an install command, a credential, or an undated licence claim.
- Updating the extension leaves `custom/` untouched.

## 1.1.1 -> 1.1.2

### Summary

Publishes the `mem-commands` extension, providing `REVIEW`, `CHECK`, and `DEFINE`. Nothing is installed
automatically: the extension is offered when one of its commands is used, and installed only on confirmation.

### Required actions

- Replace `MEM.md` with version 1.1.2.
- No installation is required. If the project wants the commands, accept the proposal raised on first use, or
  install the base files listed in the manifest entry for `mem-commands`.
- If installed, register it in `EXT.md` with `status: active`, its version, and the triggers `REVIEW`, `CHECK`,
  `DEFINE`.
- Treat `REVIEW`, `CHECK`, and `DEFINE` as reserved: an existing project command using one of those names must be
  renamed, since a custom command cannot shadow a base one.
- To let `CHECK` verify build and test outcomes, set `build_command` and `test_command` explicitly in
  `MEM.config.md`. Auto-detected values are never executed.

### Configuration changes

None.

### Verification

- `MEM.md` reports version 1.1.2.
- `MEM HELP` lists `REVIEW`, `CHECK`, and `DEFINE` once the extension is installed.
- `MEM REVIEW` on a plan does not report unimplemented work as a defect.
- `MEM CHECK` reports build and test as `Unverified` when no command is configured, and never claims a success it
  did not observe.
- A missing or ambiguous target produces `BLOCKED` with the candidates listed.
- Neither `REVIEW` nor `CHECK` modifies a file, changes an item status, or creates a commit.
- `DEFINE` writes only under `extensions/mem-commands/custom/`, after confirmation.
- A custom command named `REVIEW`, `CHECK`, or `DEFINE` is refused, with the collision reported.
- An update of the extension leaves `custom/` untouched.

## 1.1.0 -> 1.1.1

### Summary

Adds the extension manifest and the rules built on it: the update set, the installation proposal, and an
authorization model that keeps the decision about what may run inside the repository rather than in a remote
file.

### Required actions

- Replace `MEM.md` with version 1.1.1.
- Treat the manifest as the update set: when updating an extension, write only the paths it lists, and never
  delete an extension folder to reinstall it.
- Verify that no local manifest or install routine hardcodes a folder name such as `MEM/`; paths are relative
  to `KB_ROOT`.
- Confirm every registered extension is present locally and marked `status: active` in `EXT.md`. An extension
  whose files are missing is a broken registration, not an installed extension.
- Record any refused installation as `status: declined` in `EXT.md` rather than re-proposing it.
- Where a project document instructs an agent to fetch extension files from somewhere other than the URL
  declared in `MEM.md`, make that source explicit so it can be shown at confirmation time.

### Configuration changes

- Add `mem_manifest_url` if the project needs to override the default catalogue location. Its default is
  `https://raw.githubusercontent.com/Ryadel/MEM/main/src/extensions/manifest.md`.

### Verification

- `MEM.md` reports version 1.1.1 and contains `mem_manifest_url`.
- An unresolved command leads to a proposal only when the manifest declares an extension providing it.
- No installation happens without a confirmation naming the files and the source URL.
- A declined proposal is not raised again in a later session.
- With `extensions_enabled: false`, nothing is proposed.
- An unreachable manifest is reported as such, without a fabricated proposal and without asserting that a
  command does not exist.
- An extension outside the manifest still works once registered, and discloses its provenance on first use.

## 1.0.4 -> 1.1.0

### Summary

Introduces reserved commands (`MEM <COMMAND>`), a set of core commands available without any extension, and the
base / custom layer pattern that every extension follows. No configuration changes, and no change to how MEM is
installed.

### Required actions

- Replace `MEM.md` with version 1.1.0.
- Read `extensions/EXT.md` at session start when `extensions_enabled` is true.
- If `extensions/EXT.md` exists, bring each entry up to the registration schema: `id`, `path`, `status`,
  `version`, `triggers`, a one-line description, whether it performs external actions, and its default mode.
  Amend the file; do not overwrite it.
- If an existing extension carries project-specific content mixed into its shipped files, move that content
  under `<extension-id>/custom/` and add `custom/index.md`.
- State each extension's precedence — base wins or custom wins — in its base `index.md`.
- Add a pointer from each extension's base `index.md` to its `custom/index.md`.
- Do not create `custom/` in extensions that have no project-specific content: its absence is a valid state.
- Check that no project documentation invites an agent to invoke a command from inside an example.

### Configuration changes

None.

### Verification

- `MEM.md` reports version 1.1.0.
- `MEM HELP` lists the core commands.
- `MEM STATUS` reports version, `KB_ROOT`, configuration in effect, and registered extensions.
- A recognized command with no implementation is reported as such, neither guessed nor ignored.
- With `extensions_enabled: false`, commands are reported as disabled by configuration.
- Prompts without a reserved command behave as they did in 1.0.4.
- Command tokens quoted inside documentation or examples do not activate.
- Existing extension registrations are preserved.

## 1.0.3 -> 1.0.4

### Summary

Introduces dynamic `current/` and `done/` folders for tasks and troubleshooting, narrows `archive/` to obsolete or superseded knowledge, adds release/upgrade documentation, and simplifies extension configuration.

### Required actions

- Create `tasks/index.md` if missing.
- Create `tasks/current/` and `tasks/done/` if missing.
- Move open task files to `tasks/current/`.
- Move closed task files to `tasks/done/`.
- Create `troubleshooting/index.md` if missing.
- Create `troubleshooting/current/` and `troubleshooting/done/` if missing.
- Move active or recurring troubleshooting files to `troubleshooting/current/`.
- Move closed troubleshooting files to `troubleshooting/done/`.
- Update `tasks/index.md` and `troubleshooting/index.md` with concise links grouped by status.
- Update `MEM.index.md` links that pointed to moved files.
- Add or update `CHANGELOG.md` and `MEM.upgrade.md` when maintaining the MEM source distribution.
- Link `CHANGELOG.md` and `MEM.upgrade.md` from `README.md` when the repository exposes MEM documentation to humans.
- Replace "Operational Extensions" with "Extensions" in project-specific MEM documentation where it refers to MEM extension modules.
- Replace "external side effects" wording with "external actions" in project-specific MEM documentation where appropriate.

### Configuration changes

- Add `mem_upgrade_url` if the project needs to override the default upgrade guide location.
- Remove `auto_archive_completed_items`; use the area-specific options instead.
- Replace `archive_completed_tasks` with `move_completed_tasks_to_done`.
- Replace `archive_resolved_oneoff_troubleshooting` with `move_completed_troubleshooting_to_done`.
- Replace `enable_operational_extensions` with `extensions_enabled`.
- Replace `allow_extension_external_side_effects` with `extensions_allow_external_side_effects`.
- Replace `require_confirmation_for_extension_side_effects` with `extensions_require_confirmation`.

### Archive cleanup

- Keep ordinary completed tasks in `tasks/done/`.
- Keep ordinary resolved troubleshooting entries in `troubleshooting/done/`.
- Reserve `archive/` for obsolete, superseded, or no-longer-operational knowledge.

### Verification

- No open task remains only under `tasks/`.
- No active troubleshooting note remains only under `troubleshooting/`.
- `tasks/index.md` and `troubleshooting/index.md` list current and done items.
- `archive/` does not contain ordinary task history or troubleshooting history unless it is truly obsolete.
- `README.md` links to `CHANGELOG.md` and `MEM.upgrade.md`.
- `MEM.md` contains `mem_upgrade_url`.
- `MEM.md` instructs agents to check upgrade notes after successful updates.
- `MEM.config.md` does not contain the removed or replaced configuration names.
- Extension options appear together under the `extensions_` prefix.
- External actions still require explicit confirmation unless explicitly allowed by project configuration.

