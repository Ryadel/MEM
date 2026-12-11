<p align="center">
  <img src="./img/MEM-logo.svg" alt="MEM logo" width="40%">
</p>

# MEM: Markdown Embedded Memory

**MEM** is a Markdown-based operating memory layer for AI-assisted projects.

It gives AI agents a readable, indexed and persistent project memory that can be stored in the repository, reviewed by humans, updated over time and reused across sessions. Its purpose is simple: prevent useful project context from disappearing inside chat history.

MEM is designed for software projects, technical documentation, infrastructure repositories, security work, editorial workflows and any long-running technical activity where context, decisions and troubleshooting knowledge matter.

Release notes are tracked in [CHANGELOG.md](CHANGELOG.md). Version-to-version migration steps are tracked in [MEM.upgrade.md](MEM.upgrade.md).

## Compatibility

MEM does not require a specific runtime, dedicated SDK or proprietary integration: it is compatible with any AI coding assistant or LLM agent that can read Markdown files, inspect a repository and update project files.

This means it can be used with tools such as **Claude Code**, **OpenAI Codex**, **GitHub Copilot**, **Cursor**, **Windsurf**, **Visual Studio Code** with AI extensions, **Visual Studio** with chat extensions or coding assistants, as well as any custom agent based on models such as GPT, Claude, Gemini, Llama or similar.

The only practical requirement is that the tool can access the `MEM.md` file and treat it as the project's persistent operating context. From that point on, MEM remains vendor-independent: the agent reads the instructions, consults the knowledge base, updates logs and documentation, and keeps the context aligned with the repository according to the rules defined by the project.

## How to use

Installing and using MEM is incredibly simple: you can choose between automatic (LLM-driven) or manual (user-driven) install.

### Automatic install

The fastest way is to give your AI coding assistant or LLM agent the URL of the latest `MEM.md` file and ask it to install MEM in your project.

A typical prompt can be:

```text
Download the latest MEM.md file from https://raw.githubusercontent.com/Ryadel/MEM/main/src/MEM.md
and place it under /MEM/MEM.md in this repository.

Then read and apply /MEM/MEM.md as the persistent operating memory for this project.
Initialize the MEM knowledge base if required, 
then inspect the project before making implementation claims.
```

The agent should create the target folder if it does not exist, save the file locally, then use it as the bootstrap memory for the project.

### Manual install

1. Get the latest version of the `MEM.md` file from the MEM GitHub repository.
2. Place it under a suitable root-level folder of your project, such as `/MEM/`.
3. Open your favourite AI coding assistant or LLM agent.
4. Ask the agent to read and apply the `MEM.md` file before doing any non-trivial work on the project.
5. Let the agent initialize or update the project knowledge base as work progresses.

`/MEM/` is a convention, not a requirement. The folder that contains `MEM.md` is the knowledge base root, `KB_ROOT`, wherever it is: a differently named folder, a subfolder, or even a separate repository beside the code — the `mem-workspace` extension describes that last layout, for keeping the knowledge base out of a public repository.

A typical first prompt can be:

```text
Read and apply /MEM/MEM.md as the persistent operating memory for this project.
Initialize the MEM knowledge base if required, 
then inspect the project before making implementation claims.
```

From that point on, the agent can use MEM as the project's persistent context layer: it can read existing documentation, update daily logs, record decisions, preserve troubleshooting notes and keep the knowledge base aligned with the actual source code.

## What is MEM

AI agents can help with coding, analysis, refactoring, documentation and troubleshooting, but they still lose operational context too easily.

A session may produce:

- a useful explanation of how a module works;
- a bug diagnosis and its solution;
- a technical decision;
- a refactoring plan;
- project-specific conventions;
- notes about files, commands, dependencies or constraints.

Without a durable project memory, that knowledge often remains trapped in a conversation and becomes hard to recover later.

MEM solves this by turning Markdown files into a structured project knowledge base that agents can read before doing meaningful work and update after producing durable information.

## Core idea

MEM is built around a bootstrap file named `MEM.md`.

When an AI agent is asked to work on a project, it should read `MEM.md` first. That file defines how the project memory is loaded, where the knowledge base lives, which files should be consulted, when the memory should be updated and which rules apply to the current project.

The source code remains the implementation source of truth. MEM acts as the maintained explanation layer: it documents how the project works, why decisions were made, which conventions apply, what changed and what should be remembered for future sessions.

## Key features

### Persistent project memory

MEM gives each project a durable memory that survives individual chat sessions. The knowledge base can store architecture notes, project documentation, conventions, decisions, tasks, troubleshooting notes, references and daily activity logs.

### Markdown-first design

All project memory is stored in plain Markdown files. This keeps MEM easy to read, easy to version, easy to review in pull requests and easy to edit without a dedicated platform.

### Structured knowledge base

MEM uses a clear folder structure so information has a predictable place. Architecture goes under `architecture/`, decisions under `decisions/`, troubleshooting notes under `troubleshooting/`, daily logs under `logs/`, and so on.

### Activity logs

Daily logs preserve meaningful work performed during a session without storing raw conversation history. A good log captures what changed, which files were touched, what remains pending and which notes may help future sessions.

### Reserved commands

MEM defines a small set of commands the agent recognises when they appear on their own line in a prompt, such as `MEM HELP` or `MEM STATUS`. They make frequent operations deterministic: the agent follows a documented procedure instead of inferring one from prose.

### Remote MEM source

