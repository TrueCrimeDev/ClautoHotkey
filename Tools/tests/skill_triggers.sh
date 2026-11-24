#!/usr/bin/env bash
# Does a real session reach for the right skill? hooks_smoke.sh proves the hooks
# answer; this proves the skill descriptions do their job. Each case in
# skill_triggers.tsv is sent to a headless `claude -p` with this plugin loaded and
# nothing else (no user settings, plugins or MCP servers), and the Skill calls in
# its stream are compared with the expected skill.
#
#   bash Tools/tests/skill_triggers.sh [--limit N] [--model M] [--budget USD] [--turns N] [--out DIR]
#
# Every case is a billed model session: --limit runs only the first N cases, and
# --budget caps each one (default 0.50 USD). The default model is sonnet. Logs, one
# stream-json file per case, are kept under --out (default a fresh temp directory).
# A case passes when the expected skill is invoked within --turns turns (default 3);
# a `none` case passes when no ahk-* skill is. Exit 0 when every case passes.
#
# Change a skill's description only with a run of this before and after.

set -u

here="${BASH_SOURCE[0]}"
case "$here" in
    */*|*\\*) here="${here%[/\\]*}" ;;
    *)        here="." ;;
esac
ROOT="$(cd "$here/../.." && pwd)"
source "$ROOT/hooks/_harness-env.sh"
harness_need_jq || exit 2

limit=0 model=sonnet budget=0.50 turns=3 out=""
while (( $# )); do
    case "$1" in
        --limit)  limit="$2"; shift 2 ;;
        --model)  model="$2"; shift 2 ;;
        --budget) budget="$2"; shift 2 ;;
        --turns)  turns="$2"; shift 2 ;;
        --out)    out="$2"; shift 2 ;;
        -h|--help) sed -n '2,16p' "${BASH_SOURCE[0]}"; exit 0 ;;
        *) echo "unknown argument: $1" >&2; exit 2 ;;
    esac
done

if ! type -P claude >/dev/null 2>&1; then
    echo "claude CLI not found on PATH" >&2
    exit 2
fi
# A native claude.exe reads `/c/Users/...` as C:\c\Users\... and drops the plugin
# with a path-not-found error, so under Git Bash and Cygwin it gets the Windows form.
plugin_dir="$ROOT"
case "${HARNESS_PLATFORM:-}" in
    msys|cygwin) _harness_win_into plugin_dir "$ROOT" ;;
esac
cases="$ROOT/Tools/tests/skill_triggers.tsv"
[[ -n "$out" ]] || out="${TMPDIR:-/tmp}/clautohotkey-triggers/$(date +%Y%m%d-%H%M%S)"
project="$out/project"
mkdir -p "$project"
printf '%s\n' '#Requires AutoHotkey v2.0' 'MsgBox("hello")' > "$project/app.ahk"

echo "skill triggers: model $model, up to $turns turns and \$$budget per case"
echo "logs: $out"
echo

pass=0 fail=0 n=0 total_cost=0
while IFS=$'\t' read -r expected prompt; do
    prompt="${prompt%$'\r'}"
    [[ -z "$expected" || "$expected" == \#* ]] && continue
    (( limit > 0 && n >= limit )) && break
    n=$((n + 1))
    log="$out/case-$n.jsonl"
    ( cd "$project" && timeout 300 claude -p "$prompt" \
        --plugin-dir "$plugin_dir" \
        --setting-sources project,local \
        --strict-mcp-config \
        --no-session-persistence \
        --model "$model" \
        --max-turns "$turns" \
        --max-budget-usd "$budget" \
        --output-format stream-json --verbose ) > "$log" 2> "$out/case-$n.stderr" < /dev/null
    rc=$?

    # A session that never loaded the plugin measures nothing, and every later case
    # would fail the same way at the same cost: stop here.
    loaded=$(jq -r 'select(.type == "system" and .subtype == "init")
        | ((.plugin_errors // []) | map(.message) | join("; ")) + "\t"
        + ([(.skills // [])[] | select(test("(^|:)ahk-"))] | length | tostring)' "$log" 2>/dev/null | head -1)
    loaded="${loaded%$'\r'}"
    load_errors="${loaded%%$'\t'*}"
    if [[ -n "$loaded" && ( -n "$load_errors" || "${loaded##*$'\t'}" == 0 ) ]]; then
        echo "  ERROR the plugin did not load in case $n: ${load_errors:-no ahk-* skills in the session}" >&2
        echo "        log: $log" >&2
        exit 2
    fi

    # Skill names arrive namespaced when the plugin is loaded (clautohotkey:ahk-gui).
    skills=$(jq -r 'select(.type == "assistant") | .message.content[]?
        | select(.type == "tool_use" and .name == "Skill") | (.input.skill // .input.command // "")' "$log" 2>/dev/null \
        | sed 's/^.*://' | tr '\n' ' ')
    skills="${skills% }"
    cost=$(jq -r 'select(.type == "result") | .total_cost_usd // 0' "$log" 2>/dev/null | tail -1)
    cost="${cost%$'\r'}"
    total_cost=$(awk -v a="$total_cost" -v b="${cost:-0}" 'BEGIN { printf "%.4f", a + b }')
    cost=$(awk -v c="${cost:-0}" 'BEGIN { printf "%.4f", c }')

    if [[ "$expected" == none ]]; then
        [[ " $skills " != *" ahk-"* ]] && ok=1 || ok=0
    else
        [[ " $skills " == *" $expected "* ]] && ok=1 || ok=0
    fi
    if (( rc != 0 )) && [[ -z "$skills" && ! -s "$log" ]]; then
        ok=0
        skills="(claude exited $rc; see case-$n.stderr)"
    fi
    if (( ok )); then
        pass=$((pass + 1)); status=PASS
    else
        fail=$((fail + 1)); status=FAIL
    fi
    printf '  %s  %-17s got: %-28s $%s  %s\n' "$status" "$expected" "${skills:-(no skill)}" "${cost:-?}" "${prompt:0:60}"
done < "$cases"

echo
echo "$pass passed, $fail failed, \$$total_cost spent"
(( fail == 0 ))
