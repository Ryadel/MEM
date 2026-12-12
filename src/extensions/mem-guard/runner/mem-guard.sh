#!/bin/sh
# mem-guard.sh - the agent-credit guard of the MEM extension mem-guard: see extensions/mem-guard/index.md.
#
# With agent_credit: false, MEM's default, no line crediting an AI agent, model or tool may reach version control:
# no co-author trailer naming one, no "Generated with" line, no session link. A written rule is not enough, because
# tools add such lines by default and agents type them by habit; this script turns the rule into checks that refuse
# them, whichever agent is at work. Optional: nothing is installed unless the user asks, and uninstall takes it out.
#
#   git     commit-msg and pre-push hooks in each repository it is installed into; with --template, also in a git
#           template directory for repositories created or cloned later (init.templateDir). An existing hook is
#           kept and still runs. core.hooksPath is never set: it would silence every repository's own hooks.
#   agents  a hook that refuses such a command, or such a commit, pull request or release made through a forge's
#           MCP tool, before it runs (Claude Code, Codex, Factory Droid, Qwen Code, Cursor, OpenCode, Kilo Code);
#           the rule at the top of each agent's global instruction file; a note in every Claude Code project memory;
#           a check at the start of every session.
#
# Commands:
#   check [REPO...]                  report what is missing on this machine and in each repository (default: the
#                                    current one, if any); exit 1 when something is missing. A part is ok only when
#                                    install would leave it unchanged
#   check --machine                  the machine only
#   install [--template] [--hooks-on] [REPO...]
#                                    install-machine, then install-repo
#   install-machine [--template] [--hooks-on]
#                                    this script under ~/.mem/guard, agent hooks and settings, global instruction
#                                    files, Claude Code project notes. --template: also the git template for
#                                    repositories created later, and a global core.hooksPath, which every
#                                    repository uses (both kept up to date once there). --hooks-on: set back
#                                    on a setting that switches every hook off (disableAllHooks, Codex's
#                                    [features] hooks = false); without it such a setting is reported, not changed
#   install-repo [REPO...]           the git hooks of each repository (default: the current one); in a repository
#                                    whose committed MEM.config.md sets agent_credit: true, the guard's hooks are
#                                    removed instead (the hooks themselves let everything through there)
#   install-project [REPO...]        the rule at the top of the agent instruction files a repository already has
#                                    (tracked files: commit the change)
#   uninstall-repo [REPO...]         remove the git hooks and give back the hooks that were there before; linked
#                                    worktrees share them, so they lose the guard too. Not a global core.hooksPath
#   uninstall-template               take the guard's hooks out of the git template and of a global core.hooksPath;
#                                    unset init.templateDir when it is the guard's own template
#   uninstall [REPO...]              everything install-machine added, and the git hooks of every repository the
#                                    guard installed them into, and of each REPO; settings backups are kept. The
#                                    script itself stays while something could not be taken out. For the user to run
#   scan FILE                        exit 1 when FILE (a commit message, a pull request body) credits an AI agent
#   session-check --client NAME      for session-start hooks: refresh the current repository's git hooks where the
#                                    guard belongs, keep the Claude Code notes, report what else is missing
#   commit-msg FILE                  the commit-msg hook
#   pre-push REMOTE [URL]            the pre-push hook (outgoing commits and annotated tags)
#   agent-hook --client NAME         an agent's pre-tool hook: the payload on stdin; exit 2 refuses
#   reminder --client NAME           the per-prompt reminder
#   version
#
# Environment: MEM_HOME (default ~/.mem), CLAUDE_CONFIG_DIR, CODEX_HOME, XDG_CONFIG_HOME, MEM_GUARD_PYTHON.
# POSIX sh and the tools git already needs; Python only to merge agents' JSON settings (install-machine, uninstall).
#
# A copy with CRLF line endings (a Windows checkout) runs as an LF copy, since sh rejects the carriage returns: the two
# lines below end with a comment, which takes a carriage return in, and run before any line that has to parse.
case $(head -n 1 "$0" 2>/dev/null) in *"$(printf '\r')") t=$(mktemp) && tr -d '\r' < "$0" > "$t" && MEM_GUARD_LF_COPY=$t && export MEM_GUARD_LF_COPY && exec sh "$t" "$@" ;; esac #
LF_COPY=${MEM_GUARD_LF_COPY:-}; unset MEM_GUARD_LF_COPY; [ -z "$LF_COPY" ] || trap 'rm -f "$LF_COPY"' EXIT #

MEM_GUARD_VERSION=1.5.1
LC_ALL=C
export LC_ALL
PATH=$PATH:/usr/bin:/bin:/mingw64/bin   # a client may start sh.exe without Git's tools on PATH

MARK='MEM agent-credit guard'
BLOCK_BEGIN='<!-- BEGIN MEM agent-credit rule'
BLOCK_END='<!-- END MEM agent-credit rule -->'
MEM_HOME=${MEM_HOME:-$HOME/.mem}
GUARD_HOME=$MEM_HOME/guard
GUARD=$GUARD_HOME/mem-guard.sh
REPOS=$GUARD_HOME/repos   # the repositories the guard put its git hooks in, one per line, for uninstall
SELF=$0
STAMP=   # the backup folder of this run, set when first needed
TEMPLATE=   # install-machine --template
HOOKS_ON=   # install-machine --hooks-on
DOC='extensions/mem-guard/index.md'
case ${OS:-}:${MSYSTEM:-} in Windows_NT:*|*:MINGW*|*:MSYS*) WINDOWS=1 ;; *) WINDOWS= ;; esac

# --- What counts as crediting an AI ------------------------------------------------------------------------------
# Matched against lower-cased text. In a commit message (the git hooks) a trailer is refused only when it names an AI,
# so that a person's co-author trailer still goes through; an agent's own command is refused for any co-author
# trailer, because an agent never adds one. A "Generated with" line counts only where such a line starts - after an
# emoji, a bullet or a tag, or as "This commit was generated by" - so that "fix the summaries generated by the LLM"
# passes. In a trailer only the name is judged, not the address, so a colleague working at an AI company passes; the
# addresses agents use are listed apart.

PRODUCTS='claude|chatgpt|gpt-?[0-9][a-z0-9.]*|codex|copilot|gemini|bard|antigravity|windsurf|codeium|tabnine|codewhisperer|amazon q|qwen|deepseek|grok|opencode|kilo ?code|cline|roo ?code|junie|aider|droid|augment ?code'
KW='('"$PRODUCTS"'|cursor|cursoragent|mistral|llama|amp|warp|devin ai|cognition|factory ai|llm|language model|ai (agent|assistant|model|tool))'
KWG='('"$PRODUCTS"'|cursor|mistral|llama|amp|warp|devin|jules|llm|language model|an? ai|ai)'
KWP='('"$PRODUCTS"'|cursor)'
B='(^|[^a-z0-9-])'
E='([^a-z0-9]|$)'
BOTMAIL='noreply@anthropic\.com|cursoragent@cursor\.com|noreply@aider\.chat|agent@warp\.dev|ampcode\.com|copilot@users\.noreply\.github\.com|copilot-swe-agent|gemini-code-assist|devin-ai-integration|google-labs-jules|noreply@openai\.com|factory-droid'
GEN='((this|the)[[:space:]]+[a-z ]{0,40}[[:space:]])?(generated|created|written|authored|made|produced|assisted|coded|drafted)[[:space:]]+(with|by|using|via|in)[[:space:]]+(the[[:space:]]+)?[^a-z0-9]*'"$KWG$E"
RE_TRAILER='^[[:space:]]*[a-z][a-z-]*-(by|with)[[:space:]]*:[^<]*'"$B$KW$E"
RE_BOTMAIL='^[[:space:]]*[a-z][a-z-]*-(by|with)[[:space:]]*:.*<[^>]*('"$BOTMAIL"')'
RE_GEN='^([^a-z0-9]|<[^>]*>)*'"$GEN"
RE_HELP='(with|by)[[:space:]]+(the[[:space:]]+)?(help|assistance|support)[[:space:]]+(of|from)[[:space:]]+(the[[:space:]]+)?[^a-z0-9]*'"$KWP$E"
RE_URL='claude\.ai/code|claude\.com/(claude-)?code|chatgpt\.com/codex|app\.devin\.ai|cursor\.com/agents|ampcode\.com/threads|jules\.google'
RE_AIKEY='^[[:space:]]*((ai|llm)-(assisted|generated)(-by)?|amp-thread(-id)?|claude-session)[[:space:]]*:'
RE_CO='^[[:space:]]*co-authored-by[[:space:]]*:'
# The same, unanchored, for an agent's command as JSON: a line break is the two characters \n (`n in PowerShell).
RA_CO='co-authored-by[[:space:]]*[:=]'
RA_TRAILER='[a-z]-(by|with)[[:space:]]*[:=][^\\"<]*'"$B$KW$E"
RA_GEN='(^|\\n|"|'"'"'|`n)(\\u[0-9a-f]{4}|<[^>]*>|[^a-z0-9\\"])*'"$GEN"
RA_AIKEY='(^|[^a-z])((ai|llm)-(assisted|generated)(-by)?|amp-thread(-id)?|claude-session)[[:space:]]*[:=]'
# A span inside one shell command: no | ; & and no JSON line break.
SPAN='([^|;&\\]|\\[^n])*'
W='([^a-z0-9_-]|$)'
RA_GITWORD='(^|[^a-z0-9_-])git(\.exe)?'"$W"
RA_GITVERB='(^|[^a-z0-9_-])(commit|tag|notes|merge|rebase|cherry-pick|revert|am|push|commit-tree|interpret-trailers)'"$W"
RA_GHWORD='(^|[^a-z0-9_-])(gh|glab|hub)(\.exe)?'"$W"
RA_GHVERB='(^|[^a-z0-9_-])(pr|release|issue|mr|api)'"$W"
RA_HOOKSPATH='(-c[[:space:]]*|config.*)(core\.hookspath|init\.templatedir)'
RA_UNINSTALL='mem-guard\.sh'"$SPAN"'uninstall'
RA_HOOKFILE='(\.git[/\\]+hooks([^a-z0-9_.-]|$)|hooks[/\\]+(commit-msg|pre-push|mem-guard))'
RA_HOOKRM='(^|[^a-z-])(rm|del|erase|rd|rmdir|mv|move|ren|rename|remove-item|ri|move-item|truncate|unlink|cp|copy|copy-item|set-content|add-content|out-file|new-item|ni|chmod|attrib|sed|tee|perl|install|ln)[[:space:]]'"$SPAN$RA_HOOKFILE"
RA_HOOKREDIR='>[[:space:]]*'"$SPAN$RA_HOOKFILE"
# A forge's or git's own MCP tool (GitHub, GitLab, mcp-server-git...): its arguments are structured, so the text fields
# that end up in a commit, pull request, tag or release are judged, and only those - a file's content is not.
RA_FORGETOOL='git|bitbucket|devops|pull.?request|merge.?request|(^|_)prs?(_|$)|commit|push|release|(^|_)tags?(_|$)'
FORGE_KEYS='(title|body|message|commit_?message|commit_?msg|commit_?title|merge_commit_(message|title)|squash_commit_(message|title)|description|notes|release_?notes|tag_?message|subject|annotation)'

