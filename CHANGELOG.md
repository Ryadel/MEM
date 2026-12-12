# Changelog

All notable MEM changes are documented in this file.

MEM uses `MAJOR.MINOR.BUILD` versioning. Version-to-version migration steps are documented in [MEM.upgrade.md](MEM.upgrade.md).

## 1.5.1 - 2026-12-12

mem-guard 1.5.1: fixes from a review of 1.5.0.

### Fixed

- **`uninstall-repo` in a linked worktree**: the worktrees share one hooks folder, so the guard left all of them while
  `~/.mem/guard/repos` still listed the others. It now names the worktrees that lose the guard and forgets them all.
- **`uninstall` with a settings file it cannot change**: it deleted the script while hooks that run it were left. The
  script now goes last, only when everything else came out; otherwise `uninstall` reports what is left, exits 1 and
  keeps it.
- **A git hook that cannot be taken out**: `uninstall-repo` reported success, deleted the script copy the hook still
  runs and forgot the repository, so every commit there failed. Now it reports the repository, exits 1, and keeps the
  copy and the list entry until a later run succeeds; `uninstall` keeps such repositories listed, and
  `uninstall-template` leaves `init.templateDir` set while the template still holds the hooks.
- **Giving back the user's own hook** (`<hook>.mem-chained`): the guard's hook was deleted first, so a failed rename
  left the user's hook in its backup, where git does not run it, and the next run reported success. Now the user's hook
  replaces the guard's in one rename, which leaves both in place when it fails, and a backup left without a hook by an
  earlier run is given back.
- **A settings file that cannot be read or written** is reported as such (`could not write it`), and the other files
  are still handled; it was taken for a missing Python 3.
- **A global `core.hooksPath`**, set by the user or a hook manager, serves every repository: the guard goes there only
  with `--template`, as for the git template, and is kept current once there; `install-repo` reports such a repository
  as missing instead of reaching every other. `uninstall-repo` leaves that folder alone; `uninstall-template` takes the
  guard out of it.
- **A copy with `CRLF` line endings** runs under any `sh` (Ubuntu's `dash` rejected it before it could copy itself),
  through a temporary `LF` copy of itself.
- **Upgrade `1.4.2 -> 1.5.0`**: `guard-machine` also applies on a machine without the guard (it was `not-applicable`
  there, and `guard-repositories` waited on it for ever); dropping the guard gives commands that run the new script
  from a temporary download, since the script core 1.4.2 left on the machine has no `uninstall`.
- **Upgrade steps `guard-machine`** are done only when `check --machine` agrees with the version: `install` copies the
  script first, so a failed install left the new version in place, and the step was skipped with the hooks missing.

## 1.5.0 - 2026-12-11

"The guard becomes an extension".

### Added

- **`mem-guard` 1.5.0**, a new extension: the agent-credit guard of 1.4.2, moved out of the core
  (`src/extensions/mem-guard/runner/mem-guard.sh`; the version continues the script's). Installed only when the user
  chooses it — from the catalogue, by `MEM GUARD INSTALL` or by the upgrade — and on each machine, which asks once
  per session and remembers a refusal (`~/.mem/guard/declined`). Commands `MEM GUARD` (`CHECK`, `INSTALL`, `REMOVE`).
- `mem-guard.sh uninstall`: takes out everything the install added — agent hooks and plugins, rule blocks (a file
  that held only the rule is deleted), Claude Code notes, the git template, the script, and the git hooks of every
  repository listed in `~/.mem/guard/repos`, which `install-repo` and the session check now keep. Settings backups and
  Claude Code's attribution settings stay. `uninstall-template` removes the template alone. Both are the user's to
  run: the agent hooks refuse them from an agent.

### Changed

- **Git template**: optional (`install-machine --template`), since it reaches every repository created later, MEM's
  or not; a template that already holds the guard's hooks is kept current. `check` reports it as a note while it is not
  chosen.
- **Hooks switched off**: `disableAllHooks: true` and Codex's `[features] hooks = false` are set back on only with
  `--hooks-on`, after the user agrees; without it they are reported, not changed.
- **Session check**: refreshes a repository's git hooks only where the guard belongs — its knowledge base registers
  mem-guard `active`, or the guard was installed there before and no knowledge base there registers it `disabled` or
  `declined`. Other repositories are left alone.
- Copies of the script are written with `LF` line endings, whatever a checkout of the knowledge base did to it.
- **Core**: "Agent credit" keeps the rule, now with the duty never to bypass a hook that refuses a credit line; the
  "Agent credit guard" section, the bootstrap rule on the session check, the guard's part of "Updating MEM" and of
  first-time initialization are gone. `MEM LINT` runs mem-guard's check when the extension is active.

### Removed

- The core command `MEM GUARD` (now mem-guard's) and `src/guard/mem-guard.sh` (now
  `src/extensions/mem-guard/runner/mem-guard.sh`).

### Configuration

- Removed `mem_guard_url`.

## 1.4.2 - 2026-12-10

"Agent credit guard".

### Added

- **Agent credit guard** (`src/guard/mem-guard.sh`, POSIX shell, versioned with `MEM.md`): enforces `agent_credit:
  false` instead of only stating it. Installed once per user account in `~/.mem/guard/`: `commit-msg` and `pre-push`
  hooks in each repository, chained with the hooks already there, and in a git template (`init.templateDir`) for
  repositories created or cloned later — never a global `core.hooksPath`; pre-command hooks that refuse a commit, tag,
  push or pull request command crediting an AI, any co-author trailer, `--no-verify` and tampering with the hooks,
  and a forge's MCP tool call (pull request, merge, commit) whose title, body or message credits an AI (Claude Code,
  Codex, Factory Droid, Qwen Code, Cursor, OpenCode, Kilo Code); a session-start check and a per-prompt
  reminder; the rule at the top of each client's global instruction file and of the project's own instruction files;
  a note in every Claude Code project memory; Claude Code's `attribution` emptied and `includeCoAuthoredBy: false`.
  Settings files are merged, backed up and left alone when current; a setting that switches every hook off is set
  back on. A repository whose committed `MEM.config.md` sets `agent_credit: true` gets no git hooks.
- `mem-guard.sh check`: a part is `ok` only when `install` would leave it unchanged — hook files compared whole,
  clients' settings read as JSON, hooks switched off and Codex hooks not yet trusted reported. A malformed rule
  block is left untouched.
- `MEM GUARD`: checks the guard on the machine and in the project's repositories, and offers to install what is
  missing.

### Changed

- **Agent credit**: an absolute rule — the message is read again before every commit, tag or pull request; session
  links count as credit lines; a user who wants a credit line in a specific commit makes it, since the guard refuses
  it from an agent; agents add no co-author trailers at all.
- Bootstrap rules: the session check runs at session start.
- Updating MEM refreshes the guard when its version changed; initialization installs it; `MEM LINT` runs its check.

### Configuration

- Added `mem_guard_url`.

## 1.4.1 - 2026-11-14

### Changed

- **Text files**: Python must pass `newline=""` both when reading and when writing — reading in text mode has
  already turned `CRLF` into `\n`; `sed -i` in Git for Windows' shell writes `CRLF` files back with `LF` (use
  `sed -b -i` or `perl -pi`).