MEM can be loaded from a remote source. In this mode, the local `MEM.md` acts as a bootstrap loader and the active operating context is fetched from a configured remote URL.

This is useful when multiple repositories need to share common agent behavior, documentation rules, safety boundaries or operational conventions.

### Extensions

MEM supports optional task-specific extensions through the `extensions/` folder. Extensions can define routines, checklists, commands, API calls, notification flows or other operational behavior that does not belong in the general project knowledge base.

External actions, such as deploys, HTTP requests, ticket creation or writes to external systems, require explicit confirmation unless the project configuration allows them.

## Default knowledge base structure

A typical MEM knowledge base looks like this:

```text
KB_ROOT/
  MEM.md
  MEM.config.md
  MEM.remote-cache.md
  MEM.index.md
  MEM.project.md
  MEM.upgrades.md
  architecture/
  docs/
  conventions/
  decisions/
  logs/
  drafts/
  tasks/
    index.md
    current/
    done/
  troubleshooting/
    index.md
    current/
    done/
  references/
  glossary/
  changelog/
  archive/
    index.md
  extensions/
    EXT.md
    EXT.index.template.md
    <extension-id>/
      index.md
      <base-content>/
      custom/
        index.md
```

## Main files and folders

### `MEM.md`

The bootstrap memory for the project. It defines the general operating rules for the AI agent and the knowledge base.

### `MEM.config.md`

Optional project-specific configuration. It can override default values such as language, link style, build commands, test commands, remote MEM settings and extension behavior.

### `MEM.index.md`

The navigation entry point of the knowledge base. It should list important pages grouped by category, with short descriptions.

### `MEM.project.md`

A high-level description of the project: name, purpose, domain, stack, runtime environments, dependencies, repository structure, known constraints and notes for future agents.

### `MEM.upgrades.md`