RULE="never write a co-author trailer, a \"Generated with\" line, a session link or any other line crediting an AI agent, model or tool in commit or tag messages, pull request titles and bodies, or release notes (MEM.md, \"Agent credit\")"

# --- Small helpers --------------------------------------------------------------------------------------------------

say() { printf '%s\n' "$*"; }
err() { printf '%s\n' "$*" >&2; }
lower() { tr 'A-Z' 'a-z'; }
is_zero() { case $1 in *[!0]*) return 1 ;; *) return 0 ;; esac; }

native() {   # a path as Windows programs read it (C:/x/y), unchanged elsewhere
  if [ -n "$WINDOWS" ] && command -v cygpath >/dev/null 2>&1; then cygpath -m "$1"; else printf '%s\n' "$1"; fi
}

posix_path() {   # the reverse, for paths read from a Windows client's payload
  if [ -n "$WINDOWS" ] && command -v cygpath >/dev/null 2>&1; then cygpath -u "$1"; else printf '%s\n' "$1"; fi
}

sh_path() {   # the absolute sh that agents' hooks start
  s=$(command -v sh 2>/dev/null || echo /bin/sh)
  s=$(native "$s")
  if [ -n "$WINDOWS" ] && [ -f "$s.exe" ]; then s=$s.exe; fi
  printf '%s\n' "$s"
}

json_escape() {   # stdin -> one JSON string body
  sed -e 's/\\/\\\\/g' -e 's/"/\\"/g' -e 's/	/\\t/g' | tr -d '\r' | awk '{ printf "%s%s", (NR > 1 ? "\\n" : ""), $0 }'
}

file_version() {   # the version of a copy of this script
  sed -n 's/^MEM_GUARD_VERSION=\([0-9.]*\).*/\1/p' "$1" 2>/dev/null | head -n 1
}

eol_of() {   # the line ending a file uses at its first line: CRLF or LF
  if [ -f "$1" ] && [ "$(head -n 1 "$1" | tr -cd '\r' | wc -c)" -gt 0 ]; then echo CRLF; else echo LF; fi
}

has_bom() { [ -f "$1" ] && [ "$(head -c 3 "$1" | od -An -tx1 | tr -d ' \n')" = efbbbf ]; }

replace_if_changed() {   # $1 new file, $2 target: atomic, untouched when identical
  if [ -f "$2" ] && cmp -s "$1" "$2"; then rm -f "$1"; return 1; fi
  mv -f "$1" "$2"
}

copy_self() {   # TARGET: a copy of this script, always with LF line endings - a checkout of the knowledge base may have
  # given it CRLF, which sh rejects; prints "updated NAME" on a change
  tr -d '\r' < "$SELF" > "$1.mem-guard.tmp" || { rm -f "$1.mem-guard.tmp"; return 1; }
  if replace_if_changed "$1.mem-guard.tmp" "$1"; then echo "updated $(basename "$1")"; fi
  chmod +x "$1" 2>/dev/null
  return 0
}

# --- Checking text --------------------------------------------------------------------------------------------------

before_scissors() {   # stdin: a commit message as the editor left it, cut where git cuts it ("git commit -v"): at the
  # scissors line only when git's own "Do not modify" line follows. Comment lines are kept: with -m or -F git keeps them.
  awk '{ l[NR] = $0 } END { n = NR
    for (i = 1; i < NR; i++) if (l[i] ~ /^. -+ >8 -+/ && l[i + 1] ~ /^. do not modify or remove the line above/) { n = i - 1; break }
    for (i = 1; i <= n; i++) print l[i] }'
}

credit_lines() {   # FILE [raw]: print the lines crediting an AI agent; status 0 when there are some
  if [ "${2:-}" = raw ]; then lower < "$1"; else lower < "$1" | before_scissors; fi |
    grep -E -e "$RE_TRAILER" -e "$RE_BOTMAIL" -e "$RE_GEN" -e "$RE_HELP" -e "$RE_URL" -e "$RE_AIKEY"
}

strict_lines() {   # FILE: as credit_lines on the whole file, and any co-author trailer
  lower < "$1" |
    grep -E -e "$RE_CO" -e "$RE_TRAILER" -e "$RE_BOTMAIL" -e "$RE_GEN" -e "$RE_HELP" -e "$RE_URL" -e "$RE_AIKEY"
}

refuse_git() {   # WHAT LINES
  err "MEM agent-credit guard: $1 refused - it credits an AI agent, model or tool:"
  printf '%s\n' "$2" | sed 's/^/    /' >&2
  err "Rule: $RULE."
  err "Remove the line(s) and try again. History already written is never rewritten by this guard."
}

cmd_commit_msg() {
  [ -f "${1:-}" ] || { err "MEM agent-credit guard: no commit message file"; exit 1; }
  top=$(repo_top .) && credit_allowed "$top" && exit 0   # a template's hook in a project that allows the credit
  if lines=$(credit_lines "$1"); then refuse_git "commit" "$lines"; exit 1; fi
  exit 0
}

cmd_scan() {
  [ -f "${1:-}" ] || { err "mem-guard: scan needs a file"; exit 2; }
  if lines=$(strict_lines "$1"); then printf '%s\n' "$lines"; exit 1; fi
  exit 0
}

cmd_pre_push() {
  # Judged: commits and annotated tags not on any remote yet, made by this user (git's user.email; everyone's when it
  # is not set) after the guard was installed here. Older history, and a contributor's commits pulled from elsewhere,
  # are not judged: the guard never asks for history to be rewritten.
  top=$(repo_top .) && credit_allowed "$top" && { cat > /dev/null; exit 0; }
  since=${MEM_GUARD_SINCE:-0}
  me=$(git config --get user.email 2>/dev/null | lower)
  tmp=$(mktemp "${TMPDIR:-/tmp}/mem-guard.XXXXXX") || exit 1
  trap 'rm -f "$tmp" "$tmp.c" ${LF_COPY:+"$LF_COPY"}' EXIT
  bad=0
  while read -r lref lsha rref rsha; do
    [ -n "${lsha:-}" ] || continue
    is_zero "$lsha" && continue
    if [ "$(git cat-file -t "$lsha" 2>/dev/null)" = tag ]; then
      git cat-file tag "$lsha" > "$tmp"
      who=$(sed -n 's/^tagger .*<\(.*\)> \([0-9][0-9]*\) .*/\1 \2/p' "$tmp" | head -n 1 | lower)
      if [ -n "$who" ] && [ "${who##* }" -ge "$since" ] && { [ -z "$me" ] || [ "${who% *}" = "$me" ]; }; then
        sed '1,/^$/d' "$tmp" > "$tmp.c"
        if lines=$(credit_lines "$tmp.c" raw); then refuse_git "push of tag ${lref#refs/tags/}" "$lines"; bad=1; fi
      fi
    fi
    if [ -n "${rsha:-}" ] && ! is_zero "$rsha" && git cat-file -e "$rsha^{commit}" 2>/dev/null; then
      git log --format='%H %ct %ce' "$rsha..$lsha" --not --remotes -- 2>/dev/null
    else
      git log --format='%H %ct %ce' "$lsha" --not --remotes -- 2>/dev/null
    fi | awk -v since="$since" -v me="$me" '$2 >= since && (me == "" || tolower($3) == me) { print $1 }' > "$tmp.c"
    while read -r h; do
      git log -1 --format=%B "$h" > "$tmp"
      if lines=$(credit_lines "$tmp" raw); then
        refuse_git "push of commit $(git log -1 --format='%h %s' "$h")" "$lines"; bad=1
      fi
    done < "$tmp.c"
  done
  [ $bad = 0 ] || err "Reword the commit(s) (git commit --amend, or git rebase -i) before pushing."
  exit $bad
}

# --- Agents' pre-command hook ---------------------------------------------------------------------------------------

agent_refuse() {   # CLIENT REASON
  msg="MEM agent-credit guard: command refused - $2"
  if [ "$1" = cursor ]; then
    m=$(printf '%s' "$msg" | json_escape)
    printf '{"permission":"deny","user_message":"%s","agent_message":"%s"}\n' "$m" "$m"
    exit 0
  fi
  err "$msg"
  exit 2
}

json_field() {   # PAYLOAD KEY: a top-level string value, unescaped (best effort, no JSON parser needed)
  printf '%s' "$1" | grep -oE '"'"$2"'"[[:space:]]*:[[:space:]]*"([^"\\]|\\.)*"' | head -n 1 |
    sed -e 's/^"[^"]*"[[:space:]]*:[[:space:]]*"//' -e 's/"$//' -e 's/\\\\/\\/g' -e 's/\\"/"/g'
}