- **Text file conventions**: the normalization stages `.gitattributes` and `.editorconfig` explicitly before
  `git add --renormalize .`, which stages only tracked files; `.editorconfig` carries one section per `.gitattributes`
  exception (`[*.sh]`, `[*.{bat,cmd}]`); the recorded state is one of normalized, nothing to fix, declined or
  **pending**, and a pending normalization is proposed again.
- `MEM.upgrade.md`: `core/1.4.0/text-files` applies while the state is pending, so a postponed normalization no longer
  turns `not-applicable` when the section exists.

### Configuration

- No changes.

## 1.4.0 - 2026-11-14

"Text files".

### Added

- **Text files** (code modification rules): the agent keeps each file's line endings, BOM and encoding; never
  rewrites a whole file to change part of it, and retries a replacement that fails on line endings with a match that
  accepts `CRLF` or `LF`; names the encoding and line ending whenever code writes a file (Python's text mode and
  Windows PowerShell 5.1 defaults documented); edits a non-UTF-8 file in its own encoding or stops; never saves a file
  that gains U+FFFD; checks the diff after editing, with `git ls-files --eol` where `core.autocrlf` can hide a
  conversion.
- **Text file conventions**: a read-only check — `.gitattributes` and `.editorconfig` declarations, `git ls-files --eol`
  for files stored with `CRLF` or mixed endings, `git grep -P` for U+FFFD and BOMs, an optional script for legacy
  encodings — run at initialization and by `MEM LINT`. The outcome is recorded in `conventions/coding-style.md`. When
  something is missing the agent proposes, once, a normalization: decided with the user, from a clean tree, one
  commit that changes only line endings, the working tree refreshed, the hash in `.git-blame-ignore-revs`, other
  branches merged with `-X renormalize`. Lost characters are recovered from the history before being rebuilt by hand.

### Changed

- `MEM LINT` runs the text-file check again and reports changes against the recorded state.
- Initialization runs the text-file check.

### Configuration

- No changes.

## 1.3.0 - 2026-11-08

"User-host scopes and shared tooling".

### Added

- **Machine base**: one per user account per computer, `~/.mem/hosts/<hostname>/`, outside every repository and read
  by every project through `MEM.md` — so all the projects on a computer agree on which runtimes and tools exist and
  where. `machine.md` opens with a summary read at session start; tool details are read when needed. Entries are
  dated observations: a recorded path wins over a failed `PATH` probe, "not found" expires after 30 days and is
  checked again before a tool is declared missing, and whether a version meets a project's minimum is decided per
  project, never stored. No hooks, environment variables or setup: it is created when first needed, and a missing
  `~/.mem/` is a normal state.
