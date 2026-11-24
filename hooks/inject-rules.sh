#!/usr/bin/env bash
# PreToolUse on Write|Edit: auto-load path-scoped rules.
# When the edited file matches a rule's `paths:` frontmatter glob, inject that
# rule's body as additionalContext — once per session per rule, so rules are
# seen without re-spamming context on every edit.
#
# Rule frontmatter:
#   paths:     globs against the project-relative path, matched without regard to
#              case because Windows paths have none
#   contains:  strings; an .ahk file that holds one (on disk, or in the text this
#              edit writes) matches whatever it is called. A GUI script is a GUI
#              script because it calls Gui(), not because of its name
#   build:     "fork" keeps the rule for the +Console fork (AHK_DIAG_JSON=1), so a
#              stock install is not handed notes on features it does not have
# A rule matches on a path glob or a contains string; build then narrows it.
#
# This runs before every Write and Edit, so it forks as little as it can: under Git
# Bash each fork costs tens of milliseconds. One jq call reads the payload, one awk
# pass reads every rule, and a session that has already seen every rule stops
# before either rule work or awk runs.

_here="${BASH_SOURCE[0]}"
case "$_here" in
    */*|*\\*) _here="${_here%[/\\]*}" ;;
    *)        _here="." ;;
esac
source "$_here/_harness-env.sh"

input=$(cat)
harness_need_jq || exit 1
# Three fields in one call: the path, the session, then what this edit writes
# (Write sends content, Edit sends new_string), which may span many lines.
payload=$(jq -r '(.tool_input.file_path // ""), (.session_id // "default"),
    ((.tool_input.content // "") + "\n" + (.tool_input.new_string // ""))' <<<"$input" 2>/dev/null)
file_path="${payload%%$'\n'*}"
payload="${payload#*$'\n'}"
session_id="${payload%%$'\n'*}"
incoming="${payload#*$'\n'}"
[[ -z "$file_path" ]] && exit 0

RULES_DIR="$_here/../rules"
[[ -d "$RULES_DIR" ]] || exit 0

seen="/tmp/claude-rules-injected-$session_id"
: >> "$seen" 2>/dev/null

# Rules this session has not been handed yet. When there are none, nothing below
# can add anything.
seen_names=()
[[ -r "$seen" ]] && mapfile -t seen_names < "$seen"
pending=0
for rule in "$RULES_DIR"/*.md; do
    [[ -f "$rule" ]] || continue
    name="${rule##*/}"
    for s in "${seen_names[@]}"; do
        [[ "$s" == "$name" ]] && continue 2
    done
    pending=1
    break
done
(( pending )) || exit 0

# Normalize the edited path to a project-relative path. Both sides go through the
# same helper, so C:\... (Git Bash), /mnt/c/... (WSL) and a mix of the two line up;
# the prefix test ignores case because Windows paths do.
_harness_unix_into fp "$file_path"
proj="${_HARNESS_PROJECT:-${PROJECT_DIR:-$PWD}}"
proj="${proj%/}"
relpath="$fp"
if [[ -n "$proj" && "${fp,,}" == "${proj,,}/"* ]]; then
    relpath="${fp:${#proj}+1}"
fi

# The text a contains: string is looked for in: what the edit writes (stdin) and the
# file as it is on disk. Only an .ahk file is searched.
text_args=()
if [[ "${relpath,,}" == *.ahk ]]; then
    text_args=(phase=text -)
    [[ -f "$fp" ]] && text_args+=("$fp")
fi
seen_args=()
[[ -r "$seen" ]] && seen_args=(phase=seen "$seen")
seen_out=""
[[ -w "$seen" ]] && seen_out="$seen"