cmd_agent_hook() {
  client=${1:-claude}
  payload=$(cat)
  # A forge's MCP tool (create_pull_request, git_commit, push_files...): its title, body and message fields, read from
  # the payload and, where a client passes the arguments as one JSON string (Cursor), from that string unescaped once.
  tool=   # read with the shell alone: this runs before every tool call
  case $payload in *'"tool_name"'*) tool=${payload#*\"tool_name\"}; tool=${tool#*\"}; tool=${tool%%\"*} ;; esac
  case $tool in ''|Bash|PowerShell|bash|shell|Execute|run_shell_command|exec_command) tool= ;; *) tool=$(printf '%s' "$tool" | lower) ;; esac
  if [ -n "$tool" ] && printf '%s' "$tool" | grep -Eq "$RA_FORGETOOL"; then
    lp=$(printf '%s' "$payload" | lower)
    # Unescaped once only when the arguments are one JSON string: otherwise that would bring up JSON quoted inside a
    # field - an example in a file's content - as if it were the tool's own fields.
    if printf '%s' "$lp" | grep -Eq '"tool_input"[[:space:]]*:[[:space:]]*"'; then
      lp=$(printf '%s\n' "$lp" | sed -e 's/\\\\/\\/g' -e 's/\\"/"/g')
    fi
    found=$(printf '%s\n' "$lp" |
      grep -oE '"'"$FORGE_KEYS"'"[[:space:]]*:[[:space:]]*"([^"\\]|\\.)*"' |
      grep -oE -e "$RA_CO" -e "$RA_TRAILER" -e "$RA_GEN" -e "$RE_HELP" -e "$RE_URL" -e "$RA_AIKEY" | head -n 3)
    if [ -n "$found" ]; then
      agent_refuse "$client" "$tool would write a commit, pull request, tag or release crediting an AI agent, model or tool ($(printf '%s' "$found" | tr '\n' ' ' | cut -c1-160)). Rule: $RULE. Remove the line and call it again."
    fi
  fi
  # Otherwise only what the agent is about to run is judged: the payload's "command" values, a string or an argument
  # array. A file-editing tool carries none, so writing documentation about this rule is never refused.
  cmdtext=$(printf '%s' "$payload" | grep -oE '"command"[[:space:]]*:[[:space:]]*("([^"\\]|\\.)*"|\[([^]"]|"([^"\\]|\\.)*")*\])')
  # Fast path, one process: most commands name neither git, a forge CLI nor the guard's files.
  if [ -z "$cmdtext" ] || ! printf '%s' "$cmdtext" | grep -Eiq '(^|[^a-z0-9_-])(git|gh|glab|hub)(\.exe)?([^a-z0-9_-]|$)|mem-guard|hooks|templatedir'; then
    [ "$client" = cursor ] && say '{"permission":"allow"}'
    exit 0
  fi
  p=$(printf '%s' "$cmdtext" | lower | sed 's/",[[:space:]]*"/ /g')
  # Tampering with the guard is refused whatever the command.
  if printf '%s' "$p" | grep -Eq "$RA_UNINSTALL"; then
    agent_refuse "$client" "removing the guard is for the user to do, not an agent."
  fi
  if printf '%s' "$p" | grep -Eq -e "$RA_HOOKRM" -e "$RA_HOOKREDIR"; then
    agent_refuse "$client" "the guard's git hooks must not be changed, moved or deleted by an agent."
  fi
  if printf '%s' "$p" | sed 's/\\n/;/g' | tr '|;&' '\n\n\n' | grep -E "$RA_HOOKSPATH" | grep -Evq -e '--get' -e '--list' -e '--show-'; then
    agent_refuse "$client" "core.hooksPath and init.templateDir decide which git hooks run: an agent must not change them."
  fi
  writes=
  if printf '%s' "$p" | grep -Eq "$RA_GITWORD" && printf '%s' "$p" | grep -Eq "$RA_GITVERB"; then writes=git; fi
  if printf '%s' "$p" | grep -Eq "$RA_GHWORD" && printf '%s' "$p" | grep -Eq "$RA_GHVERB"; then writes=${writes:-gh}; gh=1; else gh=; fi
  [ -n "$writes" ] || { [ "$client" = cursor ] && say '{"permission":"allow"}'; exit 0; }
  if [ "$writes" = git ] && printf '%s' "$p" | grep -Eq -e '--no-veri' \
       -e '(^|[^a-z0-9_-])commit'"$SPAN"'[[:space:]]-[a-z]*n[a-z]*([[:space:]]|\\|"|$)'; then
    agent_refuse "$client" "--no-verify skips the hooks that enforce the agent-credit rule; an agent must not use it."
  fi
  found=$(printf '%s' "$p" | grep -oE -e "$RA_CO" -e "$RA_TRAILER" -e "$RA_GEN" -e "$RE_HELP" -e "$RE_URL" -e "$RA_AIKEY" | head -n 3)
  if [ -n "$found" ]; then
    agent_refuse "$client" "it credits an AI agent, model or tool ($(printf '%s' "$found" | tr '\n' ' ' | cut -c1-160)). Rule: $RULE. Remove the line and run the command again."
  fi
  # A pull request body read from a file (gh/glab --body-file or -F): scan the file.
  if [ -n "$gh" ]; then
    f=$(printf '%s' "$cmdtext" | grep -oE -e '(--body-file|[[:space:]]-[fF])[[:space:]=]+\\"([^"\\]|\\\\)+\\"' \
          -e "(--body-file|[[:space:]]-[fF])[[:space:]=]+'[^']+'" -e '(--body-file|[[:space:]]-[fF])[[:space:]=]+([^[:space:]"'"'"'\\]|\\\\)+' |
        head -n 1 | sed -E -e 's/^[[:space:]]*(--body-file|-[fF])[[:space:]=]+//' -e 's/^\\"//' -e 's/\\"$//' -e "s/^'//" -e "s/'\$//" |
        sed -e 's/\\\\/\\/g')
    if [ -n "$f" ]; then
      cwd=$(json_field "$payload" cwd)
      case $f in "~/"*) f=$HOME/${f#\~/} ;; /*|[A-Za-z]:*) ;; *) [ -n "$cwd" ] && f=$cwd/$f ;; esac
      f=$(posix_path "$f")
      if [ -f "$f" ] && lines=$(strict_lines "$f"); then
        agent_refuse "$client" "the body file $f credits an AI agent, model or tool ($(printf '%s' "$lines" | head -n 2 | tr '\n' ' ')). Rule: $RULE."
      fi
    fi
  fi
  [ "$client" = cursor ] && say '{"permission":"allow"}'
  exit 0
}

cmd_reminder() {
  client=${1:-claude}
  text="MEM: follow this project's MEM rules (MEM.md, MEM.config.md, MEM.index.md) when it has them. Absolute rule: $RULE. Commit as the user and never bypass the git hooks."
  say "{\"hookSpecificOutput\":{\"hookEventName\":\"UserPromptSubmit\",\"additionalContext\":\"$(printf '%s' "$text" | json_escape)\"}}"
}

# --- Git hooks in a repository --------------------------------------------------------------------------------------

hooks_dir() {   # TOP: the hooks folder git uses for this repository, absolute
  d=$(git -C "$1" rev-parse --git-path hooks) || return 1   # relative to TOP unless absolute; no --path-format (git 2.31)
  case $d in /*|[A-Za-z]:*) ;; *) d=$1/$d ;; esac
  printf '%s\n' "$d"
}

credit_allowed() {   # TOP: true when a MEM.config.md committed in TOP, and unchanged since, sets agent_credit: true.
  # Committed: an agent that writes the file, without a commit of it for everyone to see, does not switch the guard off.
  git -C "$1" ls-files -- 'MEM.config.md' '*/MEM.config.md' 2>/dev/null |
    while read -r c; do
      git -C "$1" diff --quiet HEAD -- "$c" 2>/dev/null &&
        grep -Eq '^[[:space:]]*agent_credit:[[:space:]]*true' "$1/$c" 2>/dev/null && { echo yes; break; }
    done | grep -q yes
}

in_worktree_unignored() {   # TOP PATH: true when PATH is in the working tree and git would show it
  case $2 in "$1"/*) ;; *) return 1 ;; esac
  gd=$(git -C "$1" rev-parse --git-common-dir 2>/dev/null) || gd=.git
  case $gd in /*|[A-Za-z]:*) ;; *) gd=$1/$gd ;; esac
  case $2 in "$gd"/*) return 1 ;; esac
  git -C "$1" ls-files --error-unmatch -- "$2" >/dev/null 2>&1 && return 0
  ! git -C "$1" check-ignore -q -- "$2" 2>/dev/null
}

dispatcher() {   # NAME SINCE: a hook file owned by the guard
  say '#!/bin/sh'
  say "# $MARK dispatcher (mem-guard $MEM_GUARD_VERSION), written by mem-guard.sh install-repo."
  say "# Refuses what credits an AI agent, model or tool. The hook that was here before, if any, is kept as"
  say "# $1.mem-chained and runs too: before the check for commit-msg, which judges the message as that hook left it;"
  say "# after it for pre-push. The user removes the guard with: mem-guard.sh uninstall-repo"
  say 'd=$(dirname "$0")'
  say '[ -f "$d/mem-guard.sh" ] || { echo "'"$MARK"': $d/mem-guard.sh is missing; run mem-guard.sh install-repo" >&2; exit 1; }'
  if [ "$1" = commit-msg ]; then
    say 'if [ -x "$d/commit-msg.mem-chained" ]; then "$d/commit-msg.mem-chained" "$@" || exit $?; fi'
    say 'exec sh "$d/mem-guard.sh" commit-msg "$@"'
  else
    say 't=$(mktemp "${TMPDIR:-/tmp}/mem-guard.XXXXXX") || exit 1'
    say 'cat > "$t"'
    say "MEM_GUARD_SINCE=$2 sh \"\$d/mem-guard.sh\" pre-push \"\$@\" < \"\$t\" || { rm -f \"\$t\"; exit 1; }"
    say 's=0; if [ -x "$d/pre-push.mem-chained" ]; then "$d/pre-push.mem-chained" "$@" < "$t"; s=$?; fi'
    say 'rm -f "$t"; exit $s'
  fi
}

inserted() {   # NAME SINCE: the lines added at the top of a shell hook that is not the guard's
  say "# >>> $MARK (mem-guard $MEM_GUARD_VERSION) >>>"
  if [ "$1" = commit-msg ]; then
    # The rest of this hook may still change the message, so it runs first - this same file, by its own interpreter,
    # told by MEM_GUARD_HOOK to skip these lines - and the check judges the message it leaves. $0 stays the same.
    say 'if [ "${MEM_GUARD_HOOK:-}" = "$0" ]; then unset MEM_GUARD_HOOK; else'
    say '[ -f "$(dirname "$0")/mem-guard.sh" ] || { echo "'"$MARK"': $(dirname "$0")/mem-guard.sh is missing; run mem-guard.sh install-repo" >&2; exit 1; }'
    say 'MEM_GUARD_HOOK=$0 $(sed -n '"'"'1s/^#![[:space:]]*//p'"'"' "$0" | tr -d '"'"'\r'"'"') "$0" "$@" || exit $?'
    say 'exec sh "$(dirname "$0")/mem-guard.sh" commit-msg "$@"'
    say 'fi'
  else
    say '[ -f "$(dirname "$0")/mem-guard.sh" ] || { echo "'"$MARK"': $(dirname "$0")/mem-guard.sh is missing; run mem-guard.sh install-repo" >&2; exit 1; }'
    say 'mem_guard_t=$(mktemp "${TMPDIR:-/tmp}/mem-guard.XXXXXX") || exit 1'
    say 'cat > "$mem_guard_t"'
    say "MEM_GUARD_SINCE=$2 sh \"\$(dirname \"\$0\")/mem-guard.sh\" pre-push \"\$@\" < \"\$mem_guard_t\" || { rm -f \"\$mem_guard_t\"; exit 1; }"
    say 'exec < "$mem_guard_t"; rm -f "$mem_guard_t"'
  fi
  say "# <<< $MARK <<<"
}

strip_inserted() {   # FILE [FIRST]: the file from line FIRST (default 1) without the guard's lines. BINMODE=3 keeps
  # carriage returns where gawk would drop them (Git for Windows); other awks ignore it.
  awk -v BINMODE=3 -v first="${2:-1}" -v b="# >>> $MARK" -v e="# <<< $MARK" '
    NR < first { next }
    index($0, b) == 1 { skip = 1; next }
    skip && index($0, e) == 1 { skip = 0; next }
    !skip { print }' "$1"
}

is_shell_script() {   # FILE: a hook the guard's lines can be added to
  first=$(head -n 1 "$1" | tr -d '\r')
  case $first in
    '#!'*) printf '%s\n' "$first" | grep -Eq '^#![[:space:]]*[^[:space:]]*(/|env[[:space:]]+)(sh|bash|dash|ash|ksh|zsh)([[:space:]]|$)' ;;
    *) return 1 ;;
  esac
}

since_of() {   # FILE: the installation time recorded in a hook, so that reinstalling keeps it
  sed -n 's/.*MEM_GUARD_SINCE=\([0-9][0-9]*\).*/\1/p' "$1" 2>/dev/null | head -n 1
}