- **Three identities**: `project_id` (committed, the same for everyone), the host (hostname within one user account,
  with the OS machine id), the checkout (one clone or worktree). Each computer writes only its own tree, so `~/.mem/`
  can be synced between one person's machines.
- **Writing shared files**: one shell command per write — PowerShell and POSIX scripts in `MEM.md`. The record is
  checked first (nothing is written for a missing, empty or mismatched one); the lock is the operating system's (an
  exclusively opened file on Windows, `flock` on Linux), released when the command ends however it ends, so nothing is
  ever recovered; re-read, merge by key, atomic replace. Without `flock` (macOS) a lock directory left by a killed
  command is reported, never removed automatically.
- **Host-neutral knowledge base**: operative pages carry no machine paths, hostnames, usernames or availability
  claims; `MEM LINT` reports what slipped in.
- **Upgrade steps and ledgers**: from this release a hop in `MEM.upgrade.md` — and in an extension's `UPGRADE.md` — is
  a list of idempotent steps scoped to the project, the machine or one checkout, recorded in `MEM.upgrades.md`
  (committed) or the machine's ledger, so that each runs once per scope; failed, postponed and blocked steps stay
  pending — read from the ledger rows, whatever the version — refusals are remembered, one confirmation per upgrade,
  an interrupted run resumes. Session start reads the two short ledgers and compares `planned` with the core and
  extension versions.
- `MEM STATUS` reports open upgrade steps and the checkouts on this computer that are behind.

### Changed

- **`mem-toolbox` 1.1.0**: machine facts move from `~/.mem/mem-toolbox/host.md` to the core's machine base; no more
  `outdated` status (decided per project at use); `not found` is an expiring observation; `MEM TOOLS SETUP` is
  optional and asks only the tools root and environments; host copies left in knowledge bases are imported by their
  own machine and removed only when nothing reads them; the legacy file stays live until an explicit check retires
  it. New `UPGRADE.md`.
- **`mem-workspace` 1.0.1**: `MEM WORKSPACE CHECK` gains check 15 — the published repositories (public and wiki)
  must not name this machine's hostname, user or home directory.
- Applying `MEM.upgrade.md` after an update is now required (was recommended).
- Initialization proposes a `project_id`.

### Configuration

- Added `project_id` (default `null`).
- Retired `extensions_mem_toolbox_kb_copy` (`mem-toolbox` 1.1.0).

## 1.2.4 - 2026-10-31

### Changed

- **`mem-optimize` 0.3.1**: the long-pause stop after a compaction and on clients that keep their cache.
  - After `/compact` or auto-compact, the size is the summary's (`compact_boundary`, `postTokens`), not the context
    it replaced: a compacted conversation is no longer stopped, nor advised, on a size it no longer has.
  - On Claude Code, a pause its idle compaction will handle is left to it: the summary is applied only after the
    prompt hook, so stopping that prompt would only delay it. The stop and the advisor stand down when its conditions
    hold, read from the transcript and the settings files: the one-hour cache, Claude Code 2.1.290 or later,
    `idleCompaction` and `autoCompactEnabled` not `false`, auto-compaction and feature flags not turned off, the
    context at or above `CLAUDE_CODE_IDLE_COMPACT_MIN_TOKENS`. On the five-minute cache, or with idle compaction off,
    the stop works as before.
  - `/clear`, `/new` and `/compact` reaching the prompt hook as text are never stopped: they are the way out the stop
    recommends (seen in VS Code while an idle compaction was pending).
  - Codex signed in with ChatGPT is never stopped: OpenAI announced that it keeps the conversation's cache. Only
    `auth_mode` is read from `auth.json`.
- `MEM.md` gets version 1.2.4 so that existing installations see the extension update; its text is unchanged.

### Configuration

- No option was added, removed or renamed.

## 1.2.3 - 2026-10-29

### Changed

- **`mem-optimize` 0.3.0**: every `/clear` carries the conversation over. On Claude Code: The hook that ends the
  conversation (SessionEnd, reason `clear`) saves the snapshot of its last exchanges with the client process the chat
  runs in; the hook that starts the fresh session, from the same process under a second later, restores it with the
  chat's handoff note and held message, and never another chat's, even in the same folder. `auto` (default), `offer`
  or `off`; a note the conversation wrote under another name joins its package. When a start cannot be matched, or
  on clients without that hook, several packages are listed and the agent loads the chosen one with
  `runner/resume.py claim <id>`, once. A new conversation never receives a snapshot. Codex, Droid and Qwen save the
  same package as a checkpoint at the end of every turn (`Stop`), OpenCode and Kilo when a session goes idle, and
  their next `/clear` (`/new`) restores the one from the same client process; several from it are listed. Droid's
  and Qwen's transcripts are now read for the snapshot too.