The record of which upgrade steps this project has applied, declined or postponed — written by upgrades, committed, so that a step is done once for everyone who works on the project. See [Upgrades](#upgrades).

### `architecture/`

Current architecture documentation. These files should describe how the system works now, not how it should ideally work.

### `docs/`

Broader technical and functional documentation, such as feature overviews, onboarding notes, local setup instructions, release process notes or API documentation.

### `conventions/`

Project-specific rules and patterns: coding style, naming, comments, testing, Git usage, errors, logging, API design, database conventions and security practices.

### `decisions/`

Architecture Decision Records. Use this folder for meaningful technical decisions, especially when they affect architecture, deployment, authentication, data models, dependencies or project-wide conventions.

### `logs/`

Daily activity logs named as `YYYY-MM-DD.md`. These logs should be factual and concise. They should not contain raw chain-of-thought or full conversation transcripts.

### `tasks/`

Backlog items, bugs, refactoring notes, technical debt and active work items. Use `tasks/index.md` as the task index, `tasks/current/` for open items and `tasks/done/` for closed items.

### `troubleshooting/`

Runbooks for diagnosed errors and recurring issues. Use `troubleshooting/index.md` as the troubleshooting index, `troubleshooting/current/` for active or recurring items and `troubleshooting/done/` for closed items. A troubleshooting note should include the symptom, context, known or suspected cause, solution and related files.

### `references/`

External links, useful commands, dependency references, API references and environment variable names. Do not store real secret values.

### `archive/`

Obsolete or superseded knowledge that should be preserved but no longer belongs in the active working path. Ordinary completed tasks and resolved troubleshooting items belong in their area's `done/` folder.

### `extensions/`

Optional Extensions. Each extension lives in its own folder and provides task-specific operating instructions.

## Reserved commands

A reserved command is written on its own line in the prompt:

```text
MEM <COMMAND> [<SUBCOMMAND>] [target]
```

The line must start with `MEM`, and every keyword must be uppercase. Commands apply to the current request only.

Subcommands are optional and most commands have none. An extension that offers them lists the exact set it
accepts, so a token outside that list is read as a target rather than guessed at — and if you need to act on a
file whose name happens to match a subcommand, `./NAME` always means the file. Core commands have no
subcommands, and an extension cannot add one to them.

These are available without installing anything:

| Command | Purpose |
|---|---|
| `MEM HELP` | List the available commands; `MEM HELP <extension-id>` explains one extension |
| `MEM STATUS` | Report MEM version, `KB_ROOT`, configuration in effect, registered extensions |
| `MEM INIT` | Run first-time initialization |
| `MEM UPDATE` | Update `MEM.md` from `mem_update_url` and apply upgrade notes |
| `MEM LINT` | Review the knowledge base |
| `MEM FORCE` | Re-anchor the session and report which MEM files were read and written |

`MEM FORCE` is a modifier: it applies to the whole request regardless of where it appears, and can be combined with another command.

A command is recognised only when it is genuinely an instruction. Mentioning one in a sentence, quoting one, or showing one inside a code block does not trigger it — including the examples in this document. When a command does activate, the agent announces it on the first line of its reply, so an incorrect activation is visible and can be corrected immediately.

If a command is recognised but nothing implements it, the agent says so. It will not guess what the command meant, and will not silently ignore the line.

Extensions can add further commands. Setting `extensions_enabled: false` disables everything except the core commands above.

If a command is recognised but nothing local implements it, the agent checks the extension manifest. When a distributed extension provides that command, it offers to install it — once, and never without a confirmation naming the files and the source URL.

### Commands from `mem-commands`

The `mem-commands` extension adds three more. It is not installed by default; the agent offers it the first time you use one of them.

| Command | Purpose |
|---|---|
| `MEM REVIEW <target>` | Assess a plan, task or troubleshooting note **before** it is implemented |
| `MEM CHECK <target>` | Verify work that was **declared complete** against the implementation that actually exists |
| `MEM DEFINE <COMMAND>` | Write a command of your own |

`REVIEW` and `CHECK` are the same machinery pointed at different assumptions, which is why they are one extension: `REVIEW` never treats unbuilt work as a defect, `CHECK` never takes a completion claim at face value. Both are read-only — they report findings with a severity and a verdict, and never change a file, a task status, or the repository.

`CHECK` runs your build and test commands only if you set them explicitly in `MEM.config.md`; auto-detected commands are never executed, and anything it could not run is reported as unverified rather than assumed to pass.

`DEFINE` is the exception that writes: it creates a definition under the extension's `custom/` folder, with confirmation. A project command is worth defining when a procedure has several steps, recurs, needs judgement, and costs something when a step is skipped — a release checklist rather than a one-off.

### Tooling from `mem-toolbox`

The `mem-toolbox` extension answers two questions an agent otherwise re-derives every session: which tool or library to use for a task, and whether it is actually installed here. It adds `MEM TOOLS`, which lists what is known, and `MEM TOOLS SETUP`, a wizard that records this machine's answers once.

It keeps those two answers apart, and that separation is the point. Which tool a project uses — and which minimum version it needs — is portable knowledge and belongs in the repository. Whether a tool exists at a given path is true of one machine only, so it lives in the [machine base](#machine-base), shared by every project on that computer. Where your portable tools live, and which Python or Node environment the agent uses, are asked once per computer, never once per project, and a tool found while working on one project is known in all of them. Machine paths never go into the repository: recording availability as a plain fact would let an agent on a colleague's machine read "available", skip asking you, and fail — so availability is always an observation stamped with a date, and evidence from another machine is treated as a hint rather than proof.

Observations are written automatically, since they only record what a version command answered. Catalogue entries need confirmation, because deciding "this is what we use for X" is a judgement rather than an observation. Absence is recorded too: a tool you declined is not proposed again, and a tool not found is checked again before the agent tells you it is missing.

It covers libraries as well as command-line tools, because the question is the task, not the kind of tool: "create a PDF" can be answered by `typst` or by the Python library ReportLab, and both belong in one list of candidates. A library needs a runtime, so `python` and `node` are entries too, each with a minimum version. A tool that works but is below the project's minimum is reported once per session, not on every use — and only in the project whose minimum it misses; `MEM TOOLS CHECK` checks your runtimes when you ask, and never at the start of a session.

Libraries live in an **agent environment**: one per runtime, per machine. The agent always asks whether that should be a dedicated environment — a venv, or an npm folder, under your tools directory — or the system interpreter, and tells you the trade-offs each time. Either way every project on that machine ends up with the same tools and versions; the dedicated one is isolated from everything else, needs no admin rights, and is undone by deleting one folder.

That isolation is what allows the one install the agent may perform: a package into the dedicated environment, after you approve a request naming the package, its version, the environment and the registry. Runtimes, command-line tools and anything system-wide are always left to you; the agent tells you the exact command or the exact folder. A library your *product* depends on is not agent tooling at all and stays in your project's own dependency file.

MEM ships a catalogue for media, documents and data — ImageMagick, vips, oxipng, resvg, Real-ESRGAN, ffmpeg, Pillow, svgo, ExifTool; ReportLab, pypdf, pdfplumber, qpdf, Pandoc, Typst, python-docx, openpyxl, python-pptx; pandas, DuckDB, jq, Matplotlib — with each licence read from upstream and dated. PyMuPDF and Ghostscript are left out because they are AGPL. Your own entries override the catalogue, since local knowledge is closer to the truth. Entries carry project URLs, never install commands.

### Workspaces from `mem-workspace`

A knowledge base is working memory: decisions, logs, half-finished plans. In a public repository you usually do not want it published, and a `.gitignore` line is a poor answer — the knowledge base then lives in no repository at all, with no history and no backup, one `git add -f` away from a public push.

The `mem-workspace` extension describes the alternative: the knowledge base in a **private repository beside the public one**, both in a workspace folder that is not itself a repository, with an optional wiki as a third sibling. Privacy then comes from the remote, not from an ignore rule.

| Command | Purpose |
|---|---|
| `MEM WORKSPACE` | Status of every repository in the workspace: branch, unpushed commits, changed files |
| `MEM WORKSPACE CHECK` | Verify the layout, and that nothing in a public repository points to or contains the private one |
| `MEM WORKSPACE INIT` | Detect the repositories and record which is which, with your confirmation |

All three are local: the extension runs only read-only `git` commands and never touches the network. `INIT` writes one file, the description of your workspace, after you confirm it; it lists the setup steps still missing and performs none of them. `CHECK` also tells you when a knowledge base was once committed to a public repository, because removing it from the tree does not remove it from history.

While it is active the agent knows which repository each file belongs to, moves tracked files with `git mv` so their history follows, and before calling a change done lists what is left to commit in each repository, in push order. It never commits or pushes unless you ask. The extension also ships a step-by-step guide for moving an existing knowledge base out of a public repository, history included, and recipes for Visual Studio and VS Code to see and commit every repository from one window.

### Measurement from `mem-stats`

Agents re-send the whole conversation with every request, so what a session costs is mostly what it carries, not what it adds. The `mem-stats` extension measures that from the client's own local logs — Claude Code transcripts and Codex rollouts — into a local SQLite ledger that holds counts, never content: tokens per request (new, read from the cache, rewritten into it, output), what fills the context (MEM and each extension, tool results, tool definitions and other fixed overhead), where the cache was rebuilt and why (a long pause, a model switch, a compaction), and how often the client compacted the conversation.

| Command | Purpose |
|---|---|
| `MEM STATS SETUP` | Install the hook that keeps the ledger current, and import the history |
| `MEM STATS REPORT` | Usage, projects, context composition, fixed overhead, KB pages, cache breaks, compactions, subagents, coverage; as text or JSON, by project and period |
| `MEM STATS WATCH` | The same report, refreshed as the ledger changes |
| `MEM STATS STATUS` / `RESET` | What is installed; remove it |
| `MEM STATS INGEST` / `PRUNE` | Import by hand; delete sessions older than a date |

There is one ledger per user, for every project: a hook at the end of each agent turn queues the session and a background worker reads it, printing nothing and costing no tokens, so several open sessions are measured at once. Each request records its project, and a report can be limited to one. It makes no model calls and sends nothing anywhere. Prices are optional: a dated card values the tokens at API rates, which on a subscription is a valuation, not what you pay.

### Shorter sessions with `mem-optimize`

`mem-optimize` acts on what `mem-stats` measures, through the client's hooks (Claude Code and Codex; also Factory Droid, Qwen Code, OpenCode and Kilo Code — only clients where it can both advise the agent and stop a prompt with a message to you). It stays silent until a session grows large, then has the agent propose a guided restart at a natural breakpoint: the agent updates the knowledge base, writes a short handoff note, and the fresh session after `/clear` starts from it (a new conversation opened right away in the same project does too). Every `/clear` (on OpenCode and Kilo, `/new`) also carries the last exchanges of that chat into the fresh one, so that clearing an expensive context does not lose the thread. After a pause longer than the prompt cache lasts, it stops the first prompt once — sending it would rewrite the whole context into the cache — and offers to carry the message into a fresh session instead; on Claude Code, a pause its own idle compaction will summarize is left to it. After the client compacts a conversation, it points the agent back to the knowledge base, since the summary keeps the work in progress but loses the pages read before. `MEM OPTIMIZE PAGES` lists the knowledge base pages that weigh most on your sessions, with a maintenance suggestion for each, and changes nothing. A setup wizard (`MEM OPTIMIZE SETUP`) asks which of these you want, for which clients and projects, shows every file it would change, and writes only after you confirm; `MEM OPTIMIZE RESET` removes what it added.

### No AI credit in commits with `mem-guard`

`mem-guard` enforces the "Agent credit" rule instead of only stating it: git hooks, agent hooks and instruction blocks refuse a line crediting an AI agent, model or tool, whichever agent writes it — see [Agent credit](#agent-credit).

| Command | Purpose |
|---|---|
| `MEM GUARD` / `MEM GUARD CHECK` | Check the guard on this machine and in the project's repositories |
| `MEM GUARD INSTALL` | Install it, after one confirmation naming what changes |
| `MEM GUARD REMOVE` | Explain what `uninstall` takes out, and give you the command to run |

## Configuration

Project-specific configuration lives in `MEM.config.md`.

If `MEM.config.md` is missing, MEM uses default values. If `MEM.config.md` exists but omits an option, MEM uses the default value for that option from `MEM.md`. A minimal configuration may look like this:

```yaml
kb_root: "."
project_id: null
kb_language: "en"
user_language: "auto"
link_style: "markdown"

mem_source: "local"
mem_remote_url: null
mem_remote_cache: false
mem_remote_cache_path: "MEM.remote-cache.md"
mem_remote_fail_policy: "stop"
mem_update_url: "https://raw.githubusercontent.com/Ryadel/MEM/main/src/MEM.md"
mem_upgrade_url: "https://raw.githubusercontent.com/Ryadel/MEM/main/MEM.upgrade.md"
mem_manifest_url: "https://raw.githubusercontent.com/Ryadel/MEM/main/src/extensions/manifest.md"
mem_auto_update: true

primary_stack: "auto-detect"
package_manager: "auto-detect"
build_command: "auto-detect"
test_command: "auto-detect"
run_command: "auto-detect"
default_branch: "auto-detect"
agent_tmp_dir: ".tmp"
agent_tmp_retention_days: 7
agent_credit: false

update_daily_log: true
create_adr_for_decisions: true
document_troubleshooting: true
document_minor_changes: false
auto_create_missing_kb_files: true
auto_update_kb_after_code_changes: true
move_completed_tasks_to_done: true
move_completed_troubleshooting_to_done: true

extensions_enabled: true
extensions_allow_external_side_effects: false
extensions_allow_executable_content: false
extensions_require_confirmation: true
extensions_check_updates: true

ask_before_large_reorganization: true
prefer_small_incremental_updates: true
require_source_references: true
mark_uncertainty: true
```

## Precedence rules

MEM follows this precedence order:

1. explicit user instruction for the current task;
2. explicit values in `MEM.config.md`;
3. defaults defined in `MEM.md`;
4. auto-detected values from reliable project files.

An agent must not overwrite explicit values in `MEM.config.md` without user confirmation.

## Remote MEM source

By default, MEM is loaded from the local `MEM.md`.

A project can configure a remote MEM source:

```yaml
mem_source: "remote"
mem_remote_url: "https://example.com/path/to/MEM.md"
mem_remote_cache: true
mem_remote_cache_path: "MEM.remote-cache.md"
mem_remote_fail_policy: "fallback_cache"
```

When `mem_source` is set to `remote` and `mem_remote_url` is not empty, the local `MEM.md` acts as a bootstrap loader. The agent must fetch the remote MEM document and use it as the active operating context.

Supported remote failure policies:

```yaml
mem_remote_fail_policy: "stop"
```

Stops the work and reports that the remote MEM could not be loaded.

```yaml
mem_remote_fail_policy: "fallback_local"
```

Continues with the local `MEM.md` and reports the fallback.

```yaml
mem_remote_fail_policy: "fallback_cache"
```

Continues with the cached remote MEM file if available; otherwise stops.

`MEM.remote-cache.md` is a technical cache file. It should not be linked from `MEM.index.md` and should not be treated as navigable project documentation.

Remote MEM content must not override explicit user instructions or higher-priority system and developer instructions. Remote MEM files must not contain secrets.

## Updating MEM

When an agent is asked to `update MEM`, it updates the local `MEM.md` from `mem_update_url`.

After a successful update, the agent must fetch the current [MEM.upgrade.md](https://raw.githubusercontent.com/Ryadel/MEM/main/MEM.upgrade.md) from `mem_upgrade_url`. `MEM.upgrade.md` is the LLM-friendly, operational counterpart to the human-readable [CHANGELOG.md](CHANGELOG.md): it lists the patches and structural changes an agent may need to apply. Upgrade steps are applied sequentially from the previous MEM version to the new MEM version: BUILD upgrades first, then MINOR upgrades, then MAJOR upgrades — see [Upgrades](#upgrades).

If `mem_auto_update: true`, the agent attempts the same update when creating a new daily log file (`logs/YYYY-MM-DD.md`). The daily log starts with a short MEM auto-update status line, using one of these statuses:

- `succeeded` — the local `MEM.md` was updated;
- `up-to-date` — the update was attempted, but no change was needed;
- `failed` — the update was attempted but could not be completed.

## Upgrades

An update can require more than a new `MEM.md`: moving a file, adding a setting, cleaning up what an older version left behind. Since 1.3.0 these are written as **steps** in `MEM.upgrade.md` (and in an extension's own `UPGRADE.md`): each one checks whether it is needed and whether it is already done, so running it twice changes nothing, and each one says whether it concerns the project, the machine, or one checkout of the project.

What each step did is recorded: in `MEM.upgrades.md`, committed, for project steps — so a colleague who pulls an upgraded project does not repeat them — and in the machine base for machine steps, so that a machine with fifty projects runs a machine step once, not fifty times. A step you postpone or that fails stays pending; a step you refuse is remembered and not proposed again.

You see one plan per upgrade, with one confirmation: what runs on its own (only ever inside `~/.mem/`), what needs your approval, what is blocked and why. At the start of a session the agent reads the two short records, compares them with the installed versions, and reads nothing more when nothing changed and nothing is pending.

## Machine base

Which runtimes and tools a computer has, and where, is not project knowledge: it differs on every machine, and a copy in a repository misleads every colleague who clones it. MEM keeps it in **one machine base per user account per computer**, outside every repository, shared by every project on it:

```text
~/.mem/
  hosts/<hostname>/
    machine.md        OS, shells, runtimes and tools, with paths and dates
    upgrades.md       machine steps already applied
    projects.md       the projects seen on this computer, and their versions
```

Every project reads the same `machine.md`, so they all agree on whether Python or pandoc is there, and a correction made in one is seen by all. It is read through `MEM.md`, not through your agent's own settings, and nothing else is required: no hooks, no environment variables, no setup — it is created the first time it is needed. Entries are observations with a date: "not found" is checked again before the agent tells you a tool is missing, and an old observation never hides a later install.

Because each computer writes only its own `hosts/<hostname>/`, you may sync `~/.mem/` between your own machines; each keeps its own facts. Several agents can write at once: every write takes a lock that the operating system releases when the write ends — even if the agent is killed — and merges, so none is lost. The knowledge base itself stays free of machine paths, hostnames and usernames — `MEM LINT` points out the ones that slipped in — and each project carries a `project_id`, the same for everyone, that ties local data to it.

## Extensions

Extensions are optional MEM modules for task-specific behavior.

They may define:

- repeatable routines;
- checklists;
- commands;
- API calls;
- notification flows;
- release or deployment steps;
- incident handling procedures;
- integration-specific workflows.

The extension entry point is:

```text
extensions/EXT.md
```

Each extension must live in its own folder:

```text
extensions/<extension-id>/index.md
```

Every extension is split into two layers:

- a **base** layer — how the extension works, plus any content MEM ships with it. It is maintained upstream and replaced when the extension is updated, so local edits to it are lost;
- a **custom** layer under `custom/`, governed by `custom/index.md`. It is never shipped and never touched by an update, and it is where project-specific entries belong.

The base layer points to `custom/index.md`, so the customisation surface is always in the same place. An extension with nothing to customise says so. An extension you have not customised simply has no `custom/` folder, which is a normal state.

Each extension declares whether base or custom wins when both define the same entry, because the right answer differs by extension: shadowing a command is a hijack risk, while overriding a reference entry with local knowledge is usually correct.

To learn what an extension does, just name it. A prompt made of the extension's name alone, or with a word asking for help or an explanation — `mem-cleaner`, `help mem-cleaner`, `mem-cleaner ?`, `mem-cleaner --help`, `explain mem-cleaner`, in any language — gets its full help: what it is for, its commands, its configuration options with the values in effect, and its status. Answering changes nothing. A prompt that asks the extension to *do* something is handled normally.

### The manifest, and what authorises an extension

MEM publishes a manifest listing the extensions it distributes, what each one provides, and the exact files that make it up. That file list is also the update set: an update writes only what the manifest names, which is why your `custom/` folders and your `EXT.md` are safe by construction rather than by a rule someone has to remember.

The manifest is a catalogue, not a permission slip. It is fetched over the network and its URL can be overridden in configuration, so it never decides what runs in your repository. An extension is used because its files are in your repository and it is registered `active` in `EXT.md` — both reviewable in a pull request like anything else.

That splits cleanly into two behaviours:

- **installing** an extension, or letting one write files, run commands or reach outside the repository, needs your explicit approval — a notice afterwards would be worthless, the change has already happened;
- **using** an extension you already registered needs disclosure, not another prompt. The agent names it on the acknowledgement line, and says when an extension is one you wrote rather than one MEM distributes.

An extension outside the manifest is perfectly legitimate — writing your own is the point of the custom layer. It simply gets no automatic offer to install and no borrowed trust.

### Choosing extensions

When MEM is first set up, and whenever an update brings an extension you have never been asked about, the agent asks one multiple-choice question: *which extensions do you want to install?* — noting that some may install additional software. Each option says what the extension does and whether it reaches outside the repository or ships code. Extensions that ship code are listed even while code is disabled in your configuration; choosing one leads to a question about enabling it.

Your choice is followed by a single confirmation listing every file to be written and where it comes from; nothing is written before it. The extensions you leave out are recorded as declined in `EXT.md` and are not offered again — you can still install one later by asking.

### Keeping extensions current

Updating `MEM.md` updates the core and nothing else, so an installation can quietly end up running a current core against a base layer published months ago. With `extensions_check_updates: true`, every update also compares the version each installed extension declares against the version the manifest offers, and tells you which ones are behind — as a line in the daily log, and in `MEM STATUS` alongside the installed version.

It reports and offers; it never updates an extension on its own. A version gap is not permission, for the same reason being listed in the manifest is not permission. Extensions you wrote yourself are simply reported as unchecked: there is nothing to compare them against, and MEM says so rather than implying they are current.

An extension may also declare a **bootstrap entry**: one file under its own `custom/` that is created when the extension is installed, instead of the first time it has something to write. It exists for data an agent would otherwise have nowhere obvious to put — `mem-workspace` uses it for the file that records which folder holds which repository — and it is the single exception to "an empty `custom/` is normal".

### Extensions that ship code

Almost everything MEM distributes is Markdown an agent reads. Some extensions need more than that — `mem-cleaner` needs a small program to replace files transactionally, because an agent in a conversation cannot promise to still be there to finish a rollback.

Such an extension must declare `executable content: yes`, and MEM treats it differently in three ways. It is never proposed or run unless you set `extensions_allow_executable_content: true`, which is **off by default**; the one place it still appears is the catalogue offer, marked as needing that setting. Installing it asks for approval that names the executable files as executable, separately from the rest — approving documentation and approving code are not the same decision. And updating it asks again, because an update replaces code already in your repository. Its code must also run without visible windows — no console flashing on your desktop each time a hook fires — and code the agent writes for you, such as tests, should do the same.

MEM does not pretend to sandbox that code. The rule that an extension "cannot grant itself permissions your configuration denies" describes something an agent can honour and a program cannot, and saying otherwise would be a guarantee nothing behind it can keep. What you get instead is the thing a package manager cannot give you: the code lives in your repository, so an update arrives as a diff you can read in a pull request — which is only meaningful if it stays small enough to actually read, and that is a constraint on MEM, not on you.

The core itself is unchanged by this. It still needs no runtime and no dependencies; extensions are optional, and that is exactly what keeps the promise true rather than making it an exception.

An agent should read Extensions when:

- the user explicitly asks for extension behavior;
- the current task clearly matches an active extension listed in `extensions/EXT.md`;
- a relevant knowledge base page points to an extension.

Extensions must not override user instructions, `MEM.md` or `MEM.config.md`. They may only refine behavior for their own task domain.

## External actions

Extensions may describe actions that change state outside the local repository, such as:

- HTTP requests;
- notifications;
- deploys;
- ticket creation;
- writes to external systems.

These external actions require explicit user confirmation unless this is explicitly allowed in `MEM.config.md`:

```yaml
extensions_allow_external_side_effects: true
```

Extensions must never send secrets, tokens, passwords, real environment variable values, raw logs or unnecessary personal data.

## Recommended agent workflow

A MEM-aware agent should follow this workflow:

1. read `MEM.md`;
2. read `MEM.config.md`, if present;
3. read `MEM.index.md`, if present;
4. read `MEM.project.md`, if present;
5. read `extensions/EXT.md`, if present and extensions are enabled;
6. read relevant files under `architecture/`, `docs/`, `conventions/`, `decisions/`, `tasks/`, `troubleshooting/` or `extensions/`;
7. inspect source code before making implementation claims;
8. perform the requested work;
9. update the knowledge base when meaningful, durable knowledge was discovered or produced.

Everything the agent reads stays in the conversation and is sent again with every later request, so MEM asks it to read economically: one page at a time and only what the request needs; with its own file-reading tool rather than `cat` or other shell commands, whose output can be altered by filters such as compression hooks and can bundle far more than needed (searching with `grep` is fine); and not to read again a page that is still in the conversation, unless it changed, the context was compacted, its exact text is needed, or under `MEM FORCE`. For the same reason, an agent that can use subagents hands them exploratory work with large raw output — broad searches, reading many files, measurements — and keeps only the conclusions, which go to the knowledge base when they are durable.

## Agent temporary files

Agents produce throwaway files: a second build because Visual Studio has the first one locked, a test run, a script written to try something, a converted file. Left to themselves they put these wherever seems convenient at that moment, and the folders stay behind as clutter — sometimes committed, sometimes inside a project, where they quietly break the next build.

MEM gives them one place: `.tmp/` at the repository root, renamable with `agent_tmp_dir` in `MEM.config.md`. Before writing there the agent checks that git ignores the folder; if it does not, the folder's first file is its own `.gitignore` containing `*`, so it excludes itself without touching any file you track. If you would rather see the exclusion in your root `.gitignore`, the agent adds that line only with your confirmation.

The folder sits at the root, never inside a project, because build tools pick up everything in their own directory: generated sources in a stray folder inside a .NET project get compiled into it. The leading dot in `.tmp` helps too — the .NET SDK skips dot-folders — so if you rename the folder, keep the dot. If your repository root is also a project folder, as with a `package.json` at the root, the folder still goes there, and the agent proposes adding it to the ignore list of any tool that picks it up. Because `.tmp` is a common name, the agent only treats the folder as its own if it created it or you have said so: a `.tmp` that was already there is never emptied, and the agent asks before using it.

Inside, a cache the agent reuses keeps a fixed name, like `build/`; everything else goes in one folder per task, named with its date and a short description, such as `2026-10-09-pdf-to-md/`. A glance at the folder tells you what each entry was for and when it started.

The folder also cleans itself. At the start of a session the agent deletes every entry nobody has used for 7 days — `agent_tmp_retention_days` changes the number, `0` turns it off. Age is measured from the last use, not from the date in the name, so a build the agent reuses every day is never deleted, and entries are removed whole: deleting old files from inside a build would break the next incremental build. This is safe because nothing in the folder is ever the only copy of a result, and the agent checks that before ending a session. The cleanup runs at the start of a session because an agent cannot promise to still be there at the end of one.

When the agent has to build beside a locked build, it redirects the intermediates as well as the outputs. Moving only `bin/` leaves both builds writing the same `obj/`, which is where intermittent, unreproducible build errors come from. On .NET 8 and later, `dotnet build --artifacts-path .tmp/build` does both.

## Line endings and encoding

Agent edit tools replace text byte for byte. In a repository where some files end lines with `CRLF`, others with `LF` and a few mix both, a replacement fails on a line break, and the agent falls back to rewriting the file, which converts every line ending and turns a three-line change into a whole-file diff. Encodings do worse: a file saved long ago in Windows-1252, read as UTF-8 and saved again, loses its accented letters for good. Platform defaults cause much of it: on Windows, Python's text mode writes `CRLF`, and Windows PowerShell 5.1's `Set-Content` writes the ANSI code page.

MEM deals with it in two ways. While the project has no declared convention, the agent keeps every file as it finds it — line endings, byte order mark and encoding — never rewrites a file to change part of it, always names the encoding and line ending when code writes a file, refuses to save a file that would lose characters, and checks that the diff shows only the lines it meant to change.

The lasting fix belongs to the project itself: a `.gitattributes` and an `.editorconfig` that Git and editors enforce for everyone, MEM or not. At initialization and on `MEM LINT`, the agent checks for them, counts the files Git stores with `CRLF` or mixed endings (`git ls-files --eol`), and looks for characters already lost. When something is missing it proposes, once, a normalization: one commit that changes only line endings, recorded in `.git-blame-ignore-revs`, made after your work in progress is committed. Lost characters are recovered from the history where possible. The outcome — or your refusal, which is not asked again — is recorded in `conventions/coding-style.md`.

## Agent credit

Coding assistants often sign their work: a `Co-authored-by:` trailer naming the model, a "Generated with" line at the end of a pull request description. MEM tells the agent not to, by default. With `agent_credit: false` nothing the agent writes into version control or publishes for the project — commit and tag messages, pull request descriptions, release notes, code comments — carries a line crediting an AI agent, model or tool, even when the agent's own tooling adds one by default.

It is a setting rather than a fixed rule because some organisations require the opposite: if your policy is to disclose AI assistance, set `agent_credit: true` and document the form you want. Trailers for people are untouched, and existing history is never rewritten.

### The guard: `mem-guard`

A rule in a document did not stop agents from typing the trailer by hand, even with attribution switched off in their own settings. The `mem-guard` extension enforces it. It is optional, because it changes files outside your project: the catalogue offers it, and nothing is installed until you choose it, on each machine. One shell script, `mem-guard.sh`, installed once per user account in `~/.mem/guard/`, sets up several layers, so that no single agent's goodwill is needed:

- **Git hooks** in the project's repositories: `commit-msg` refuses a message that credits an AI agent, model or tool, and `pre-push` refuses outgoing commits and annotated tags that do. They work whichever agent, editor or tool makes the commit. A hook your repository already has (Husky, Lefthook, pre-commit…) keeps running, and the guard never sets a global `core.hooksPath`, which would silence your repositories' own hooks. If you want, a git template gives repositories you create or clone later the hooks too; it is offered, never assumed, since it reaches every new repository.
- **Agent hooks** in Claude Code, Codex, Factory Droid, Qwen Code, Cursor, OpenCode and Kilo Code: the command is refused before it runs, and so are `--no-verify` and any attempt to change or remove the hooks. A pull request, merge or commit made through a GitHub, GitLab or git connector (an MCP tool) is refused the same way when its title, body or message credits an AI. At the start of every session a check keeps the current repository's hooks in place where the guard belongs, and reports anything else missing.
- **Instructions**: the rule at the top of each agent's global instruction file (`CLAUDE.md`, `AGENTS.md`, `GEMINI.md`, …) and of the instruction files your project already has, a note in every Claude Code project memory, and Claude Code's own attribution settings switched off.

The installation asks once, says which files it changes, backs up every settings file before merging into it, and changes nothing that is already in place. If you have switched every hook off in an agent (`disableAllHooks`, Codex's `hooks = false`), it asks before switching them back on. `MEM GUARD` checks everything and offers to fix what is missing. The git hooks only refuse trailers that name an AI, so a colleague's co-author line still goes through — when you add it yourself, since agents add no co-author lines at all. Projects with `agent_credit: true`, committed, get no git hooks. You can always bypass a hook yourself with `--no-verify`: the guard binds agents, not you. And `mem-guard.sh uninstall`, which you run yourself, takes it all out again.

One thing does not depend on the setting: the agent commits and pushes as you. It uses the name and email git is configured with and the credentials already set up for the remote, and never passes an `--author`, overrides `user.name` or `user.email`, or brings its own token. Disclosure, where you want it, is a line in the message, not a different author; only an explicit instruction from you, such as a dedicated bot account, changes that.

## When to update the knowledge base

Update MEM when discovering durable information, such as:

- how a module works;
- why a bug occurred and how it was fixed;
- project-specific naming or coding conventions;
- recurring errors and tested solutions;
- technical decisions;
- new dependencies;
- database behavior;
- security constraints;
- local setup or deployment requirements.

Preserve useful conclusions, not entire conversations.

## What not to store

Do not store:

- raw chain-of-thought;
- temporary speculation with no future value;
- failed intermediate attempts with no diagnostic value;
- trivial typo fixes;
- large source-code dumps;
- secret values such as passwords, tokens or credentials.

Environment variable names may be documented, but real values must never be written to the knowledge base.

## ADRs

Create or update an Architecture Decision Record when a meaningful decision is made, such as:

- choosing a new library, framework or external service;
- changing architecture, authentication, deployment or database design;
- establishing a project-wide convention;
- accepting a significant tradeoff;
- deprecating an existing pattern;
- introducing a security-relevant design.

Recommended ADR filename:

```text
decisions/YYYY-MM-DD-short-decision-title.md
```

Recommended sections:

```text
Context
Decision
Rationale
Alternatives Considered
Consequences
Follow-up
```

When a decision replaces an older one, mark the old ADR as superseded and link to the new decision. Do not delete superseded decisions.

## Knowledge base quality

MEM documentation should be:

- concise;
- practical;
- factual;
- easy to scan;
- linked to source files when useful;
- explicit about uncertainty.

Avoid generic documentation that is not tied to the project. Avoid obsolete claims left unmarked. Avoid duplicating large chunks of source code.

When documenting behavior inferred from code, include file paths and relevant symbols. If something has not been verified, mark it clearly.

Useful markers include:

```text
Unverified
Needs confirmation
Inferred from code
Confirmed by runtime test
Deprecated
```

## First-time initialization

When initializing MEM in a new repository, start with a lightweight structure:

```text
MEM.index.md
MEM.project.md
architecture/system-overview.md
conventions/coding-style.md
conventions/naming.md
conventions/comments.md
tasks/index.md
tasks/current/backlog.md
logs/YYYY-MM-DD.md
```

Use placeholders where information is not known yet:

```markdown
> TODO: Fill this section after inspecting the codebase.
```

Do not invent project details.

The agent also checks the repository's line endings and encodings, as described in "Line endings and encoding", and proposes a normalization if they are not declared.

## Example daily log

```markdown
# 2026-04-30

## Work completed

- Reviewed authentication flow and confirmed token validation path.
- Updated `architecture/authentication.md` with the current request flow.
- Added troubleshooting note for invalid issuer errors.

## Files inspected

- `src/Web/Program.cs`
- `src/Web/Controllers/AuthController.cs`
- `src/Application/Auth/TokenService.cs`

## Pending

- Add integration test for expired token handling.
- Confirm production issuer configuration.
```

## Example troubleshooting note

```markdown
# Invalid JWT issuer

## Symptom

API requests fail with `SecurityTokenInvalidIssuerException`.

## Context

Observed during local authentication testing.

## Cause

The configured issuer in `appsettings.Development.json` did not match the issuer used by the token generator.

## Solution

Updated the local issuer configuration and restarted the API.

## Related files

- `src/Web/appsettings.Development.json`
- `src/Application/Auth/TokenService.cs`

## Status

Resolved
```

## License

MEM is released under the [MIT License](LICENSE).

See [CHANGELOG.md](CHANGELOG.md) for release notes and [MEM.upgrade.md](MEM.upgrade.md) for version-to-version upgrade steps.