hook_text() {   # HOOKS NAME SINCE: the hook as the guard writes it over what is there now - the dispatcher, or a shell
  # hook with the guard's lines after its first line. A hook in another language is moved away first (install_hook).
  f=$1/$2
  if [ -f "$f" ] && ! grep -q "$MARK dispatcher" "$f" && is_shell_script "$f"; then
    eol=$(eol_of "$f")
    head -n 1 "$f"
    inserted "$2" "$3" | if [ "$eol" = CRLF ]; then sed "s/\$/$(printf '\r')/"; else cat; fi
    strip_inserted "$f" 2
  else
    dispatcher "$2" "$3"
  fi
}

install_hook() {   # HOOKS NAME: install or refresh one hook; prints what it did
  f=$1/$2
  since=$(since_of "$f"); [ -n "$since" ] || since=$(date +%s)
  tmp=$f.mem-guard.tmp
  if [ -f "$f" ] && ! grep -q "$MARK dispatcher" "$f" && ! is_shell_script "$f"; then
    # Not a shell script (Python, Node, a binary): kept whole under another name, and run by the dispatcher.
    if [ -f "$f.mem-chained" ] && ! cmp -s "$f" "$f.mem-chained"; then
      mv -f "$f.mem-chained" "$f.mem-chained.$(date +%Y%m%d%H%M%S).bak"
    fi
    mv -f "$f" "$f.mem-chained"
  fi
  hook_text "$1" "$2" "$since" > "$tmp"
  chmod +x "$tmp" 2>/dev/null
  if replace_if_changed "$tmp" "$f"; then echo "updated $2"; fi
  chmod +x "$f" 2>/dev/null
  return 0
}

hook_ok() {   # HOOKS NAME: the hook is exactly what install_hook would leave, beside an unedited copy of the guard - so
  # a file that only carries the guard's name, or whose lines were changed or moved, is not taken for the guard
  [ -f "$1/$2" ] && [ "$(file_version "$1/mem-guard.sh")" = "$MEM_GUARD_VERSION" ] || return 1
  { [ ! -f "$GUARD" ] || cmp -s "$GUARD" "$1/mem-guard.sh"; } || return 1
  { [ -n "$WINDOWS" ] || [ -x "$1/$2" ]; } || return 1
  hs=$(since_of "$1/$2")
  hook_text "$1" "$2" "${hs:-0}" | cmp -s - "$1/$2"
}

install_hooks_into() {   # HOOKS [TOP]: the two hooks and the script copy; TOP set when HOOKS may be in a working tree
  h=$1; top=${2:-}
  if [ -n "$top" ] && [ -z "$TEMPLATE" ] && [ ! -f "$h/mem-guard.sh" ] && is_global_hooks "$h"; then
    err "MISSING  $top: its hooks folder is the global core.hooksPath ($h), which every repository uses - the guard there would act in all of them: install-machine --template puts it there, if the user wants that"
    return 1
  fi
  if [ -n "$top" ]; then
    for n in commit-msg pre-push mem-guard.sh; do
      if in_worktree_unignored "$top" "$h/$n"; then
        err "MISSING  $top: its hooks are in the working tree ($h, core.hooksPath); adding the guard there changes the project - ask the user"
        return 1
      fi
    done
  fi
  mkdir -p "$h" || return 1
  copy_self "$h/mem-guard.sh" || return 1
  install_hook "$h" commit-msg
  install_hook "$h" pre-push
}

repo_top() { git -C "${1:-.}" rev-parse --show-toplevel 2>/dev/null; }

global_hooks() {   # the global core.hooksPath, as a path sh reads; status 1 when it is not set
  gh=$(git config --global --type=path --get core.hooksPath 2>/dev/null) && [ -n "$gh" ] && posix_path "$gh"
}

is_global_hooks() {   # HOOKS: true when HOOKS is the global core.hooksPath, which every repository without its own uses
  ghp=$(global_hooks) && same_dir "$1" "$ghp"
}

worktrees_of() {   # TOP: the checkouts that share TOP's git directory, TOP included, as repo_top prints them
  git -C "$1" worktree list --porcelain 2>/dev/null | sed -n 's/^worktree //p' |
    while IFS= read -r w; do repo_top "$w" 2>/dev/null || printf '%s\n' "$w"; done
}

remove_hooks() {   # HOOKS: take the guard out of a hooks folder, giving back the hooks that were there; prints "removed"
  # when there was something to take out. Status 1 when a hook could not be taken out or given back: the folder's copy
  # of the script then stays, since a hook left there still runs it
  rh=; rs=0
  for n in commit-msg pre-push; do
    f=$1/$n
    if [ ! -f "$f" ]; then   # an earlier run took the guard's hook out but could not give the user's back: now
      if [ -f "$f.mem-chained" ]; then
        if mv -f "$f.mem-chained" "$f"; then rh=1; else rs=1; fi
      fi
      continue
    fi
    if grep -q "$MARK dispatcher" "$f"; then
      # The user's hook replaces the guard's in one rename, so that a failure leaves both where they were; with none
      # to give back, the guard's hook is deleted.
      if [ -f "$f.mem-chained" ]; then
        if mv -f "$f.mem-chained" "$f" && [ ! -f "$f.mem-chained" ]; then rh=1; else rs=1; fi
      elif rm -f "$f" && [ ! -f "$f" ]; then rh=1
      else rs=1; fi
    elif grep -q "# >>> $MARK" "$f"; then
      if strip_inserted "$f" > "$f.mem-guard.tmp" && mv -f "$f.mem-guard.tmp" "$f"; then chmod +x "$f"; rh=1
      else rm -f "$f.mem-guard.tmp" 2>/dev/null; rs=1; fi
    fi
  done
  if [ $rs = 0 ] && [ -f "$1/mem-guard.sh" ]; then
    if rm -f "$1/mem-guard.sh" && [ ! -f "$1/mem-guard.sh" ]; then rh=1; else rs=1; fi
  fi
  [ -z "$rh" ] || echo removed
  return $rs
}

hooks_shared() {   # TOP HOOKS: true when HOOKS serves more than this checkout - linked worktrees share the common git
  # dir's hooks, and a core.hooksPath folder (global, or versioned in the project) may serve any number of them
  gd=$(git -C "$1" rev-parse --git-common-dir 2>/dev/null) || return 0
  case $gd in /*|[A-Za-z]:*) ;; *) gd=$1/$gd ;; esac
  [ "$(cd "$2" 2>/dev/null && pwd -P)" = "$(cd "$gd/hooks" 2>/dev/null && pwd -P)" ] || return 0
  [ "$(git -C "$1" worktree list --porcelain 2>/dev/null | grep -c '^worktree ')" -gt 1 ]
}

cmd_install_repo() {
  status=0
  [ $# -gt 0 ] || set -- .
  for r in "$@"; do
    top=$(repo_top "$r") || { err "MISSING  $r is not a git repository"; status=1; continue; }
    h=$(hooks_dir "$top")
    if credit_allowed "$top"; then
      # The project allows the credit: no guard hooks, not even those a git template put there - unless the hooks
      # folder serves others too (linked worktrees, a hooks folder of its own choosing), whose guard would go with
      # them. There the hooks stay, and let everything through in this checkout, which they read at run time.
      if hooks_shared "$top" "$h"; then
        say "skipped  $top: MEM.config.md sets agent_credit: true; the guard's hooks in $h are kept, since other checkouts use that folder - they let everything through here"
      elif ! out=$(remove_hooks "$h"); then
        err "MISSING  $top: MEM.config.md sets agent_credit: true, but the guard's hooks could not be taken out of $h"; status=1
      elif [ -n "$out" ]; then forget_repo "$top"; say "skipped  $top: MEM.config.md sets agent_credit: true; the guard's hooks were removed"
      else forget_repo "$top"; say "skipped  $top: MEM.config.md sets agent_credit: true"; fi
      continue
    fi
    changes=$(install_hooks_into "$h" "$top") || { status=1; continue; }
    remember_repo "$top"
    if [ -n "$changes" ]; then say "ok       $top: $(printf '%s' "$changes" | tr '\n' ',' | sed 's/,$//; s/,/, /g')"
    else say "ok       $top: hooks current"; fi
  done
  return $status
}

cmd_uninstall_repo() {   # status 1 when hooks could not be taken out, 2 when a repository was skipped
  failed=; skipped=
  [ $# -gt 0 ] || set -- .
  for r in "$@"; do
    top=$(repo_top "$r") || { err "skipped  $r is not a git repository"; skipped=1; continue; }
    h=$(hooks_dir "$top")
    if is_global_hooks "$h"; then
      err "skipped  $top: its hooks folder is the global core.hooksPath ($h), which every repository uses - uninstall-template takes the guard out of it"
      skipped=1; continue
    fi
    if ! remove_hooks "$h" > /dev/null; then
      # A hook left there still runs the folder's copy of the script: both stay, and so does the list entry.
      err "MISSING  $top: the guard's git hooks could not be taken out of $h - fix what stops it and run uninstall-repo again"
      failed=1; continue
    fi
    # Linked worktrees share one hooks folder: the guard leaves all of them, and the list forgets all of them.
    others=
    while IFS= read -r w; do   # not a pipe: others must survive the loop
      [ -n "$w" ] || continue
      forget_repo "$w"
      [ "$w" = "$top" ] || others="${others:+$others, }$w"
    done <<EOF
$(worktrees_of "$top")
EOF
    forget_repo "$top"
    say "removed  $top"
    [ -z "$others" ] || say "note     the worktrees sharing its hooks lose the guard too: $others"
  done
  if [ -n "$failed" ]; then return 1; elif [ -n "$skipped" ]; then return 2; fi
  return 0
}

remember_repo() {   # TOP: listed in $REPOS, so that uninstall finds it
  mkdir -p "$GUARD_HOME" 2>/dev/null || return 0
  grep -Fxq -- "$1" "$REPOS" 2>/dev/null || printf '%s\n' "$1" >> "$REPOS"
}

forget_repo() {   # TOP
  [ -f "$REPOS" ] || return 0
  grep -Fxv -- "$1" "$REPOS" > "$REPOS.tmp"; mv -f "$REPOS.tmp" "$REPOS"
}

kb_status() {   # TOP: mem-guard's status in the EXT.md of a MEM knowledge base committed in TOP - prints active, off
  # (disabled or declined) or nothing when no knowledge base there registers it
  git -C "$1" ls-files -- 'MEM.config.md' '*/MEM.config.md' 2>/dev/null |
    while read -r c; do
      e=$1/$(dirname "$c")/extensions/EXT.md
      [ -f "$e" ] || continue
      awk '{ sub(/\r$/, "") }
        /^###[[:space:]]/ { sec = ($0 ~ /^###[[:space:]]+`?mem-guard`?[[:space:]]*$/); next }
        sec && /status\*\*:/ { s = tolower($0); if (s ~ /active/) print "active"; else if (s ~ /disabled|declined/) print "off"; exit }' "$e"
    done | head -n 1
}

guard_wanted() {   # TOP: the session check keeps the guard's git hooks in this repository - its knowledge base
  # registers mem-guard active, or, when no knowledge base there says otherwise, the guard was installed in it before
  # (install-repo, or a git template the user chose)
  case $(kb_status "$1") in
    active) return 0 ;;
    off) return 1 ;;
  esac
  grep -Fxq -- "$1" "$REPOS" 2>/dev/null && return 0
  [ -f "$(hooks_dir "$1")/mem-guard.sh" ]
}