- **`mem-optimize` 0.2.1**: the user-scope hooks serve every project, and their restart state was shared: a `/clear`
  in one project could carry over a prompt held in another. Held prompts, handoff notes and advisor state are now one
  file per session and delivered only in their own folder; the shared `handoff.md` is never delivered
  (`wizard.py note-path` names a note); the carried-over context stays under the cap, the held message always whole;
  the user-scope setup log moves to `~/.mem/mem-optimize/`; hook logs record the working directory.
- **`mem-optimize` 0.2.0**: Factory Droid, Qwen Code, OpenCode and Kilo Code, through client adapters
  (`runner/clients.py`) and, for OpenCode and Kilo, a plugin (`runner/opencode-plugin.js`) that adds context as a
  synthetic message part. Clients that cannot carry both the advice and the stop message (Cursor, Antigravity, GitHub
  Copilot) are not supported, and their payloads are ignored.
- `MEM.md` gets version 1.2.3 so that existing installations see the extension update; its text is unchanged.

### Configuration

- No option was added, removed or renamed.

## 1.2.2 - 2026-10-16

### Changed

- **`mem-optimize` 0.1.2**: the guided restart also works when a new conversation is opened instead of typing
  `/clear` (the VS Code new-chat button, Codex `/new`: SessionStart source `startup`). Such a conversation takes the
  handoff note only within 15 minutes of it being written and only when another session of the same project was
  active since (Claude Code: the same transcript folder; Codex: a rollout with the same working directory); a held
  prompt only in the folder it was stopped in, which the held prompt now records. The setup installs the restart
  hook for both sources. A new session's first prompt, whose transcript does not exist yet, is logged as
  `no-transcript` instead of an error.
- `MEM.md` gets version 1.2.2 so that existing installations see the extension update; its text is unchanged.

### Configuration

- No option was added, removed or renamed.

## 1.2.1 - 2026-10-16

### Changed

- `MEM.md` gets a version of its own for the rule added after 1.2.0 was published: scripts, tests and helpers the
  agent writes **should** start child processes without visible windows.
- **`mem-toolbox` 1.0.3**: machine facts move out of the knowledge base into one file per host,
  `~/.mem/mem-toolbox/host.md`, shared by every project on that computer. The tools root and the agent environments
  are asked once per host instead of once per knowledge base, and a tool probed in one project is known in all.
  New `MEM TOOLS SETUP` wizard. The copy in the knowledge base (`custom/installed/<host>.md`) becomes optional,
  off by default. An existing host file for the current host is imported with one confirmation, without asking the
  questions again. The bootstrap entry and the `source control` question are gone.
- **`mem-stats` 0.1.1**: the setup removes only its own hook commands, never another tool's in the same group; a
  queued import leaves the queue only once it succeeded, with retries; the history backfill takes the worker's lock;
  WATCH notices a replaced last event; messages preserved by a compaction are counted when a prompt starts on the
  summary; the inventory schema accepts only a boolean `extensions_enabled`; incremental imports recompute when the
  knowledge bases or the tokenizer differ. `fixed_overhead` adds, per tool, `calls_per_1000_requests` and
  `last_called`, and a `rarely_called` list.
- **`mem-optimize` 0.1.1**: the "unused tools" question always offers `Artifact`, plus every tool never or rarely
  called and every tool weighing at least 1% of input; it pre-selects only tools without calls in the last 30 days.
  A handoff note too long to inline is pointed at by the name it keeps once consumed.

### Configuration

- Added the extension option `extensions_mem_toolbox_kb_copy: false`. No core option changed.

## 1.2.0 - 2026-10-15

### Added

- Added **how to read** the knowledge base, under "When to read". Every page read stays in the conversation and is
  sent again with every later request, so the agent reads KB pages one at a time and only those the request needs.
- When the agent has a file-reading tool it **must** read KB pages with it, and **must not** read their contents
  through shell commands (`cat`, `type`, `Get-Content`, `head`, `sed` and the like): shell output may be altered by
  filters such as compression hooks, and one command can concatenate far more than needed. Searching from the shell,
  for example with `grep`, stays allowed; without a file-reading tool, one page per shell command.
- The agent does not re-read a page whose content is still in the conversation, except when the page changed since,
  after the context was compacted, when its exact text is needed for a quote or an edit, or under `MEM FORCE`.
- Added **delegating exploratory work**. When the agent can delegate to a subagent, it should hand off work whose raw
  output is large and whose value is a conclusion — broad searches, reading many files, measurements, research — so
  that raw output is not resent with every later request. The subagent returns everything needed to decide and where
  its raw material is; durable conclusions go to the KB. Small tasks, conversation-dependent edits and decisions with
  the user stay in the main session.