# Every rule in one pass. A trailing carriage return is dropped from every line
# first: a checkout with core.autocrlf=true hands these files over with CRLF
# endings, and "---\r" is not "---". Only the first two "---" lines are the
# frontmatter fence; a later one is a horizontal rule in the body and stays.
# Matched rules are printed as the context and appended to the session's list.
combined=$(RELPATH="$relpath" SEEN_OUT="$seen_out" DIAG="${AHK_DIAG_JSON:-0}" awk -v sq="'" '
    function unquote(v) {
        gsub("^[\"" sq "]|[\"" sq "]$", "", v)
        return v
    }
    # A path glob as an anchored ERE: ** crosses directories, * and ? stay inside one.
    function glob_re(g,    out, i, c, len) {
        out = ""
        len = length(g)
        for (i = 1; i <= len; i++) {
            c = substr(g, i, 1)
            if (c == "*") {
                if (substr(g, i + 1, 1) != "*") out = out "[^/]*"
                else if (substr(g, i + 2, 1) == "/") { out = out "(.*/)?"; i += 2 }
                else { out = out ".*"; i++ }
            }
            else if (c == "?") out = out "[^/]"
            else if (c == "^" || c == "\\") out = out "\\" c
            else if (index("[](){}.$+|", c)) out = out "[" c "]"
            else out = out c
        }
        return "^" out "$"
    }
    { sub(/\r$/, "") }
    phase == "seen" { if ($0 != "") seen[$0] = 1; next }
    phase == "text" { hay = hay "\n" tolower($0); next }
    FNR == 1 {
        n++
        name[n] = FILENAME
        sub(/.*\//, "", name[n])
        key = ""
        fm = ($0 == "---") ? 1 : 2
        if (fm == 1) next
    }
    fm == 1 {
        if ($0 == "---") { fm = 2; next }
        if ($0 ~ /^[^[:space:]-]/) {
            key = ""
            if ($0 ~ /^paths:/) key = "paths"
            else if ($0 ~ /^contains:/) key = "contains"
            else if ($0 ~ /^build:[[:space:]]*[^[:space:]]/ && !(n in build)) {
                v = $0
                sub(/^build:[[:space:]]*/, "", v)
                build[n] = unquote(v)
            }
        }
        else if (key != "" && $0 ~ /^[[:space:]]*-/) {
            v = $0
            sub(/^[[:space:]]*-[[:space:]]*/, "", v)
            v = unquote(v)
            if (v == "") next
            if (key == "paths") globs[n] = globs[n] "\n" v
            else needles[n] = needles[n] "\n" v
        }
        next
    }
    { body[n] = body[n] $0 "\n" }
    END {
        relpath = ENVIRON["RELPATH"]
        rel = tolower(relpath)
        is_ahk = rel ~ /\.ahk$/
        for (i = 1; i <= n; i++) {
            if (name[i] in seen) continue
            hit = 0
            k = split(substr(globs[i], 2), list, "\n")
            for (j = 1; j <= k && !hit; j++)
                if (rel ~ glob_re(tolower(list[j]))) hit = 1
            if (!hit && is_ahk && needles[i] != "") {
                k = split(substr(needles[i], 2), list, "\n")
                for (j = 1; j <= k && !hit; j++)
                    if (index(hay, tolower(list[j]))) hit = 1
            }
            if (!hit) continue
            if (tolower(build[i]) == "fork" && ENVIRON["DIAG"] != "1") continue
            text = body[i]
            sub(/\n+$/, "", text)
            printf "## Rule: %s (auto-loaded for `%s`)\n\n%s\n\n", substr(name[i], 1, length(name[i]) - 3), relpath, text
            if (ENVIRON["SEEN_OUT"] != "") print name[i] >> ENVIRON["SEEN_OUT"]
        }
    }
' "${seen_args[@]}" phase=rule "$RULES_DIR"/*.md "${text_args[@]}" <<<"$incoming")

[[ -z "$combined" ]] && exit 0

jq -n --arg ctx "$combined" \
  '{hookSpecificOutput:{hookEventName:"PreToolUse",additionalContext:$ctx}}'
exit 0
