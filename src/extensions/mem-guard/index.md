# Extension: `mem-guard`

Enforces `MEM.md`, "Agent credit": with `agent_credit: false`, no line crediting an AI agent, model or tool reaches
version control, whichever agent writes it. A written rule is not enough: tools add credit lines by default, and agents
have typed them by hand with attribution switched off in their settings and the rule in their instructions. mem-guard
turns the rule into checks that refuse the line — git hooks in the project's repositories, hooks in the agents
installed on the machine, the rule at the top of their instruction files.

It changes files outside the repository and every repository it is installed into, so it is optional: nothing is
installed until the user asks, on each machine, and `uninstall` takes all of it out again.

- **version**: 1.5.1 (it continues the numbering of the guard script that core 1.4.2 shipped)
- **provides**: `GUARD`
- **subcommands**: `CHECK`, `INSTALL`, `REMOVE` - closed set
- **precedence**: base
- **external actions**: yes - the agents' settings and global instruction files, Claude Code's project memories,
  `~/.mem/guard/`, the git hooks of the project's repositories; with the template option, `init.templateDir` in the
  global git configuration
- **executable content**: yes - `runner/mem-guard.sh` (POSIX sh, run by `sh`; Python 3 only to merge the agents'
  JSON settings)
- **default mode**: may-write (only after the user confirms what it changes)
- **clients**: Claude Code, Codex, Factory Droid, Qwen Code, Cursor, OpenCode, Kilo Code (hooks); Gemini CLI and
  Windsurf (instruction file only: no command hook mem-guard can use)
- **customization**: none - no `custom/` layer. The one setting is the core's `agent_credit`.

## Commands

| Command | What it does |
|---|---|
| `MEM GUARD` or `MEM GUARD CHECK` | Runs `check` for this machine and the project's repositories and reports it; when something is missing, proposes `MEM GUARD INSTALL`. Read-only |
| `MEM GUARD INSTALL` | Shows what the install changes, asks the two optional questions below, and after one confirmation runs `install`, then `install-repo` on the project's other repositories and `install-project` |
| `MEM GUARD REMOVE` | Explains what `uninstall` takes out and gives the user the command to run: the agent hooks refuse it from an agent, since removing the guard is the user's decision |

## What it installs

| Layer | What it does | Where |
|---|---|---|
| git hooks | `commit-msg` refuses a message crediting an AI agent, model or tool; `pre-push` refuses outgoing commits and annotated tags that do, among those made by this user (`user.email`) after the guard was installed there — older history and others' commits are never judged. A hook already present keeps running: a shell hook gets the guard's lines at its top, any other is renamed `<hook>.mem-chained` and run by the guard's own hook. For `commit-msg` the existing hook runs first and the check judges the message it leaves, since it may add lines to it; for `pre-push` the check runs first | each repository of the project, in the hooks folder git uses (`git rev-parse --git-path hooks`), with a copy of the script |
| git template | optional (`--template`): the same hooks for repositories created or cloned later, through `init.templateDir`. It reaches every new repository, MEM's or not, so it is offered, never assumed | the machine |
| agent hooks | before a shell command runs (only the command is read, so editing files is never refused): refuse a commit, tag, push or pull request command that credits an AI or carries any co-author trailer, `--no-verify`, changes to `core.hooksPath` or `init.templateDir`, changing or deleting the guard's hooks, and `uninstall`. Before a forge's or git's MCP tool runs — a connector's `create_pull_request`, `merge_pull_request`, `push_files`, `git_commit` — the same refusal for its title, body, message and description fields; a file's content is not judged. At session start: the session check. At each prompt: the rule | the machine, for each client installed; they apply in every project |
| instructions | the rule at the top of each client's global instruction file — `CLAUDE.md`, `AGENTS.md`, `GEMINI.md`, `QWEN.md`, a Cursor rule, Windsurf's global rules — and, with `install-project`, of the instruction files the project already has; a note in every Claude Code project memory; Claude Code's `attribution` emptied and `includeCoAuthoredBy: false` | the machine; the project |

The guard never sets `core.hooksPath`: set globally, it silences every repository's own hooks, and hook managers
refuse to install under it. Where a repository's hooks folder is versioned in its working tree, the guard writes
nothing there, since that would change the project for everyone: it reports it, and the agent asks the user. Where
`core.hooksPath` is already set globally — by the user or a hook manager — every repository without a hooks folder of
its own uses that folder, so the guard there acts in all of them: it goes there only with `--template`, the same choice
of every repository. Without it `install-repo` reports such a repository as missing and leaves the folder alone.