- Added **help requests** for extensions, under "Extension rules". A prompt that names an extension and asks nothing
  else of it — the name alone, or with a word asking for help or an explanation, such as `mem-cleaner`,
  `help mem-cleaner`, `mem-cleaner ?`, `mem-cleaner --help` or `explain mem-cleaner`, in any language or case — gets
  that extension's full help: purpose, commands, configuration options with the values in effect, and status. It is
  read-only, and recognized by intent rather than by the uppercase command grammar.
- Added **offering the catalogue**. At first-time initialization, and after an update when the manifest declares an
  extension not registered in `EXT.md`, the agent asks one multiple-choice question — "Which extensions do you want
  to install? (Some extensions may install additional software.)" — listing every unregistered extension with its
  description, external actions and executable content. One confirmation naming the files and the source URL
  follows the choice; extensions not chosen are registered `declined` and not offered again.
- Added the **`mem-stats`** extension, 0.1.0: measures what agent sessions consume from Claude Code transcripts and
  Codex rollouts — tokens per request, cache reads and rewrites with their likely cause, context composition, fixed
  overhead, compactions, subagent runs — per project and host-wide, into one local ledger of counts per user. A setup
  wizard installs a hook that keeps the ledger current at no token cost and imports the history; reports come as
  text or JSON. Ships executable content.
- Added the **`mem-optimize`** extension, 0.1.0: hooks for Claude Code and Codex that advise a guided restart when a
  session grows large, carry the work into the fresh session after `/clear`, and stop the first prompt after a pause
  longer than the prompt cache lasts; after a compaction, it points the agent back to the knowledge base; and
  `MEM OPTIMIZE PAGES` lists the knowledge base pages that weigh most on sessions, with maintenance suggestions,
  changing nothing. Installed by a setup wizard. Ships executable content.

### Changed

- `MEM HELP` accepts an optional extension id: `MEM HELP <extension-id>` is the explicit form of a help request.
- An extension declaring executable content may now be **listed** in the catalogue offer while
  `extensions_allow_executable_content` is false, marked as needing the setting; choosing it leads to a request to
  enable it. Outside the offer, such an extension is still never proposed.
- Executable content **must** run without visible windows: no process it starts may open a console or other window
  on the user's desktop (on Windows, `CREATE_NO_WINDOW` or a windowless interpreter, never `DETACHED_PROCESS`). Scripts and tests the agent
  writes and runs **should** do the same.

### Configuration

- No changes.

## 1.1.8 - 2026-10-10

### Added

- Added **agent credit**. With `agent_credit: false`, the default, the agent adds no line crediting an AI agent,
  model or tool — no `Co-authored-by:` trailer naming it, no "Generated with" line, no assistant signature — to
  commit and tag messages, pull or merge request descriptions, release notes or code comments, including when its
  own tooling adds one by default. An explicit request for a specific commit is honored; trailers crediting people
  are unaffected; history is never rewritten.
- Whatever `agent_credit` says, the agent commits, tags and pushes **as the user**: the configured git identity and
  the configured credentials, never an `--author`, `user.name` / `user.email` override, `GIT_AUTHOR_*` /
  `GIT_COMMITTER_*` variable or credential naming an agent, unless the user explicitly asks.
- Added the **`mem-workspace`** extension, 1.0.0: the knowledge base in a private repository beside a public one,
  under a workspace folder that is not a repository, with an optional wiki. It provides `MEM WORKSPACE`
  (cross-repository status), `MEM WORKSPACE CHECK` (layout, and no private path or knowledge base file in a public
  repository, including its history) and `MEM WORKSPACE INIT` (records the roles in `custom/workspace.md`, its
  bootstrap entry, after confirmation). Read-only local `git` only, no external actions. While active, the agent
  routes each file to its repository, moves tracked files with `git mv` and commits the move on its own, and lists
  pending commits per repository in push order. Ships a setup and migration guide, including carrying history
  across repositories, and adapters for Visual Studio and VS Code.

### Configuration

- Added `agent_credit: false`.

## 1.1.7 - 2026-10-09

### Added

- Added **retention** for agent temporary files. At the start of a session the agent deletes every top-level
  entry of `agent_tmp_dir` unused for `agent_tmp_retention_days` days. Age is the newest modification time inside
  the entry, so a cache reused every day never expires; entries are deleted whole, never file by file, so an
  isolated build is never left half-deleted.
- Added a **layout** inside the folder: a reused cache keeps a fixed name such as `build/`; everything else goes
  in one folder per task, `YYYY-MM-DD-<slug>/`.
- The end-of-session checklist now checks that nothing the user needs is left only in `agent_tmp_dir`, the
  guarantee retention depends on.

### Changed

- Corrected the reason given for the folder's location: the .NET SDK excludes folders whose name begins with a dot
  from a project's default items, as well as `bin/` and `obj/`. The name of `agent_tmp_dir` should therefore begin
  with a dot.
- Covered three cases the 1.1.6 rule did not: a repository root that is itself a project folder, a workspace of
  several repositories that is not one, and `git check-ignore` run outside any repository (exit code 128), where
  the folder still gets its `.gitignore`, which also marks it as the agent's.