# --- Instruction files and notes ------------------------------------------------------------------------------------

rule_block() {
  say "$BLOCK_BEGIN (mem-guard $MEM_GUARD_VERSION): managed by MEM, rewritten by mem-guard.sh install -->"
  say "## Never credit an AI in commits, pull requests or tags - absolute rule (MEM)"
  say ""
  say "Never write a \`Co-authored-by:\` trailer, a \"Generated with\" line, an assistant signature, a session link or"
  say "any other line crediting an AI agent, model or tool in commit or tag messages, pull or merge request titles and"
  say "descriptions, release notes or code comments - in any repository, even when your own tooling adds one by default."
  say "Commit as the user: never change the author, the committer or the git configuration."
  say ""
  say "MEM's git hooks and agent hooks refuse such commits. Never bypass them: no \`--no-verify\`, no \`core.hooksPath\`,"
  say "no editing, moving or deleting the hooks. Before every commit, read the message again."
  say ""
  say "In a project with MEM, read and follow \`MEM.md\`, \`MEM.config.md\` and \`MEM.index.md\` before working."
  say "$BLOCK_END"
}

block_text() {   # FILE: FILE with the rule at its top, replacing every earlier copy; keeps BOM and line endings. Status 1,
  # and nothing printed, when the markers do not pair up as the guard writes them - a start line without its end, a
  # second start before the end, a block longer than the rule ever was: the lines inside would be the user's text,
  # and guessing where a block ended could delete it.
  eol=LF; bom=
  if [ -f "$1" ]; then eol=$(eol_of "$1"); has_bom "$1" && bom=1; fi
  rest=
  if [ -s "$1" ]; then
    rest=$(block_rest "$1") || return 1
    rest=${rest%.}   # the dot keeps the trailing line breaks that $( ) would drop
  fi
  [ -z "$bom" ] || printf '\357\273\277'
  rule_block | if [ "$eol" = CRLF ]; then sed "s/\$/$(printf '\r')/"; else cat; fi
  if [ -n "$rest" ]; then
    if [ "$eol" = CRLF ]; then printf '\r\n'; else printf '\n'; fi
    printf '%s' "$rest"
  fi
}

block_rest() {   # FILE: FILE without its rule blocks and the blank lines after them, without a BOM, then "."; status 1
  # when the markers do not pair up (see block_text)
  awk -v BINMODE=3 -v b="$BLOCK_BEGIN" -v e="$BLOCK_END" -v most=40 '
    NR == 1 { sub(/^\357\273\277/, "") }
    inblock && index($0, b) == 1 { bad = 1; exit 3 }
    inblock { if (index($0, e) == 1) { inblock = 0; after = 1 } else if (++inside > most) { bad = 1; exit 3 }; next }
    index($0, b) == 1 { inblock = 1; inside = 0; next }
    after && /^\r?$/ { next }
    { after = 0; print }
    END { if (bad || inblock) exit 3; print "." }' "$1"
}

drop_block() {   # FILE: the rule taken out of FILE, the rest kept as it is; a file left with nothing else is deleted
  [ -f "$1" ] && grep -qF -- "$BLOCK_BEGIN" "$1" || return 0
  bom=; has_bom "$1" && bom=1
  if ! rest=$(block_rest "$1"); then
    err "MISSING  $1: MEM's rule block is malformed; not changed - take it out by hand"
    return 1
  fi
  rest=${rest%.}
  if [ -z "$(printf '%s' "$rest" | tr -d ' \t\r\n')" ]; then rm -f "$1" && echo "removed $1"; return 0; fi
  { [ -z "$bom" ] || printf '\357\273\277'; printf '%s' "$rest"; } > "$1.mem-guard.tmp" && mv -f "$1.mem-guard.tmp" "$1" &&
    echo "updated $1"
}

put_block() {   # FILE: the rule at the top of FILE; prints "updated FILE" on a change
  f=$1
  mkdir -p "$(dirname "$f")" || return 1
  if ! block_text "$f" > "$f.mem-guard.tmp"; then
    rm -f "$f.mem-guard.tmp"
    err "MISSING  $f: MEM's rule block is malformed - a start line ($BLOCK_BEGIN) without its end line ($BLOCK_END), a second start before the end, or more than 40 lines inside; not changed - fix the file by hand, then run the install again"
    return 1
  fi
  replace_if_changed "$f.mem-guard.tmp" "$f" && echo "updated $f"
  return 0
}

mdc_text() { say '---'; say 'description: MEM agent-credit rule - never credit an AI in commits, pull requests or tags'
  say 'alwaysApply: true'; say '---'; say ''; rule_block; }

put_mdc() {   # FILE: a Cursor rule file of the guard's own, always applied
  mkdir -p "$(dirname "$1")" || return 1
  mdc_text > "$1.mem-guard.tmp"
  replace_if_changed "$1.mem-guard.tmp" "$1" && echo "updated $1"
  return 0
}

block_ok() {   # FILE: the current rule, whole, opens the file, and no other copy of it follows. One process: the session
  # check runs this for every instruction file.
  [ -f "$1" ] || return 1
  case $1 in *.mdc) mdc_text | cmp -s - "$1"; return ;; esac
  MEM_GUARD_BLOCK=$(rule_block) awk -v b="$BLOCK_BEGIN" '
    BEGIN { n = split(ENVIRON["MEM_GUARD_BLOCK"], want, "\n"); same = 1 }
    { sub(/\r$/, "") }
    NR == 1 { sub(/^\357\273\277/, "") }
    NR <= n && $0 != want[NR] { same = 0 }
    index($0, b) == 1 { begins++ }
    END { exit !(same && NR >= n && begins == 1) }' "$1"
}

claude_home() { printf '%s\n' "${CLAUDE_CONFIG_DIR:-$HOME/.claude}"; }

claude_note() {
  say "---"
  say "name: mem-agent-credit"
  say "description: \"NEVER a Co-authored-by line or any other credit to an AI in commits, pull requests or tags (MEM rule, enforced by hooks)\""
  say "metadata:"
  say "  type: feedback"
  say "---"
  say ""
  say "Never write a \`Co-authored-by:\` trailer, a \"Generated with\" line, a session link or any other line crediting an"
  say "AI agent, model or tool in commit or tag messages, pull request titles or bodies, or release notes. Commit as the"
  say "user. Managed by MEM (mem-guard $MEM_GUARD_VERSION); rewritten by \`mem-guard.sh install\`."
  say ""
  say "**Why:** MEM's \`agent_credit: false\` forbids it, and tool defaults or habit add such lines even when the client's"
  say "settings switch attribution off."
  say ""
  say "**How to apply:** a commit message, tag message or pull request body holds its own text and nothing after it."
  say "MEM's git and agent hooks refuse anything else; never bypass them."
}

NOTE_LINE='- [Agent credit: never (MEM)](mem-agent-credit.md) - NEVER a Co-authored-by line or any AI credit in commits, PRs or tags'

claude_stale() {   # the Claude Code project folders whose note or index line is missing or outdated, one per line;
  # two greps in all, not a few processes per project, since the session check runs this at every start
  ch=$(claude_home)
  [ -d "$ch/projects" ] || return 0
  set --
  for p in "$ch"/projects/*/; do
    [ -d "$p" ] || continue
    m=${p%/}/memory
    if [ -f "$m/mem-agent-credit.md" ] && [ -f "$m/MEMORY.md" ]; then set -- "$@" "$m/mem-agent-credit.md"; else say "${p%/}"; fi
  done
  [ $# -gt 0 ] || return 0
  grep -L "mem-guard $MEM_GUARD_VERSION" "$@" 2>/dev/null | sed 's|/memory/mem-agent-credit.md$||'
  for f; do set -- "$@" "${f%/mem-agent-credit.md}/MEMORY.md"; shift; done
  grep -L '(mem-agent-credit.md)' "$@" 2>/dev/null | sed 's|/memory/MEMORY.md$||'
}

claude_notes() {   # every Claude Code project memory carries the note and its index line; prints what changed
  claude_stale | sort -u | while IFS= read -r p; do
    m=$p/memory
    mkdir -p "$m" || continue
    claude_note > "$m/mem-agent-credit.md.tmp"
    replace_if_changed "$m/mem-agent-credit.md.tmp" "$m/mem-agent-credit.md" && echo "updated $m/mem-agent-credit.md"
    if ! grep -q '(mem-agent-credit.md)' "$m/MEMORY.md" 2>/dev/null; then
      eol=$(eol_of "$m/MEMORY.md")
      { printf '%s' "$NOTE_LINE"; if [ "$eol" = CRLF ]; then printf '\r\n'; else printf '\n'; fi
        [ ! -f "$m/MEMORY.md" ] || cat "$m/MEMORY.md"; } > "$m/MEMORY.md.tmp" && mv -f "$m/MEMORY.md.tmp" "$m/MEMORY.md"
      echo "updated $m/MEMORY.md"
    fi
  done
}

claude_notes_missing() { claude_stale | sort -u | grep -c . ; }

claude_notes_remove() {   # the guard's note, and its index line, out of every Claude Code project memory; prints a count
  ch=$(claude_home); n=0
  for m in "$ch"/projects/*/memory; do
    [ -f "$m/mem-agent-credit.md" ] && grep -q 'Managed by MEM (mem-guard' "$m/mem-agent-credit.md" || continue
    rm -f "$m/mem-agent-credit.md"; n=$((n + 1))
    if grep -qF '(mem-agent-credit.md)' "$m/MEMORY.md" 2>/dev/null; then
      awk -v BINMODE=3 'index($0, "(mem-agent-credit.md)") == 0' "$m/MEMORY.md" > "$m/MEMORY.md.tmp" &&
        mv -f "$m/MEMORY.md.tmp" "$m/MEMORY.md"
    fi
  done
  [ $n = 0 ] || echo "removed  claude project notes in $n project memories"
}

# --- Agents' configuration ------------------------------------------------------------------------------------------
# One line per client: id, the folder whose presence means the client is installed, its hooks file, the kind of
# hooks file, its global instruction file ("-" when it has none MEM knows of).

xdg_config() { printf '%s\n' "${XDG_CONFIG_HOME:-$HOME/.config}"; }

clients() {
  ch=$(claude_home); cx=${CODEX_HOME:-$HOME/.codex}; xc=$(xdg_config)
  if [ -f "$HOME/.factory/hooks.json" ] || ! grep -q '"hooks"' "$HOME/.factory/settings.json" 2>/dev/null; then
    droid="$HOME/.factory/hooks.json|bare"; else droid="$HOME/.factory/settings.json|keyed"; fi
  say "claude|$ch|$ch/settings.json|claude|$ch/CLAUDE.md"
  say "codex|$cx|$cx/hooks.json|keyed|$cx/AGENTS.md"
  say "droid|$HOME/.factory|$droid|$HOME/.factory/AGENTS.md"
  say "qwen|$HOME/.qwen|$HOME/.qwen/settings.json|keyed|$HOME/.qwen/QWEN.md"
  say "cursor|$HOME/.cursor|$HOME/.cursor/hooks.json|cursor|$HOME/.cursor/rules/mem-agent-credit.mdc"
  say "opencode|$xc/opencode|$xc/opencode/plugins/mem-guard.js|plugin|$xc/opencode/AGENTS.md"
  say "kilo|$xc/kilo|$xc/kilo/plugin/mem-guard.js|plugin|-"
  say "gemini|$HOME/.gemini|-|-|$HOME/.gemini/GEMINI.md"
  say "windsurf|$HOME/.codeium/windsurf|-|-|$HOME/.codeium/windsurf/memories/global_rules.md"
}