A repository whose `MEM.config.md` sets `agent_credit: true`, committed and unchanged since, gets no git hooks:
`install-repo` removes those a git template put there, and the hooks themselves let everything through in it. Where the
hooks folder serves other checkouts too — linked worktrees share it, and so may a `core.hooksPath` folder — the hooks
stay, for the others' sake, and still let everything through in this checkout. A setting written but not committed does
not count, so an agent cannot switch the guard off by writing the file.

## Session start

The client hooks run `session-check` at every session start, in every project. It refreshes the current repository's
git hooks only where the guard belongs — the repository's knowledge base registers mem-guard `active`, or the guard was
installed there before (`install-repo`, the git template) and no knowledge base there registers it `disabled` or
`declined` — keeps the Claude Code notes current, and reports what else is missing.

Its `EXT.md` registration lists as triggers `MEM GUARD`, session start, and a commit, tag or command the guard
refused, so that this section is read when a session opens. When mem-guard is `active` in this project, the agent
**must**, at session start:

- when no client hook ran the session check, run it: `sh ~/.mem/guard/mem-guard.sh session-check < /dev/null`, and
  report what it found; with the user's approval, run `install` for what is missing;
- when `~/.mem/guard/mem-guard.sh` does not exist, the guard is not installed on this machine: say so and propose
  `MEM GUARD INSTALL`, at most once per session. A refusal is recorded in `~/.mem/guard/declined` (one line: the date)
  and honored on this machine, in every project, until the user asks.

## Installing

`MEM GUARD INSTALL`, the catalogue offer and the upgrade show **one** confirmation that names what changes:
`~/.mem/guard/`, the hook settings of each client installed (Claude Code `settings.json`, Codex `hooks.json`, Factory
Droid, Qwen Code, Cursor `hooks.json`, the OpenCode and Kilo Code plugins), each client's global instruction file, the
notes in Claude Code's project memories, and the git hooks of each repository of the project — the code repositories
of a `mem-workspace` layout included. In the same round it asks:

- **the git template** — whether repositories created or cloned later get the hooks at creation (`--template`).
  Without it they get them at their first session in a project with mem-guard active, or from `install-repo`. Once the
  template holds the guard's hooks, every `install` keeps them current. When `core.hooksPath` is set globally, the same
  answer puts the guard in that folder, for every repository — say so in the question;
- **a setting that switches every hook off**, when one is set — Claude Code's or Factory Droid's
  `disableAllHooks: true`, Codex's `[features] hooks = false`: whether to set it back on (`--hooks-on`). The user may
  have switched it off for a reason; without their answer it stays, and `check` reports the guard's hooks as missing.

Then, from `KB_ROOT`:

```text
sh extensions/mem-guard/runner/mem-guard.sh install [--template] [--hooks-on]
sh ~/.mem/guard/mem-guard.sh install-repo <repository>...
sh ~/.mem/guard/mem-guard.sh install-project
```

`install` copies the script to `~/.mem/guard/mem-guard.sh` — always with `LF` line endings, whatever the checkout did
to the copy in the knowledge base; a copy with `CRLF` runs anyway, under any `sh`, through a temporary `LF` copy of
itself — then sets up the machine and the current repository. It backs up every settings
file it changes under `~/.mem/guard/backups/`, merges instead of overwriting, and changes nothing that is already
current. `install-project` writes tracked files: show the diff and commit it. Codex runs a new or changed hook only
after the user trusts it with `/hooks` in Codex: say so.

Python 3 merges the clients' JSON settings. A hooks file that is not valid JSON, or a machine without Python 3, is
reported and makes the install exit 1; that client's hooks are then added by hand, as hook commands of the form
`"<absolute sh>" "<home>/.mem/guard/mem-guard.sh" <sub> --client <id>`: `agent-hook` before each tool or shell command
(Claude Code: `PreToolUse`, matcher `Bash|PowerShell|mcp__.*`), `session-check` at `SessionStart`, `reminder` at
`UserPromptSubmit`. On Windows Codex runs a hook's `commandWindows` in PowerShell, which needs the call operator before
a quoted path: `& "<absolute sh>" ...`. Cursor takes only `agent-hook`, as a `beforeShellExecution` and a
`beforeMCPExecution` hook, in the `&` form on Windows. Remove hand-made hooks and instruction lines that did the same
job, after showing them, once the guard's are in place.

**Updating**: an update of mem-guard writes `runner/mem-guard.sh` in the knowledge base; then run
`sh extensions/mem-guard/runner/mem-guard.sh install` again on each machine that has the guard — it keeps the earlier
answers: the template stays if it is there, and no setting is switched back on without `--hooks-on`. Hooks copied into
repositories are refreshed by `install-repo` or by the next session check there.