- `README.md`: `/MEM/` is described as a convention, not a requirement for `KB_ROOT`; apostrophes normalized to
  ASCII.

### Configuration

- Added `agent_tmp_retention_days: 7`. `0` disables retention.

## 1.1.6 - 2026-10-08

### Added

- Added **agent temporary files**: everything the agent produces for its own use — alternate build output, test
  runs, scratch scripts, intermediate conversions — goes in one folder at the repository root, and nowhere else.
- The folder is excluded from git **before** it is created. The agent checks with
  `git check-ignore -q <agent_tmp_dir>/probe`; if the folder is not ignored, its first file is a `.gitignore`
  containing `*`, which touches no tracked file. A root `.gitignore` line remains available with confirmation.
- A pre-existing folder with that name is not adopted: one the agent did not create is never emptied, and the
  agent asks before writing into it.
- Added a rule for **isolated builds**: when an IDE holds the regular build's outputs, the agent builds into
  `<agent_tmp_dir>/build/` and redirects intermediates as well as outputs — on .NET 8 and later with
  `dotnet build --artifacts-path`.

### Configuration

- Added `agent_tmp_dir: ".tmp"`.

## 1.1.5 - 2026-10-05

### Added

- Added **libraries and runtimes** to `mem-toolbox`. `python` and `node` are catalogue entries of the new
  `kind: runtime`; a library declares `requires: <runtime>`, its `package` name, and its `import` name where the
  two differ.
- Added **agent environments** to `mem-toolbox`: one per runtime, per host, recorded in the host file as
  `<runtime> env`. Whether it is a dedicated environment under `<tools root>/envs/` or the system interpreter is
  always asked, never preset, and the trade-offs are stated every time.
- Added **approved installs**. The agent may install a package into the dedicated environment after explicit
  approval naming package, version, environment and registry, and only a name taken from a catalogue entry or
  given by the user. Runtimes, CLI tools and system interpreters remain proposal-only. `mem-toolbox` therefore
  now declares `external actions: yes`, and the approval is required even when
  `extensions_allow_external_side_effects` is true.
- Added `min version` to catalogue entries, and the `outdated` status for a tool that works but is below it.
- Added `MEM TOOLS CHECK`, which probes runtimes and agent environments on request and writes only the host file.
  It never installs, never reaches the network, and never runs at session start.
- Added 18 catalogue entries: `python`, `node`, `reportlab`, `pypdf`, `pdfplumber`, `qpdf`, `pandoc`, `typst`,
  `python-docx`, `openpyxl`, `python-pptx`, `pillow`, `svgo`, `exiftool`, `pandas`, `duckdb`, `jq`,
  `matplotlib`, each licence read from upstream on 2026-10-05.

### Changed

- `mem-toolbox` is now 1.0.2. Its catalogue covers media, documents and data, split into per-domain sub-indexes
  — `catalog/index.media.md`, `index.documents.md`, `index.data.md` — under a `catalog/index.md` that now lists
  runtimes and domains.
- "The agent never installs" now has one exception, bounded by isolation: an approved package into the dedicated
  environment, which deleting one folder undoes. Entries still never carry an install command.
- The boundary with `references/` now also covers project dependencies: a library the product depends on belongs
  to the project's own manifest, never to an agent environment.

### Configuration

- No option was added, removed or renamed.

## 1.1.4 - 2026-08-17

### Added

- Added **executable content** as a declared, separately approved kind of extension file. An extension whose
  base files are *run* rather than read declares `executable content: yes`; installing or updating it requires
  approval naming those files as executable, and `extensions_allow_executable_content` — default `false` —
  gates it entirely.
- Added `extensions_allow_executable_content: false`.
- Added **subcommands** to the command grammar: `MEM <COMMAND> [<SUBCOMMAND>] [target]`. An extension declares a
  closed set in its base `index.md`; a token outside that set is a target, and a target beginning with `./` is
  always a target. Core commands declare none, and an extension may not add one to a core command.
- Added a naming rule for extension configuration options: `extensions_<id>_<option>`, so a project-authored
  extension cannot collide with a future core option.
- Added extension version checking. Every `MEM.md` update now also compares each installed extension's declared
  version against the version the manifest offers, and reports the gap in the daily log and in `MEM STATUS`.
- Added `extensions_check_updates: true`, which governs that check.
- Added the **bootstrap entry**: an extension may declare one file under its own `custom/` that is created at
  installation rather than on first write. It is the single exception to "an absent `custom/` is normal".
- Added `ffmpeg` to the `mem-toolbox` catalogue, with transcoding, frame extraction, audio-track work and media
  inspection. The catalogue's scope widens from image processing to media processing.
- Added a tools-directory convention to `mem-toolbox`: `<tool-id>/<version>[-<variant>][-<target>]/`, so the
  tool name is what you scan for and several builds of one tool coexist.

### Changed