json_tool() {   # install|check|uninstall CLIENT FILE KIND [CLIENT FILE KIND...]: the guard's hooks in the clients' JSON
  # settings. install merges them in (prints "updated FILE"); check prints ok or MISSING for each file, ok meaning that
  # install would leave it unchanged; uninstall takes them out. Status 1 when something is missing or could not be
  # changed, 3 when there is no Python 3.
  # Each candidate is tried in turn, with no separate probe: the script exits 0 or 11, so any other status means that
  # this interpreter did not run it (a missing command, Windows' store alias, Python 2) and the next one is tried.
  mode=$1; shift
  [ -n "$STAMP" ] || STAMP=$(date +%Y%m%d-%H%M%S)
  jsh=$(sh_path); jguard=$(native "$GUARD"); jbackups=$(native "$GUARD_HOME/backups/$STAMP")
  for py in ${MEM_GUARD_PYTHON:+"$MEM_GUARD_PYTHON"} python3 python py; do
    command -v "$py" >/dev/null 2>&1 || continue
    json_py | MEM_GUARD_HOOKS_ON=$HOOKS_ON "$py" -I -B - "$mode" "$jsh" "$jguard" "$jbackups" "$@"
    case $? in 0) return 0 ;; 11) return 1 ;; esac
  done
  return 3
}

json_py() { cat <<'PY'
import copy, json, os, shutil, sys
if sys.version_info < (3, 6):
    sys.exit(12)
mode, sh, script, backups = sys.argv[1:5]
items = sys.argv[5:]
MARK = "mem-guard.sh"
NT = os.name == "nt"

def line(sub, client):
    return '"%s" "%s" %s --client %s' % (sh, script, sub, client)

def hook(sub, client):
    entry = {"type": "command", "command": line(sub, client)}
    if client == "codex" and NT:   # Codex runs a hook's commandWindows on Windows, in PowerShell: & runs a quoted path
        entry["commandWindows"] = "& " + line(sub, client)
    return entry

def wanted(client, kind):   # event -> the one group the guard keeps there
    if kind == "cursor":   # Cursor runs hooks in PowerShell on Windows
        command = ("& " if NT else "") + line("agent-hook", client)
        return {"beforeShellExecution": {"command": command}, "beforeMCPExecution": {"command": command}}
    pre = {"hooks": [hook("agent-hook", client)]}
    if client == "claude":   # the shell tools, and MCP tools - a forge's pull request or commit tool
        pre = {"matcher": "Bash|PowerShell|mcp__.*", **pre}
    return {"PreToolUse": pre,
            "SessionStart": {"hooks": [hook("session-check", client)]},
            "UserPromptSubmit": {"hooks": [hook("reminder", client)]}}

def ours(entry):
    return isinstance(entry, dict) and MARK in str(entry.get("command", "")) + str(entry.get("commandWindows", ""))

def holds_ours(group):
    if isinstance(group, dict) and isinstance(group.get("hooks"), list):
        return any(ours(h) for h in group["hooks"])
    return ours(group)

def without_ours(group):   # the group without the guard's hooks; None when nothing else is left in it
    if isinstance(group, dict) and isinstance(group.get("hooks"), list):
        kept = [h for h in group["hooks"] if not ours(h)]
        if group["hooks"] and not kept:
            return None
        return dict(group, hooks=kept)
    return None if ours(group) else group

def fix(events, want):   # order-preserving: an event already holding exactly the guard's group is left alone
    for name in list(events):
        groups = events[name]
        if not isinstance(groups, list):   # "version", "disableAllHooks" and the like are not events
            continue
        target = want.get(name)
        if target is not None and [g for g in groups if holds_ours(g)] == [target]:
            continue
        kept = [g for g in (without_ours(g) for g in groups) if g is not None]
        if target is not None:
            kept.append(target)
        if kept:
            events[name] = kept
        else:
            del events[name]
    for name, target in want.items():
        if not isinstance(events.get(name), list):
            events[name] = [target]

def events_of(data, kind):
    if kind == "cursor":
        data.setdefault("version", 1)
    elif kind == "bare" and not isinstance(data.get("hooks"), dict):   # a hooks.json may still hold a "hooks" key
        return data
    events = data.setdefault("hooks", {})
    if not isinstance(events, dict):
        raise ValueError('"hooks" is not an object')
    return events

def apply(data, client, kind, flip):   # returns the notes on a setting the user chose
    notes = []
    fix(events_of(data, kind), wanted(client, kind))
    if data.get("disableAllHooks") is True:
        if flip:
            data["disableAllHooks"] = False
            notes.append("disableAllHooks was true, which switches off every hook, the guard's included: set to false")
        else:
            notes.append("disableAllHooks is true, which switches off every hook, the guard's included: left as it is"
                         " - ask the user; install-machine --hooks-on sets it to false")
    if client == "claude":
        attribution = data.get("attribution") if isinstance(data.get("attribution"), dict) else {}
        attribution.update({"commit": "", "pr": "", "sessionUrl": False})
        data["attribution"] = attribution
        data["includeCoAuthoredBy"] = False
    return notes

EVENT_KEYS = {"PreToolUse": "pre_tool_use", "SessionStart": "session_start", "UserPromptSubmit": "user_prompt_submit"}

def codex_untrusted(path, data):
    # Codex runs a user hook only once trusted, and records it in config.toml beside hooks.json as
    # [hooks.state.'<hooks.json>:<event>:<group>:<hook>'] with a trusted_hash. The hash itself is not documented, so
    # an entry is not proof that the current definition is the trusted one; a missing entry is proof that it is not.
    try:
        with open(os.path.join(os.path.dirname(path), "config.toml"), encoding="utf-8", errors="replace") as handle:
            toml = handle.read()
    except OSError:
        toml = ""
    where = os.path.normpath(path)
    if NT:
        toml, where = toml.lower(), where.lower()
    missing = []
    for event, key in EVENT_KEYS.items():
        for g, group in enumerate(data.get("hooks", {}).get(event, [])):
            for h, entry in enumerate(group.get("hooks", []) if isinstance(group, dict) else []):
                if ours(entry):
                    name = "%s:%s:%d:%d" % (where, key, g, h)
                    if ("[hooks.state.'%s']" % name) not in toml and ('[hooks.state."%s"]' % name.replace("\\", "\\\\")) not in toml:
                        missing.append(event)
    return missing

status = 0
for i in range(0, len(items) - 2, 3):
    client, path, kind = items[i:i + 3]
    try:
        with open(path, "rb") as handle:
            raw = handle.read()
    except FileNotFoundError:
        raw = b""
    except OSError as error:
        print("MISSING  %s hooks %s: could not read it (%s)" % (client, path, error),
              file=sys.stdout if mode == "check" else sys.stderr)
        status = 11
        continue
    text = raw.decode("utf-8-sig", errors="replace")
    if mode == "uninstall" and not raw:
        continue
    try:
        data = json.loads(text) if text.strip() else {}
        if not isinstance(data, dict):
            raise ValueError("not a JSON object")
        after = copy.deepcopy(data)
        if mode == "uninstall":   # the guard's hooks out; every other setting, attribution included, stays
            events = events_of(after, kind)
            fix(events, {})
            if not events and events is not after and data.get("hooks") != {}:   # emptied, or added just now
                del after["hooks"]
            if kind == "cursor" and "version" not in data:
                after.pop("version", None)
            notes = []
        else:
            notes = apply(after, client, kind, mode == "check" or os.environ.get("MEM_GUARD_HOOKS_ON") == "1")
    except ValueError as error:
        print("MISSING  %s hooks %s: not valid JSON settings (%s); not changed - fix it by hand" % (client, path, error),
              file=sys.stdout if mode == "check" else sys.stderr)
        status = 11
        continue
    if mode == "check":
        untrusted = codex_untrusted(path, after) if client == "codex" and after == data and raw else []
        if after == data and raw and not untrusted:
            print("ok       %s hooks %s" % (client, path))
        elif untrusted:
            print("MISSING  %s hooks %s: not trusted in Codex yet (%s) - the user trusts them with /hooks in Codex"
                  % (client, path, ", ".join(untrusted)))
            status = 11
        else:
            if data.get("disableAllHooks") is True:
                why = ("disableAllHooks is true, which switches off every hook, the guard's included - ask the user;"
                       " install-machine --hooks-on sets it to false")
            else:
                why = "missing" if not raw else "the guard's hooks are missing or not current"
            print("MISSING  %s hooks %s: %s" % (client, path, why))
            status = 11
        continue
    if after == data and raw:
        for note in notes:
            print("note     %s: %s" % (path, note))
        continue
    indent = 2
    for row in text.splitlines()[1:3]:
        stripped = row.lstrip(" ")
        if stripped and row != stripped:
            indent = len(row) - len(stripped)
            break
    out = json.dumps(after, indent=indent, ensure_ascii=False) + "\n"
    if "\r\n" in text:
        out = out.replace("\n", "\r\n")
    encoded = (b"\xef\xbb\xbf" if raw.startswith(b"\xef\xbb\xbf") else b"") + out.encode("utf-8")
    temporary = path + ".mem-guard.tmp"
    try:
        os.makedirs(os.path.dirname(path) or ".", exist_ok=True)
        if raw:
            os.makedirs(backups, exist_ok=True)
            shutil.copyfile(path, os.path.join(backups, client + "-" + os.path.basename(path)))
        with open(temporary, "wb") as handle:
            handle.write(encoded)
        os.replace(temporary, path)
    except OSError as error:   # reported here: any other exit would read as a missing interpreter
        try:
            os.remove(temporary)
        except OSError:
            pass
        print("MISSING  %s hooks %s: could not write it (%s); not changed" % (client, path, error), file=sys.stderr)
        status = 11
        continue
    print("updated " + path)
    for note in notes:
        print("note     %s: %s" % (path, note))
sys.exit(status)
PY
}