## Checking

`check [<repository>...]` reports, on the machine and in each repository, what is missing; `--machine` the machine
only. A part is `ok` only when `install` would leave it as it is: a hook file is compared whole with the hook the guard
writes, a client's settings are read as JSON, and a setting that switches hooks off — globally, or in a project's
`.claude/settings.json`, `.claude/settings.local.json` or `.codex/config.toml` — is reported as missing, and so is a
Codex hook with no trust entry in `config.toml`. A rule block whose markers do not pair up — a start without its end, a
second start before the end, more than 40 lines inside — is left untouched and reported, since the lines inside could
be the user's. The git template is reported as a note while the user has not chosen it.

`MEM LINT` runs `check` too and reports what is missing.

## Rules for the agent

While the guard is installed, the agent **must**:

- when a commit, tag or command is refused, remove the line and try again — never work around the refusal;
- never bypass or weaken the guard: no `--no-verify`, no `core.hooksPath`, no edits to its hooks, to the clients'
  hook settings or to its blocks, no `uninstall-repo`, `uninstall-template` or `uninstall`. Removing it is the user's
  decision, and the user runs the command;
- check a pull request or release body kept in a file with `sh ~/.mem/guard/mem-guard.sh scan <file>` before using it.

## Removing

`MEM GUARD REMOVE` tells the user what each command takes out, for them to run in their own terminal:

| Command | Takes out |
|---|---|
| `sh ~/.mem/guard/mem-guard.sh uninstall-repo [<repository>...]` | the git hooks of those repositories, giving back the hooks that were there before. Linked worktrees share one hooks folder, so the other worktrees of a repository lose the guard too: the command names them. A repository that uses the global `core.hooksPath` is left alone: that folder serves every repository, and `uninstall-template` takes the guard out of it |
| `sh ~/.mem/guard/mem-guard.sh uninstall-template` | the guard's hooks in the git template and in a global `core.hooksPath`; `init.templateDir` too, when it is the guard's own template |
| `sh ~/.mem/guard/mem-guard.sh uninstall [<repository>...]` | everything: the agent hooks and plugins, the rule blocks (a file that held only the rule is deleted), the Claude Code notes, the template, the git hooks of every repository listed in `~/.mem/guard/repos` and of each one named, and last the script |

The script goes only when everything else came out: when something cannot be changed — a settings file that cannot be
written, one that is not valid JSON — `uninstall` reports it, exits 1 and keeps the script, which the hooks left behind
still run; fix what it reports and run it again. The same holds for each hooks folder: while a hook there cannot be
taken out, the folder keeps its copy of the script, the repository stays in `~/.mem/guard/repos`, and
`init.templateDir` stays set for a template; the command exits 1. Claude Code's attribution settings and the backups in
`~/.mem/guard/backups/` stay. A repository the guard did not list
— created from the git template, or set up by core 1.4.2, which kept no list — keeps its hooks until `uninstall-repo`
runs there. Then set mem-guard's `status` in `EXT.md` to `disabled`, so that the session check leaves the project's
repositories alone and the installation is not proposed again; the rule in "Agent credit" still applies.

## Limits

A person can still bypass the git hooks with `--no-verify`: the guard binds agents, and a person's own commit is
theirs. An agent's file-editing tools could still change a hook or a client's settings; the session check reports it
and reinstalls the repository's hooks. Factory Droid and Qwen Code get the plain command form; on Windows mem-guard
does not know which shell they start, so `check` cannot prove that their hooks run there. Codex's trust hash is not
documented: a missing entry proves a hook untrusted, but an entry left from an earlier definition is not detected, so
after an update that changes Codex's hooks the user trusts them again.

The script runs outside the agent: once installed, the git hooks run whatever `extensions_allow_executable_content`
says, since git starts them. The setting governs what the agent runs and proposes.

## Files

| Path | What it is |
|---|---|
| `runner/mem-guard.sh` | The guard: every command above, the hooks' checks, the clients' settings. `sh runner/mem-guard.sh` alone lists the commands |
| `~/.mem/guard/mem-guard.sh` | The installed copy every hook runs; machine state, never synced |
| `~/.mem/guard/repos` | The repositories the guard put its hooks in, for `uninstall` |
| `~/.mem/guard/backups/<timestamp>/` | Each settings file as it was before the guard changed it |
| `~/.mem/guard/git-template/` | The git template, when the user chose it and no other was set |
| `~/.mem/guard/declined` | The user declined the installation on this machine |
| `<hooks>/commit-msg`, `<hooks>/pre-push`, `<hooks>/mem-guard.sh` | In each repository, with `<hook>.mem-chained` when a non-shell hook was there before |