- `mem-toolbox` is now 1.0.1. Its per-host file `custom/installed/<host>.md` is its bootstrap entry: created at
  installation with host, OS and tools root, before any tool has been probed.
- `mem-toolbox` now asks two questions at installation and records both in the host file: **where portable tools
  live on this host** (`tools root`, never guessed, `none` a valid answer) and whether `custom/installed/` is
  kept under source control. The source-control default is unchanged — yes, committed — but it is now an
  explicit question rather than a silent default.
- Knowing the tools root lets an installation proposal name the exact directory an archive should be unpacked
  into, instead of only naming a tool. It remains a sentence in a proposal: the agent still never downloads,
  unpacks, moves or deletes anything under that root.
- Renamed the catalogue entry `realesrgan-ncnn-vulkan` to `realesrgan`. The id names the tool; `ncnn-vulkan` is
  one implementation of it and belongs to the build path, not to the catalogue id.
- The installed-entry schema gains `tools root` and `source control`, and `version` now explicitly means the
  version the tool *reported*, not the one written on its folder.
- `EXT.md`'s `version` is now formally a copy: an extension's base `index.md` is authoritative when the two
  disagree.

### Compatibility

- **The definition of an extension changed.** "An extension is stored instruction text… it must not grant
  itself permissions that `MEM.config.md` denies" now applies to instruction text only, and says so. For
  executable content the specification states plainly that there is no enforcement point, and replaces the
  guarantee with a review obligation: such content must be small enough to review. Extending the old sentence
  to cover code would have left a promise nothing could keep.
- Executable content is delivered **into the consuming repository**, so an extension update arrives as a
  reviewable diff rather than an opaque package version. That is the property the mechanism trades for.
- Projects that do not set `extensions_allow_executable_content: true` see no change: no such extension is
  proposed, and none is run.
- Subcommands are **positional and command-scoped**, unlike `MEM FORCE`, which remains a modifier applying to
  the whole request regardless of position. The two mechanisms are distinct and the terms are not synonyms.
- The grammar change is backwards compatible: a command with no declared subcommands parses exactly as before,
  and every existing invocation keeps its meaning.
- The version check **reports and proposes; it never installs**. A version gap is not authorization, for the
  same reason that being listed in the manifest is not authorization.
- An extension absent from the manifest is reported as *unchecked*, never as outdated. If the manifest cannot be
  fetched, MEM says versions could not be checked rather than assuming they are current.
- `extensions_enabled: false` suppresses the check entirely.
- One configuration option was added; none was removed or renamed.
- Renaming a catalogue entry is a file rename in a base layer, and an update **writes** the manifest paths
  without deleting anything. Installations upgrading from 1.1.3 keep the orphaned
  `catalog/realesrgan-ncnn-vulkan.md` until it is removed by hand. See `MEM.upgrade.md`.

## 1.1.3 - 2026-08-01

### Added

- Added the `mem-toolbox` extension: which CLI tool to use for a task, and whether it is available on the current
  host.
- Added `MEM TOOLS`, read-only, listing known tools with their capability, availability, and stale verifications.
- Added `TOOL.template.md`, with separate schemas for a portable catalogue entry and a per-host installed entry.
- Added an initial catalogue scoped to image processing: ImageMagick, vips, oxipng, resvg, and
  realesrgan-ncnn-vulkan, each with its licence read from upstream and dated.

### Changed

- The manifest carries a second entry, so an unresolved capability can lead to an installation proposal.

### Compatibility

- Availability is recorded per host, never inside a catalogue entry, so a shared knowledge base cannot make an
  agent on another machine assume a tool is present and skip asking.
- Per-host files are written automatically because they record an observation; catalogue entries require
  confirmation because they are an editorial judgement.
- Precedence is **custom wins**, the opposite of `mem-commands`, and the override is disclosed on first use.
- The agent never installs a tool: entries carry URLs, never install commands.
- No configuration options were added, removed, or renamed.

## 1.1.2 - 2026-08-01

### Added

- Added the `mem-commands` extension, the first entry in the manifest.
- Added `MEM REVIEW <target>`: assesses a plan, task, or troubleshooting document before or independently of its
  implementation, without treating unbuilt work as a defect.
- Added `MEM CHECK <target>`: assumes the work was declared complete and verifies it against the implementation
  that exists, including the diff, the source, and build and test outcomes.
- Added `MEM DEFINE <COMMAND>`: authors a project-specific command from `COMMAND.template.md` into
  `custom/`, the extension's only writing operation.
- Added `COMMAND.template.md`, the definition schema, with `mode`, `shell`, and `external` as permission fields.
- Added a shared procedure for the review commands: target resolution, evidence labelling, four severity levels,
  five verdicts with a fixed precedence, and a fixed report layout.

### Changed

- The manifest now carries its first catalogue entry, so an unresolved `REVIEW`, `CHECK`, or `DEFINE` leads to an
  installation proposal rather than a dead end.