plugin_js() {   # CLIENT: OpenCode's or Kilo's plugin, which hands shell commands and forge tools to agent-hook
  say "// $MARK for $1 (mem-guard $MEM_GUARD_VERSION). Written by mem-guard.sh install-machine; rewritten on update."
  say "// Each shell command, and each call of a forge's tool (a pull request, a commit), goes to mem-guard.sh agent-hook"
  say "// before it runs; exit 2 refuses it."
  say 'import { spawnSync } from "node:child_process"'
  say ""
  say "const SH = \"$(sh_path)\""
  say "const SCRIPT = \"$(native "$GUARD")\""
  say "const FORGE = /$RA_FORGETOOL/i"
  say ""
  say 'const MemGuard = async () => ({'
  say '  "tool.execute.before": async (input, output) => {'
  say '    const tool = String(input?.tool || "")'
  say '    if (!/^(bash|shell)$/i.test(tool) && !FORGE.test(tool)) return'
  say "    const payload = JSON.stringify({ tool_name: tool, tool_input: output?.args || {}, cwd: process.cwd() })"
  say "    const run = spawnSync(SH, [SCRIPT, \"agent-hook\", \"--client\", \"$1\"], { input: payload, encoding: \"utf8\", windowsHide: true })"
  say '    if (run.status === 2) throw new Error(String(run.stderr || "MEM agent-credit guard: command refused").trim())'
  say '  },'
  say '})'
  if [ "$1" = kilo ]; then say ""; say 'export default { id: "mem-guard", server: MemGuard }'; else say ""; say 'export { MemGuard }'; fi
}

client_ok() {   # CLIENT HOOKSFILE KIND: the lighter check, without Python (plugins always)
  case $3 in
    -) return 0 ;;
    plugin) plugin_js "$1" | cmp -s - "$2" ;;
    *) [ -f "$2" ] && ! grep -Eq '"disableAllHooks"[[:space:]]*:[[:space:]]*true' "$2" || return 1
       case $3 in
         cursor) grep -q 'beforeShellExecution' "$2" && grep -q 'beforeMCPExecution' "$2" && grep -q 'mem-guard.sh.*agent-hook' "$2" ;;
         *) grep -q 'mem-guard.sh.*agent-hook' "$2" && grep -q 'mem-guard.sh.*session-check' "$2" &&
            grep -q 'mem-guard.sh.*reminder' "$2" &&
            { [ "$1" != codex ] || [ -z "$WINDOWS" ] || grep -q '"commandWindows"' "$2"; } &&
            { [ "$1" != claude ] || { grep -q 'mcp__' "$2" && grep -Eq '"includeCoAuthoredBy"[[:space:]]*:[[:space:]]*false' "$2" &&
                                      grep -Eq '"commit"[[:space:]]*:[[:space:]]*""' "$2"; }; } ;;
       esac ;;
  esac
}

codex_hooks_off() {   # CONFIG.TOML: true when it switches Codex's hooks off ([features] hooks = false)
  [ -f "$1" ] && awk "$CODEX_TOML"'
    hit { off = 1 }
    END { exit !off }' "$1"
}

# The line test both functions share: a table header sets the section, comments and blanks are dropped, quoted keys
# accepted - "[features] # note", "hooks = false  # off", '"hooks" = false', "features.hooks = false" at top level.
CODEX_TOML='
  { t = $0; sub(/\r$/, "", t); sub(/#.*/, "", t); gsub(/[[:space:]"'"'"']/, "", t); hit = 0 }
  t ~ /^\[/ { section = t }
  (section == "[features]" && t ~ /^(codex_)?hooks=false$/) || (section == "" && t ~ /^features\.(codex_)?hooks=false$/) { hit = 1 }
'

codex_hooks_on() {   # CONFIG.TOML: turn hooks = false into hooks = true, nothing else; keeps line endings, backs it up
  codex_hooks_off "$1" || return 0
  [ -n "$STAMP" ] || STAMP=$(date +%Y%m%d-%H%M%S)
  mkdir -p "$GUARD_HOME/backups/$STAMP" && cp "$1" "$GUARD_HOME/backups/$STAMP/codex-config.toml" || return 1
  awk -v BINMODE=3 "$CODEX_TOML"'
    hit { sub(/false/, "true") }
    { print }' "$1" > "$1.mem-guard.tmp" && mv -f "$1.mem-guard.tmp" "$1" &&
    echo "updated $1" && say "note     $1: [features] hooks was false, which switches off Codex's hooks, the guard's included: set to true"
}

# --- The git template ------------------------------------------------------------------------------------------------

template_dir() {   # the template git uses for new repositories, or empty
  t=$(git config --global --type=path --get init.templateDir 2>/dev/null) || t=
  [ -z "$t" ] || posix_path "$t"
}

install_template() {
  t=$(template_dir)
  if [ -z "$t" ]; then
    t=$GUARD_HOME/git-template
    d=$(posix_path "$(git --exec-path)")/../../share/git-core/templates
    if [ -d "$d" ] && [ ! -d "$t" ]; then mkdir -p "$t" && cp -R "$d/." "$t/"; fi
    mkdir -p "$t/hooks"
    git config --global init.templateDir "$(native "$t")" && echo "updated init.templateDir = $(native "$t")"
  fi
  out=$(install_hooks_into "$t/hooks"); s=$?
  [ -z "$out" ] || printf '%s\n' "$out" | sed "s|^|$t: |"
  return $s
}

template_has_guard() { t=$(template_dir) && [ -n "$t" ] && [ -f "$t/hooks/mem-guard.sh" ]; }

same_dir() { [ -d "$1" ] && [ -d "$2" ] && [ "$(cd "$1" && pwd -P)" = "$(cd "$2" && pwd -P)" ]; }

cmd_uninstall_template() {   # status 1 when hooks could not be taken out: what holds them stays as it is
  ts=0
  if ghp=$(global_hooks); then
    if ! out=$(remove_hooks "$ghp"); then
      err "MISSING  the guard's hooks could not be taken out of the global core.hooksPath $ghp"; ts=1
    elif [ -n "$out" ]; then say "removed  the guard's hooks from the global core.hooksPath $ghp"; fi
  fi
  t=$(template_dir)
  if [ -z "$t" ]; then say "ok       no git template is set"; return $ts; fi
  if ! out=$(remove_hooks "$t/hooks"); then
    err "MISSING  the guard's hooks could not be taken out of the git template $t; init.templateDir left as it is"
    return 1
  fi
  [ -z "$out" ] || say "removed  the guard's hooks from the git template $t"
  if same_dir "$t" "$GUARD_HOME/git-template"; then
    git config --global --unset init.templateDir && say "removed  init.templateDir (the guard's own template)"
    rm -rf "$GUARD_HOME/git-template"
  fi
  return $ts
}

# --- install, check, session-check -----------------------------------------------------------------------------------

cmd_install_machine() {
  status=0
  mkdir -p "$GUARD_HOME" || exit 1
  if [ "$(cd "$(dirname "$SELF")" 2>/dev/null && pwd -P)/$(basename "$SELF")" != "$(cd "$GUARD_HOME" && pwd -P)/mem-guard.sh" ]; then
    out=$(copy_self "$GUARD") || status=1
    [ -z "$out" ] || echo "updated $GUARD"
  fi
  SELF=$GUARD
  rm -f "$GUARD_HOME/declined"   # an earlier refusal on this machine: installing is the newer answer
  # The git template only when asked, and kept current once there: it reaches every repository created later, MEM's
  # or not.
  if [ -n "$TEMPLATE" ] || template_has_guard; then install_template || status=1
  else say "note     git template not installed: repositories created or cloned later get the hooks at their first session with mem-guard, or with install-repo (install-machine --template adds them at creation)"; fi
  # A global core.hooksPath serves every repository that has no hooks folder of its own: the guard goes there only
  # with --template, the same choice of every repository, and is kept current once there.
  if ghp=$(global_hooks); then
    if [ -n "$TEMPLATE" ] || [ -f "$ghp/mem-guard.sh" ]; then
      out=$(install_hooks_into "$ghp") || status=1
      [ -z "$out" ] || printf '%s\n' "$out" | sed "s|^|$ghp: |"
    else
      say "note     core.hooksPath is set globally ($ghp) and every repository uses it: no repository gets the git hooks unless the user chooses all of them (install-machine --template)"
    fi
  fi
  set --   # the clients with JSON settings, merged by one Python run
  while IFS='|' read -r id dir hooks kind rules; do   # not a pipe: status must survive the loop
    [ -d "$dir" ] || continue
    case $kind in
      claude|keyed|bare|cursor) set -- "$@" "$id" "$(native "$hooks")" "$kind" ;;
      plugin) mkdir -p "$(dirname "$hooks")" && plugin_js "$id" > "$hooks.mem-guard.tmp" &&
              { replace_if_changed "$hooks.mem-guard.tmp" "$hooks" && echo "updated $hooks"; } ;;
    esac
    case $rules in
      -) ;;
      *.mdc) put_mdc "$rules" || status=1 ;;
      *) put_block "$rules" || status=1 ;;
    esac
    case $id in
      claude) claude_notes ;;
      codex) if [ -n "$HOOKS_ON" ]; then codex_hooks_on "$dir/config.toml" || status=1
             elif codex_hooks_off "$dir/config.toml"; then
               say "note     $dir/config.toml: [features] hooks = false switches off Codex's hooks, the guard's included: left as it is - ask the user; install-machine --hooks-on sets it to true"
             fi
             say "note     Codex runs a new or changed hook only after you trust it: /hooks in Codex" ;;
    esac
  done <<EOF
$(clients)
EOF
  if [ $# -gt 0 ]; then
    json_tool install "$@"; r=$?
    if [ $r = 3 ]; then
      while [ $# -ge 3 ]; do err "MISSING  $1: no Python 3 to merge $2; add the hooks by hand ($DOC)"; shift 3; done
    fi
    [ $r = 0 ] || status=1
  fi
  return $status
}

cmd_uninstall() {   # everything install-machine and install-repo added; backups stay in $GUARD_HOME/backups
  status=0
  for r in "$@"; do   # a repository skipped (not one, or the global core.hooksPath) is reported and is no failure
    cmd_uninstall_repo "$r"; [ $? != 1 ] || status=1
  done
  if [ -f "$REPOS" ]; then   # a repository whose hooks could not be taken out stays listed, for the next run
    : > "$REPOS.left"
    while IFS= read -r top; do
      [ -n "$top" ] && [ -d "$top" ] || continue
      h=$(hooks_dir "$top" 2>/dev/null) || continue
      if out=$(remove_hooks "$h"); then [ -z "$out" ] || say "removed  $top: git hooks"
      else
        err "MISSING  $top: the guard's git hooks could not be taken out of $h"
        printf '%s\n' "$top" >> "$REPOS.left"; status=1
      fi
    done < "$REPOS"
    if [ -s "$REPOS.left" ]; then mv -f "$REPOS.left" "$REPOS"; else rm -f "$REPOS" "$REPOS.left"; fi
  fi
  cmd_uninstall_template || status=1
  set --
  while IFS='|' read -r id dir hooks kind rules; do
    [ -d "$dir" ] || continue
    case $kind in
      claude|keyed|bare|cursor) [ ! -f "$hooks" ] || set -- "$@" "$id" "$(native "$hooks")" "$kind" ;;
      plugin) if [ -f "$hooks" ] && grep -qF "$MARK" "$hooks"; then
                if rm -f "$hooks"; then echo "removed $hooks"; else status=1; fi
              fi ;;
    esac
    case $rules in
      -) ;;
      *.mdc) if [ -f "$rules" ] && grep -qF -- "$BLOCK_BEGIN" "$rules"; then rm -f "$rules" && echo "removed $rules"; fi ;;
      *) drop_block "$rules" || status=1 ;;
    esac
    [ "$id" != claude ] || claude_notes_remove
  done <<EOF