### Compatibility

- `REVIEW` and `CHECK` are read-only: they never modify code, change an item's status, move files, or commit.
  Reports are returned in the conversation and persisted only on request.
- `CHECK` runs only build and test commands explicitly configured in `MEM.config.md`, never auto-detected ones,
  and subject to `extensions_require_confirmation`. Anything not run is reported as `Unverified`.
- `DEFINE` writes only under `extensions/mem-commands/custom/`, with confirmation.
- No configuration options were added, removed, or renamed.

## 1.1.1 - 2026-08-01

### Added

- Added the extension manifest at `src/extensions/manifest.md`: which extensions MEM distributes, what each
  provides, and the exact file list of each base layer.
- Added `src/extensions/EXT.index.template.md`, the registration template the knowledge base structure has
  referenced since 1.0.4.
- Added the authorization model: the manifest governs what may be **proposed**, while an extension is loaded
  only when its files are present locally and it is registered `active` in `EXT.md`.
- Added the approval / disclosure boundary. Acquiring or mutating — installing, writing files, external actions,
  running commands — requires explicit approval. Using an extension already registered `active` requires
  disclosure on the acknowledgement line instead, since registration is the approval.
- Added the installation proposal: proposed at most once per session, never performed unprompted, confirmed with
  the file list and the source URL, and recorded as `status: declined` when refused.

### Changed

- The manifest is now the update set: an update writes only the paths it lists, so `custom/` folders and
  `EXT.md` are project-owned by construction.
- Manifest paths are relative to `KB_ROOT` and must not hardcode a folder name such as `MEM/`.
- Updating `MEM.md` no longer implies updating extensions: `mem_update_url` carries `MEM.md` alone.
- An extension not listed in the manifest discloses its provenance the first time it is used in a session.

### Configuration

- Added `mem_manifest_url`.

### Compatibility

- Installation is still a single `MEM.md`. Extensions are installed on demand, with confirmation.
- With `extensions_enabled: false`, no installation is ever proposed.

## 1.1.0 - 2026-08-01

### Added

- Added reserved commands: the grammar `MEM <COMMAND> [target]`, activation and non-activation rules, the
  acknowledgement line, the resolution order, and the dispatch table covering unknown, absent, disabled, and
  broken-registration cases.
- Added the core commands `MEM HELP`, `MEM STATUS`, `MEM INIT`, `MEM UPDATE`, `MEM LINT`, and `MEM FORCE`.
- Added the base / custom layer pattern for extensions, including the requirement that each extension declare
  its own precedence and point to `custom/index.md`.
- Added a required registration schema for entries in `extensions/EXT.md`.

### Changed

- `extensions/EXT.md` is now read at session start when extensions are enabled, because it is the routing table
  for reserved commands.
- The knowledge base structure shows `custom/` inside an extension folder.
- Extension updates replace base-layer files only; deleting and reinstalling an extension folder is forbidden.

### Compatibility

- Prompts containing no reserved command behave exactly as in 1.0.4.
- No configuration options were added, removed, or renamed.
- Installation is unchanged: a single `MEM.md` file.
- 1.0.4 is the earliest documented upgrade baseline.

## 1.0.4 - 2026-04-30

### Added

- Added `CHANGELOG.md` for human-readable release notes.
- Added `MEM.upgrade.md` for sequential version-to-version upgrade instructions.
- Added the `mem_upgrade_url` configuration option.
- Added MEM update guidance requiring agents to check upgrade notes after successful updates.

### Changed

- Reworked dynamic item management for `tasks/` and `troubleshooting/`.
- Introduced `index.md`, `current/`, and `done/` under dynamic areas.
- Reframed `archive/` as a place for obsolete or superseded knowledge, not ordinary completed work.
- Renamed "Operational Extensions" to "Extensions" in user-facing MEM documentation.
- Renamed extension-related configuration options so they share the `extensions_` prefix.
- Simplified extension confirmation configuration to `extensions_require_confirmation`.
- Renamed extension "external side effects" wording to "external actions" in documentation.
- Linked the changelog and upgrade guide from `README.md`.
- Updated `README.md` examples to match the `tasks/current/`, `tasks/done/`, `troubleshooting/current/`, and `troubleshooting/done/` structure.
- Updated routing, end-of-session checks, linting checks, and first-time initialization paths.

### Configuration

- Added `mem_upgrade_url`.
- Removed `auto_archive_completed_items`; use the area-specific options instead.
- Replaced `archive_completed_tasks` with `move_completed_tasks_to_done`.
- Replaced `archive_resolved_oneoff_troubleshooting` with `move_completed_troubleshooting_to_done`.
- Replaced `enable_operational_extensions` with `extensions_enabled`.
- Replaced `allow_extension_external_side_effects` with `extensions_allow_external_side_effects`.
- Replaced `require_confirmation_for_extension_side_effects` with `extensions_require_confirmation`.