$(clients)
EOF
  if [ $# -gt 0 ]; then
    json_tool uninstall "$@"; r=$?
    if [ $r = 3 ]; then
      while [ $# -ge 3 ]; do err "MISSING  $1: no Python 3 to edit $2; take out by hand the hooks that run mem-guard.sh"; shift 3; done
    fi
    [ $r = 0 ] || status=1
  fi
  # The agents' hooks run this copy: it goes last, and only when nothing above was left behind.
  if [ $status != 0 ]; then
    [ ! -f "$GUARD" ] || say "kept     $GUARD: something above could not be taken out and may still run it - fix what is reported and run uninstall again"
  elif [ -f "$GUARD" ]; then rm -f "$GUARD" && echo "removed $GUARD"; fi
  say "note     Claude Code's attribution settings are left as they are; settings backups stay in $GUARD_HOME/backups"
  say "note     a repository the guard never listed (one created from the git template, or installed by version 1.4.2) keeps its hooks: run uninstall-repo there"
  return $status
}

PROJECT_FILES='CLAUDE.md AGENTS.md GEMINI.md QWEN.md .github/copilot-instructions.md .windsurfrules'

cmd_install_project() {
  status=0
  [ $# -gt 0 ] || set -- .
  for r in "$@"; do
    top=$(repo_top "$r") || { err "MISSING  $r is not a git repository"; status=1; continue; }
    credit_allowed "$top" && { say "skipped  $top: MEM.config.md sets agent_credit: true"; continue; }
    for f in $PROJECT_FILES; do [ ! -f "$top/$f" ] || put_block "$top/$f" || status=1; done
    [ ! -d "$top/.cursor/rules" ] || put_mdc "$top/.cursor/rules/mem-agent-credit.mdc" || status=1
  done
  return $status
}

check_machine() {   # prints one line per item; ok / MISSING / note
  if [ "$(file_version "$GUARD")" = "$MEM_GUARD_VERSION" ]; then say "ok       guard script $GUARD ($MEM_GUARD_VERSION)"
  elif [ -f "$GUARD" ]; then say "MISSING  guard script $GUARD is $(file_version "$GUARD"), not $MEM_GUARD_VERSION"
  else say "MISSING  guard script $GUARD"; fi
  t=$(template_dir)   # optional: checked only once the user chose it
  if [ -z "$t" ] || [ ! -f "$t/hooks/mem-guard.sh" ]; then say "note     git template: not installed (optional: install-machine --template)"
  elif hook_ok "$t/hooks" commit-msg && hook_ok "$t/hooks" pre-push; then say "ok       git template $t"
  else say "MISSING  git template $t has no current guard hooks"; fi
  if ghp=$(global_hooks); then   # optional too: every repository at once
    if [ ! -f "$ghp/mem-guard.sh" ]; then say "note     global core.hooksPath $ghp: no guard hooks (optional, for every repository: install-machine --template)"
    elif hook_ok "$ghp" commit-msg && hook_ok "$ghp" pre-push; then say "ok       global core.hooksPath $ghp"
    else say "MISSING  global core.hooksPath $ghp has no current guard hooks"; fi
  fi
  set --
  while IFS='|' read -r id dir hooks kind rules; do
    [ -d "$dir" ] || continue
    case $kind in
      claude|keyed|bare|cursor) set -- "$@" "$id" "$(native "$hooks")" "$kind" ;;
      plugin) if client_ok "$id" "$hooks" "$kind"; then say "ok       $id hooks $hooks"; else say "MISSING  $id hooks $hooks"; fi ;;
      *) say "note     $id has no command hook MEM can use: git hooks and its instruction file guard it" ;;
    esac
    if [ "$rules" != - ]; then
      if block_ok "$rules"; then say "ok       $id rule $rules"; else say "MISSING  $id rule $rules"; fi
    fi
    case $id in
      claude) n=$(claude_notes_missing)
              if [ "$n" = 0 ]; then say "ok       claude project notes"; else say "MISSING  claude project notes in $n project memories"; fi ;;
      codex) ! codex_hooks_off "$dir/config.toml" || say "MISSING  codex hooks are switched off: [features] hooks = false in $dir/config.toml - ask the user; install-machine --hooks-on sets it to true" ;;
    esac
  done <<EOF
$(clients)
EOF
  [ $# -gt 0 ] || return 0
  json_tool check "$@"
  [ $? = 3 ] || return 0
  while [ $# -ge 3 ]; do   # no Python: the lighter check
    if client_ok "$1" "$(posix_path "$2")" "$3"; then say "ok       $1 hooks $2"; else say "MISSING  $1 hooks $2"; fi
    shift 3
  done
}

check_repo() {   # TOP
  top=$1
  if credit_allowed "$top"; then say "ok       $top: guard off, MEM.config.md sets agent_credit: true"; return; fi
  h=$(hooks_dir "$top")
  if hook_ok "$h" commit-msg && hook_ok "$h" pre-push; then say "ok       $top: git hooks ($h)"
  else say "MISSING  $top: git hooks ($h)"; fi
  for f in $PROJECT_FILES; do
    [ -f "$top/$f" ] || continue
    if block_ok "$top/$f"; then say "ok       $top: rule in $f"; else say "MISSING  $top: rule in $f (install-project)"; fi
  done
  if [ -d "$top/.cursor/rules" ]; then   # install-project writes the guard's own rule file there
    f=.cursor/rules/mem-agent-credit.mdc
    if block_ok "$top/$f"; then say "ok       $top: rule in $f"; else say "MISSING  $top: rule in $f (install-project)"; fi
  fi
  # A project's own settings can switch every hook off for the agents working in it; that is for the user to change.
  for f in .claude/settings.json .claude/settings.local.json; do
    if [ -f "$top/$f" ] && grep -Eq '"disableAllHooks"[[:space:]]*:[[:space:]]*true' "$top/$f"; then
      say "MISSING  $top: $f sets disableAllHooks: true, which switches off the guard's agent hooks - ask the user"
    fi
  done
  if codex_hooks_off "$top/.codex/config.toml"; then
    say "MISSING  $top: .codex/config.toml sets [features] hooks = false, which switches off the guard's agent hooks - ask the user"
  fi
}

cmd_check() {
  machine_only=
  [ "${1:-}" = --machine ] && { machine_only=1; shift; }
  out=$(check_machine)
  if [ -z "$machine_only" ]; then
    if [ $# -eq 0 ]; then top=$(repo_top .) && out="$out
$(check_repo "$top")"
    else for r in "$@"; do
      if top=$(repo_top "$r"); then out="$out
$(check_repo "$top")"; else out="$out
MISSING  $r is not a git repository"; fi; done; fi
  fi
  say "$MARK $MEM_GUARD_VERSION"
  printf '%s\n' "$out" | sed 's/^/  /'
  if printf '%s\n' "$out" | grep -q '^MISSING'; then say "Fix: sh \"$(native "$GUARD")\" install   (see $DOC)"; return 1; fi
  return 0
}

cmd_session_check() {
  client=${1:-none}
  if [ -t 0 ]; then payload=; else payload=$(cat); fi
  cwd=$(json_field "$payload" cwd)
  [ -n "$cwd" ] && cwd=$(posix_path "$cwd") || cwd=.
  [ "$(file_version "$GUARD")" = "$MEM_GUARD_VERSION" ] && SELF=$GUARD
  notes=
  top=$(repo_top "$cwd") || top=
  # The repository is looked after only where the guard belongs: its knowledge base registers mem-guard active, or
  # the guard was installed there before. Elsewhere the agent hooks, which are per machine, are all there is.
  [ -z "$top" ] || guard_wanted "$top" || top=
  if [ -n "$top" ] && ! credit_allowed "$top"; then
    h=$(hooks_dir "$top")
    if ! { hook_ok "$h" commit-msg && hook_ok "$h" pre-push; }; then
      if install_hooks_into "$h" "$top" >/dev/null 2>&1; then notes="installed the git hooks in $top."; remember_repo "$top"
      else notes="could not install the git hooks in $top: run mem-guard.sh install-repo there and read why."; fi
    else remember_repo "$top"; fi
  fi
  [ "$client" != claude ] || claude_notes >/dev/null 2>&1
  missing=$(check_machine 2>/dev/null | grep '^MISSING' | sed 's/^MISSING  //' | head -n 8 | tr '\n' ';' | sed 's/;$//; s/;/; /g')
  inrepo=
  [ -z "$top" ] || inrepo=$(check_repo "$top" 2>/dev/null | grep '^MISSING' | grep -v ': git hooks (' | sed 's/^MISSING  //' |
    head -n 4 | tr '\n' ';' | sed 's/;$//; s/;/; /g')
  text=
  [ -z "$notes" ] || text="$MARK: $notes"
  [ -z "$inrepo" ] || text="${text:+$text }$MARK: missing in this repository - $inrepo."
  [ -z "$missing" ] || text="${text:+$text }$MARK: missing on this machine - $missing. Tell the user, and with their approval run: sh \"$(native "$GUARD")\" install"
  [ -n "$text" ] || exit 0
  case $client in
    claude|codex|droid|qwen) say "{\"hookSpecificOutput\":{\"hookEventName\":\"SessionStart\",\"additionalContext\":\"$(printf '%s' "$text" | json_escape)\"}}" ;;
    *) say "$text" ;;
  esac
  exit 0
}

# --- Dispatch --------------------------------------------------------------------------------------------------------

client_arg() { [ "${1:-}" = --client ] && printf '%s\n' "${2:-none}" || printf 'none\n'; }

sub=${1:-}
[ $# -gt 0 ] && shift
case $sub in
  install|install-machine)
    while [ $# -gt 0 ]; do
      case $1 in --template) TEMPLATE=1 ;; --hooks-on) HOOKS_ON=1 ;; *) break ;; esac
      shift
    done ;;
esac
case $sub in
  commit-msg) cmd_commit_msg "$@" ;;
  pre-push) cmd_pre_push "$@" ;;
  agent-hook) cmd_agent_hook "$(client_arg "$@")" ;;
  reminder) cmd_reminder "$(client_arg "$@")" ;;
  session-check) cmd_session_check "$(client_arg "$@")" ;;
  scan) cmd_scan "$@" ;;
  install-repo) cmd_install_repo "$@" ;;
  uninstall-repo) cmd_uninstall_repo "$@" ;;
  install-project) cmd_install_project "$@" ;;
  install-machine) cmd_install_machine ;;
  install) cmd_install_machine; s=$?; cmd_install_repo "$@" || s=1; exit $s ;;
  uninstall-template) cmd_uninstall_template ;;
  uninstall) cmd_uninstall "$@" ;;
  check) cmd_check "$@" ;;
  version) say "mem-guard $MEM_GUARD_VERSION" ;;
  *) sed -n '2,/^# POSIX sh/p' "$0" | sed 's/^# \{0,1\}//'; [ -z "$sub" ] || exit 2 ;;
esac
