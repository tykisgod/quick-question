#!/usr/bin/env bash
# review.sh — The one review runner behind code-review.sh, claude-review.sh, plan-review.sh and
# claude-plan-review.sh (and the MCP review tools): builds the diff and the prompt, runs the reviewer,
# moves down the fallback order when Codex cannot review, names the report, opens the review gate.
#
# Usage:
#   review.sh code <codex|claude|neon> [--base <branch>] [--commits] [--ext "*.py"] [--prompt "<criteria>"]
#                                      [--files "a.cs b.cs"] [--effort <level>] [--spec <doc>]... [--workflow <name>]
#   review.sh plan <codex|claude|neon> <document> ["<custom prompt>"] [--workflow <name>]
#   review.sh <code|plan> <reviewer> --which    # print the reviewers this run would try, in order, then exit
#
#   code: reviews main...HEAD by default (develop / main / master, whichever exists first); --commits reviews
#         HEAD~1...HEAD; --files reviews those files against HEAD (untracked ones as new files); an empty branch
#         diff falls back to the uncommitted and untracked files. --spec adds a spec-conformance section (repeatable).
#   --effort: Codex reasoning effort (any level the configured model supports; `config` inherits config.toml;
#         default QQ_CODEX_EFFORT, else the model's highest level). Codex only.
#   --workflow: the workflow the calling skill runs; decides whether the review gate opens. --auto is accepted
#         and ignored (skills pass it along on pipeline resumes).
#
# Reviewers:
#   codex  - `codex exec` (codex-common.sh). When Codex is not installed, or fails with its usage limit
#            (its own "ERROR: ... usage limit ... try again at ..." line at the end of its stderr), the review
#            moves down review.fallback, e.g. [neon, claude]; with no fallback configured it fails as before.
#            Any other Codex error fails the run.
#   neon   - review.neon_command, read only from the user config or QQ_REVIEW_NEON_COMMAND: one command with
#            its arguments (split like a shell does, run without one),
#            run in the project root with the prompt file appended as its last argument; it prints the review
#            on stdout and exits 0. Exit 2 means unavailable, 1 failed; any non-zero exit (or no output) moves
#            on to the next reviewer.
#   claude - `claude -p`, plus --model / --effort when review.claude_model / review.claude_effort are set.
#   The review settings come from `qq-config.py review` (qq.yaml < ~/.config/qq/local.yaml or $QQ_USER_CONFIG
#   < QQ_REVIEW_* < .qq/local.yaml, except neon_command); they are read only when a run needs them.
#
# Output (also printed to stdout), named after the reviewer that answered:
#   code: Docs/qq/<branch>/<reviewer>-code-review_<YYYY-MM-DD-HHMMSS>.md (-2, -3, ... when that name is taken)
#   plan: <document>_review.md (codex), <document>_neon_review.md, <document>_claude_review.md (same directory)
#   stderr ends with ">>> Review saved to: <file>". After a fallback the report starts with a "> Reviewer: ..."
#   line saying who reviewed and why the reviewers before it did not, and no report is left for a reviewer
#   that did not answer. Without a fallback, arguments, output, exit codes and reports are those of the
#   scripts before review.sh existed (a failed review keeps its partial output, even an empty one); only the
#   usage text for a missing plan document differs.
#   QQ_REVIEW_RESULT_FILE: when set, the name of the reviewer that answered is written there (the MCP tools).

set -euo pipefail

source "$(dirname "$0")/platform/detect.sh"
source "$(dirname "$0")/qq-runtime.sh"
source "$(dirname "$0")/codex-common.sh"
source "$(dirname "$0")/review-prompts.sh"

KIND="${1:-}"
PRIMARY="${2:-}"
case "$KIND" in
  code|plan) ;;
  *) echo "Usage: $0 <code|plan> <codex|claude|neon> [args...]" >&2; exit 1 ;;
esac
case "$PRIMARY" in
  codex|claude|neon) ;;
  *) echo "Error: unknown reviewer '${PRIMARY}' (expected codex, claude or neon)" >&2; exit 1 ;;
esac
shift 2

WORKFLOW=""   # 技能实际跑的流程（技能参数里的 --workflow），只用来决定立不立审查门
WHICH=0
for arg in "$@"; do
  [[ "$arg" == "--which" ]] && WHICH=1
done
CODEX_EFFORT="${QQ_CODEX_EFFORT:-}"
TMP_FILES=()
trap 'rm -f "${TMP_FILES[@]+"${TMP_FILES[@]}"}"' EXIT
PROJECT_ROOT="$(qq_project_dir)"

# ── 换人设置：qq-config.py review 一行一个 key=value；用到才读，没配换人、Codex 照常跑完的那一次一个字都不读 ──
CFG_LOADED=0
CFG_FALLBACK=""
CFG_CLAUDE_MODEL=""
CFG_CLAUDE_EFFORT=""
NEON_ARGV=()   # review.neon_command 拆好的参数（qq-config 按 shell 词法拆，这里不经 shell 直接执行）
# 读设置失败（项目的 qq.yaml、.qq/local.yaml 写坏了）时说不说一句：可能配了换人才说（用户级配置文件在、设了 QQ_REVIEW_*、
# 或者那两份文件的原文里出现了 review 键），不然不出声：没配换人的人看到的和换人之前一样（坏配置别的 qq 命令自会报）
review_may_be_configured() {
  local user_cfg="${QQ_USER_CONFIG:-}"
  if [[ -z "$user_cfg" ]]; then user_cfg="${HOME:-}/.config/qq/local.yaml"; fi
  if [[ "$user_cfg" == "~/"* ]]; then user_cfg="${HOME:-}/${user_cfg#\~/}"; fi
  [[ -f "$user_cfg" ]] && return 0
  [[ -n "${QQ_REVIEW_FALLBACK:-}${QQ_REVIEW_NEON_COMMAND:-}${QQ_REVIEW_CLAUDE_MODEL:-}${QQ_REVIEW_CLAUDE_EFFORT:-}" ]] && return 0
  # 一份一份查：BSD grep 有一份文件打不开就退 2，哪怕另一份里认到了
  local file
  for file in "$PROJECT_ROOT/qq.yaml" "$PROJECT_ROOT/.qq/local.yaml"; do
    [[ -f "$file" ]] && grep -qE '(^|[{,[:space:]])["'"'"']?review["'"'"']?[[:space:]]*:' "$file" && return 0
  done
  return 1
}

review_load_config() {
  (( CFG_LOADED )) && return 0
  CFG_LOADED=1
  local out err_file line key value status=0
  err_file="$(mktemp "$QQ_TEMP_DIR/qq-review-config-err.XXXXXX")"
  TMP_FILES+=("$err_file")
  out="$("$QQ_PY" "$(dirname "$0")/qq-config.py" review --project "$PROJECT_ROOT" 2>"$err_file")" || status=$?
  if (( status != 0 )); then
    review_may_be_configured || return 0
    echo ">>> Warning: could not read the review settings ($(tail -1 "$err_file")); going on without review.fallback, review.neon_command and the Claude model / effort" >&2
    return 0
  fi
  # 照协议严格读（见 qq_internal_config.review_protocol_lines）：只认这几个键，fallback、neon_command、claude_model、
  # claude_effort 各一行、都得有；有认不出的行或者哪个出现两次，就当输出坏了，整份不认
  local fallback="" model="" effort="" seen=" " malformed=""
  local -a args=() notes=()
  while IFS= read -r line; do
    line="${line%$'\r'}"
    key="${line%%=*}"
    value="${line#*=}"
    [[ "$line" == *=* ]] || { malformed="a line without key=value"; break; }
    case "$key" in
      fallback|neon_command|claude_model|claude_effort)
        if [[ "$seen" == *" $key "* ]]; then malformed="$key twice"; break; fi
        seen="${seen}${key} "
        case "$key" in
          fallback)      fallback="$value" ;;
          claude_model)  model="$value" ;;
          claude_effort) effort="$value" ;;
        esac
        ;;
      neon_arg) args+=("$value") ;;
      warning)  notes+=("$value") ;;
      *) malformed="unknown key ${key}"; break ;;
    esac
  done <<< "$out"
  if [[ -z "$malformed" ]]; then
    for key in fallback neon_command claude_model claude_effort; do
      [[ "$seen" == *" $key "* ]] || { malformed="no ${key} line"; break; }
    done
  fi
  if [[ -n "$malformed" ]]; then
    echo ">>> Warning: the review settings from qq-config.py are malformed (${malformed}); going on without review.fallback, review.neon_command and the Claude model / effort" >&2
    return 0
  fi
  CFG_FALLBACK="$fallback"
  CFG_CLAUDE_MODEL="$model"
  CFG_CLAUDE_EFFORT="$effort"
  if (( ${#args[@]} > 0 )); then NEON_ARGV=("${args[@]}"); fi
  if (( ${#notes[@]} > 0 )); then
    for value in "${notes[@]}"; do echo ">>> Warning: ${value}" >&2; done
  fi
}

review_label() {
  case "$1" in
    codex) printf 'Codex' ;;
    neon) printf 'Neon' ;;
    claude) printf 'Claude' ;;
  esac
}

# review_ready <审查人>：这一位现在能不能跑；不能时原因放进 SKIP_REASON
SKIP_REASON=""
review_ready() {
  case "$1" in
    codex|claude)
      if ! command -v "$1" >/dev/null 2>&1; then SKIP_REASON="not installed"; return 1; fi ;;
    neon)
      review_load_config
      if (( ${#NEON_ARGV[@]} == 0 )); then SKIP_REASON="review.neon_command is not set"; return 1; fi ;;
  esac
  return 0
}

# ── --which：按现在装了什么、配了什么，列出这一轮会依次试的审查人（额度要真跑才知道），别的参数不看 ──
if (( WHICH )); then
  WHICH_LIST=()
  if [[ "$PRIMARY" == "codex" ]]; then
    review_load_config
    if review_ready codex; then WHICH_LIST+=(codex); fi
    for reviewer in $CFG_FALLBACK; do
      if review_ready "$reviewer"; then WHICH_LIST+=("$reviewer"); fi
    done
  elif review_ready "$PRIMARY"; then
    WHICH_LIST+=("$PRIMARY")
  fi
  echo "${WHICH_LIST[*]+"${WHICH_LIST[*]}"}"
  exit 0
fi

# ── 定这一轮从谁开始审 ──
# 各项检查的先后照这几个入口原来的样子（旧版 code-review.sh / claude-review.sh 先查 CLI 再解析参数；plan-review.sh 先取 Codex
# 档位、再查文档、最后查 CLI；claude-plan-review.sh 先查文档再查 CLI），没配换人时报错和退出码逐字不变。
# 只有一处按换人改：Codex 没装而配了换人时，先判换人、不取 Codex 的档位。
NOTES=()   # 排在前面的审查人为什么没审成，写进报告头
CHAIN=()
CODEX_MISSING=0
review_codex_missing_error() {
  echo "Error: codex CLI not found. Install with: npm install -g @openai/codex" >&2
  exit 1
}
review_resolve_codex_effort() {
  # Resolve effort (scripts/codex-common.sh): explicit -> validated against the configured model's
  # supported levels; unset -> that model's highest level (reviews want the deepest reasoning; the
  # effort in config.toml is usually the desktop app's interactive default, often low); `config` -> inherit.
  qq_codex_resolve_effort "$CODEX_EFFORT" || exit 1
  CODEX_EFFORT="$QQ_CODEX_EFFORT_RESOLVED"
}
# review_pick_primary：主审查人能跑就从它开始；Codex 没装时配了换人就从 review.fallback 开始，没配记下 CODEX_MISSING
review_pick_primary() {
  case "$PRIMARY" in
    codex)
      if command -v codex >/dev/null 2>&1; then
        CHAIN=(codex)
        return 0
      fi
      review_load_config
      if [[ -z "$CFG_FALLBACK" ]]; then
        CODEX_MISSING=1
        return 0
      fi
      echo ">>> codex CLI not found; moving down review.fallback (${CFG_FALLBACK})" >&2
      NOTES+=("Codex: not installed")
      read -ra CHAIN <<< "$CFG_FALLBACK"
      ;;
    claude)
      if ! command -v claude >/dev/null 2>&1; then
        echo "Error: claude CLI not found. Install Claude Code CLI first." >&2
        exit 1
      fi
      CHAIN=(claude)
      ;;
    neon)
      if ! review_ready neon; then
        echo "Error: ${SKIP_REASON}; set it in the user config (~/.config/qq/local.yaml, or the file \$QQ_USER_CONFIG names) or QQ_REVIEW_NEON_COMMAND" >&2
        exit 1
      fi
      CHAIN=(neon)
      ;;
  esac
}

if [[ "$KIND" == "code" ]]; then
  review_pick_primary
  (( CODEX_MISSING )) && review_codex_missing_error

  # Auto-detect default base branch: develop > main > master
  BASE_BRANCH=""
  for candidate in develop main master; do
    if git rev-parse --verify "$candidate" >/dev/null 2>&1; then
      BASE_BRANCH="$candidate"
      break
    fi
  done
  MODE="branch"
  EXT_FILTER=""
  CUSTOM_PROMPT=""
  FILES_LIST=()
  SPEC_FILES=()
  while [[ $# -gt 0 ]]; do
    case "$1" in
      --base)     BASE_BRANCH="$2"; shift 2 ;;
      --commits)  MODE="commits"; shift ;;
      --ext)      EXT_FILTER="$2"; shift 2 ;;
      --prompt)   CUSTOM_PROMPT="$2"; shift 2 ;;
      --files)    IFS=' ' read -ra FILES_LIST <<< "$2"; MODE="files"; shift 2 ;;
      --effort)
        # Codex 的推理强度；Claude 的在 review.claude_effort 里，claude-review.sh 照旧不认这个参数
        if [[ "$PRIMARY" != "codex" ]]; then echo "Unknown argument: $1" >&2; exit 1; fi
        CODEX_EFFORT="$2"; shift 2 ;;
      --spec)     SPEC_FILES+=("$2"); shift 2 ;;
      --auto)     shift ;;  # 技能层的流水线开关（/qq:*-code-review --auto 续跑时会原样带进来），脚本不用
      --workflow) WORKFLOW="$2"; shift 2 ;;
      *) echo "Unknown argument: $1" >&2; exit 1 ;;
    esac
  done

  # --spec 给的是审查方要去读的文件：先确认存在，再换成绝对路径（审查进程按路径自己读）。
  # 外面包一层长度判断：macOS 自带 bash 3.2 在 set -u 下展开空数组会报 unbound variable。
  if (( ${#SPEC_FILES[@]} > 0 )); then
    for i in "${!SPEC_FILES[@]}"; do
      spec="${SPEC_FILES[$i]}"
      if [[ ! -f "$spec" ]]; then
        echo "Error: spec file not found: $spec" >&2
        exit 1
      fi
      SPEC_FILES[i]="$(cd "$(dirname "$spec")" && pwd)/$(basename "$spec")"
    done
  fi

  if [[ "${CHAIN[0]}" == "codex" ]]; then review_resolve_codex_effort; fi

  # Validate base branch looks like a git ref (prevent flag injection)
  if [[ "$BASE_BRANCH" == -* ]]; then
    echo "Error: invalid base branch: $BASE_BRANCH" >&2
    exit 1
  fi
else
  # 位置参数之外只认 --workflow（--which 上面已经处理）
  POSITIONAL=()
  while [[ $# -gt 0 ]]; do
    case "$1" in
      --workflow) WORKFLOW="$2"; shift 2 ;;
      *) POSITIONAL+=("$1"); shift ;;
    esac
  done
  DOC_FILE=""
  CUSTOM_PROMPT=""
  if (( ${#POSITIONAL[@]} > 0 )); then DOC_FILE="${POSITIONAL[0]}"; fi
  if (( ${#POSITIONAL[@]} > 1 )); then CUSTOM_PROMPT="${POSITIONAL[1]}"; fi
  if [[ -z "$DOC_FILE" ]]; then
    echo "Usage: $0 plan <reviewer> <document> [custom_prompt] [--workflow <name>]" >&2
    exit 1
  fi

  if [[ "$PRIMARY" == "codex" ]]; then
    review_pick_primary
    if (( CODEX_MISSING )) || [[ "${CHAIN[0]}" == "codex" ]]; then review_resolve_codex_effort; fi
  fi
  if [[ ! -f "$DOC_FILE" ]]; then
    echo "Error: file not found: $DOC_FILE" >&2
    exit 1
  fi
  (( CODEX_MISSING )) && review_codex_missing_error
  [[ "$PRIMARY" == "codex" ]] || review_pick_primary
fi

# ── 拼提示词：每位审查人拿到同一份 ──
if [[ "$KIND" == "code" ]]; then
  # Output file — sanitize branch name to prevent path traversal. Docs/qq/<branch>/ is where the skills look for it.
  BRANCH=$(git branch --show-current | tr '/' '_')
  TIMESTAMP=$(date +"%Y-%m-%d-%H%M%S")
  OUT_DIR="Docs/qq/${BRANCH}"

  # 为什么用 `codex exec` 而不是 `codex review`：codex-cli 0.118.x 里 `--base` / `--commit` / `--uncommitted`
  # 与 [PROMPT] 互斥（带自定义提示就报错，`-` 读 stdin 也被拒），而且它不支持 --files / --ext 这类范围。
  # 所以统一手工拼 diff、提示词里让审查方去读——三位审查人都一样。

  # append_file_diffs <文件...>：已跟踪的取与 HEAD 的 diff，没跟踪的新文件生成合成 diff
  append_file_diffs() {
    local f file_diff
    for f in "$@"; do
      if git ls-files --error-unmatch "$f" >/dev/null 2>&1; then
        file_diff=$(git diff HEAD -- "$f")
        if [[ -n "$file_diff" ]]; then
          DIFF="${DIFF}${file_diff}"$'\n'
        fi
      elif [[ -f "$f" ]]; then
        DIFF="${DIFF}$(git diff --no-index /dev/null "$f" 2>/dev/null || true)"$'\n'
      fi
    done
  }

  DIFF_ARGS=()
  if [[ -n "$EXT_FILTER" ]]; then
    DIFF_ARGS+=(-- "$EXT_FILTER")
  fi
  DIFF=""
  case "$MODE" in
    branch)
      DIFF=$(git diff "${BASE_BRANCH}...HEAD" "${DIFF_ARGS[@]+"${DIFF_ARGS[@]}"}")
      DIFF_DESC="${BASE_BRANCH}...HEAD"
      ;;
    commits)
      DIFF=$(git diff "HEAD~1...HEAD" "${DIFF_ARGS[@]+"${DIFF_ARGS[@]}"}")
      DIFF_DESC="HEAD~1...HEAD"
      ;;
    files)
      append_file_diffs "${FILES_LIST[@]+"${FILES_LIST[@]}"}"
      DIFF_DESC="files: ${FILES_LIST[*]+"${FILES_LIST[*]}"}"
      ;;
  esac

  # Fallback: if branch diff is empty, try uncommitted changes
  if [[ -z "$DIFF" && "$MODE" == "branch" ]]; then
    echo ">>> No committed changes (${DIFF_DESC}). Trying uncommitted changes..." >&2
    UNCOMMITTED_FILES=$(git diff --name-only HEAD 2>/dev/null || true)
    UNTRACKED_FILES=$(git ls-files --others --exclude-standard 2>/dev/null || true)
    ALL_FILES=$(printf '%s\n%s' "$UNCOMMITTED_FILES" "$UNTRACKED_FILES" | sort -u | grep -v '^$' || true)
    if [[ -n "$ALL_FILES" ]]; then
      MODE="files"
      FILES_LIST=()
      while IFS= read -r line; do FILES_LIST+=("$line"); done <<< "$ALL_FILES"
      append_file_diffs "${FILES_LIST[@]}"
      DIFF_DESC="uncommitted changes (${#FILES_LIST[@]} files)"
    fi
  fi

  if [[ -z "$DIFF" ]]; then
    echo "No code changes found (${DIFF_DESC})" >&2
    exit 0
  fi

  # branch 模式只审已提交的分支 diff：工作区里改了没提交的、新建没跟踪的都不在其中，提醒一句（想审它们用 --files）。
  # 不数 Docs/：上一轮审查报告就写在 Docs/qq/<分支>/ 下，算进来会每轮误报。
  if [[ "$MODE" == "branch" ]]; then
    UNCOMMITTED_COUNT=$( { git diff --name-only HEAD 2>/dev/null; git ls-files --others --exclude-standard 2>/dev/null; } \
      | grep -v '^Docs/' | sort -u | grep -c . || true)
    if (( UNCOMMITTED_COUNT > 0 )); then
      echo ">>> Note: ${UNCOMMITTED_COUNT} uncommitted or untracked file(s) are not in this diff (${DIFF_DESC}); pass --files to review them" >&2
    fi
  fi

  # Write diff to temp file so the reviewer reads it from disk (avoids ARG_MAX)
  DIFF_FILE=$(mktemp "$QQ_TEMP_DIR/code-review-diff-XXXXXXXX")
  TMP_FILES+=("$DIFF_FILE")
  printf '%s' "$DIFF" > "$DIFF_FILE"

  FULL_PROMPT="${CUSTOM_PROMPT:-$(qq_review_code_criteria)}

---

$(qq_review_code_context)

$(qq_review_test_quality_section)"
  if (( ${#SPEC_FILES[@]} > 0 )); then
    FULL_PROMPT="${FULL_PROMPT}

$(qq_review_spec_section "${SPEC_FILES[@]}")"
  fi
  FULL_PROMPT="${FULL_PROMPT}

---

## Code Changes (${DIFF_DESC})

Read ${DIFF_FILE} for the full diff."
  WHAT="code changes (${DIFF_DESC})"
  CODEX_DESC="${DIFF_DESC}"
else
  DOC_DIR=$(dirname "$DOC_FILE")
  DOC_BASE=$(basename "$DOC_FILE" .md)
  DOC_ABS_PATH="$(cd "$DOC_DIR" && pwd)/$(basename "$DOC_FILE")"
  FULL_PROMPT="${CUSTOM_PROMPT:-$(qq_review_plan_criteria)}

$(qq_review_provenance_section)

---

## Project Standards

Read the CLAUDE.md file at the project root for coding standards.

---

## Document Under Review

Read ${DOC_ABS_PATH} for the full document content."
  WHAT="${DOC_FILE}"
  CODEX_DESC="plan-review: ${DOC_FILE}"
fi

# 提示词走文件（stdin 或 Neon 命令的参数），不走 argv：Windows 上长 argv 会被截断（见 codex-common.sh）
PROMPT_FILE="$(mktemp "$QQ_TEMP_DIR/qq-review-prompt.XXXXXX")"
TMP_FILES+=("$PROMPT_FILE")
printf '%s\n' "$FULL_PROMPT" > "$PROMPT_FILE"
PROMPT_FILE_ABS="$(cd "$(dirname "$PROMPT_FILE")" && pwd)/$(basename "$PROMPT_FILE")"

diff_note() {
  if [[ "$KIND" == "code" ]]; then
    echo ">>> Diff written to ${DIFF_FILE} ($(wc -l < "$DIFF_FILE") lines)" >&2
  fi
}

# ── 三位审查人：结论实时上终端，同时写进 <out>；返回审查人自己的退出码 ──
review_run_codex() {
  echo ">>> codex exec (${CODEX_DESC}, reasoning=${CODEX_EFFORT:-config})" >&2
  diff_note
  qq_codex_run "$PROMPT_FILE" "$1"
}

CLAUDE_ARGS=(-p)
review_run_claude() {
  local out="$1" had_errexit=0 note=""
  local -a statuses=()
  review_load_config
  CLAUDE_ARGS=(-p)
  if [[ -n "$CFG_CLAUDE_MODEL" ]]; then CLAUDE_ARGS+=(--model "$CFG_CLAUDE_MODEL"); note=" model ${CFG_CLAUDE_MODEL}"; fi
  if [[ -n "$CFG_CLAUDE_EFFORT" ]]; then CLAUDE_ARGS+=(--effort "$CFG_CLAUDE_EFFORT"); note="${note} effort ${CFG_CLAUDE_EFFORT}"; fi
  echo ">>> Sending ${WHAT} to Claude for review${note:+ (${note# })}..." >&2
  diff_note
  # 从文件重定向而不是 printf | claude：claude 不读 stdin 就退出时，管道上的 printf 会吃 SIGPIPE。
  [[ $- == *e* ]] && had_errexit=1
  set +e
  claude "${CLAUDE_ARGS[@]}" < "$PROMPT_FILE" | tee "$out"
  statuses=("${PIPESTATUS[@]}")
  (( had_errexit )) && set -e
  (( statuses[0] != 0 )) && return "${statuses[0]}"
  return "${statuses[1]:-0}"
}

review_run_neon() {
  local out="$1" had_errexit=0
  local -a statuses=()
  echo ">>> Sending ${WHAT} to Neon for review (review.neon_command)..." >&2
  diff_note
  # 在项目根目录下直接执行（不经 shell），提示词文件的路径追加成最后一个参数；它的标准输入给 /dev/null，不吃本脚本的
  [[ $- == *e* ]] && had_errexit=1
  set +e
  (cd "$PROJECT_ROOT" && "${NEON_ARGV[@]}" "$PROMPT_FILE_ABS") < /dev/null | tee "$out"
  statuses=("${PIPESTATUS[@]}")
  (( had_errexit )) && set -e
  (( statuses[0] != 0 )) && return "${statuses[0]}"
  return "${statuses[1]:-0}"
}

# 排在前面的几位为什么没审成，连成一句（只在 NOTES 不空时调：bash 3.2 在 set -u 下展开空数组会报错）
# review_notes [条数]：只连前几条（默认全部）
review_notes() {
  local count="${1:-${#NOTES[@]}}" joined="" i
  for (( i = 0; i < count; i++ )); do joined="${joined:+${joined}; }${NOTES[$i]}"; done
  printf '%s' "$joined"
}

review_cmd_label() {
  case "$1" in
    codex) printf 'codex exec' ;;
    neon) printf 'review.neon_command' ;;
    claude) printf 'claude -p' ;;
  esac
}

# ── 依次试：Codex 只在额度用完时往下换（没装的情况上面已经换过）；Neon、Claude 排在后面时任何失败都换下一位 ──
ACTUAL=""
ACTUAL_OUT=""
LAST_RAN=""
LAST_OUT=""
LAST_STATUS=1
LAST_NOTES_BEFORE=0   # 最后真跑的那一位开跑前已有几条记录：它自己的失败记录不算「排在它前面的」
idx=0
while (( idx < ${#CHAIN[@]} )); do
  reviewer="${CHAIN[$idx]}"
  idx=$((idx + 1))
  if [[ "$reviewer" != "$PRIMARY" ]] && ! review_ready "$reviewer"; then
    echo ">>> $(review_label "$reviewer") skipped: ${SKIP_REASON}" >&2
    NOTES+=("$(review_label "$reviewer"): ${SKIP_REASON}")
    continue
  fi
  out="$(mktemp "$QQ_TEMP_DIR/qq-review-out.XXXXXX")"
  TMP_FILES+=("$out")
  LAST_NOTES_BEFORE=${#NOTES[@]}
  status=0
  case "$reviewer" in
    codex)  review_run_codex "$out" || status=$? ;;
    claude) review_run_claude "$out" || status=$? ;;
    neon)   review_run_neon "$out" || status=$? ;;
  esac
  LAST_RAN="$reviewer"
  LAST_OUT="$out"
  LAST_STATUS="$status"
  if (( status == 0 )) && [[ "$reviewer" != "neon" || -s "$out" ]]; then
    ACTUAL="$reviewer"
    ACTUAL_OUT="$out"
    break
  fi
  case "$reviewer" in
    codex)
      # 别的报错照旧原样失败退出，不换人；额度用完而没配换人也一样
      (( QQ_CODEX_USAGE_LIMIT )) || break
      review_load_config
      [[ -n "$CFG_FALLBACK" ]] || break
      echo ">>> Codex reports its usage limit; moving down review.fallback (${CFG_FALLBACK})" >&2
      NOTES+=("Codex: usage limit reached (exit ${status})")
      read -ra FALLBACK_LIST <<< "$CFG_FALLBACK"
      CHAIN+=("${FALLBACK_LIST[@]}")
      ;;
    neon)
      case "$status" in
        0) reason="no output (exit 0)"; LAST_STATUS=1 ;;
        2) reason="unavailable (exit 2)" ;;
        *) reason="did not finish (exit ${status})" ;;
      esac
      echo ">>> Neon ${reason}" >&2
      NOTES+=("Neon: ${reason}")
      ;;
    claude)
      [[ "$PRIMARY" == "claude" ]] && break
      echo ">>> Claude did not finish (exit ${status})" >&2
      NOTES+=("Claude: did not finish (exit ${status})")
      ;;
  esac
done

# review_report_path <审查人>：按实际审查人取报告名。代码审查的报告名精确到秒；同名报告已经在了（同一秒里开跑的两次：
# 两个会话同时审，或失败后立刻重跑）就追加序号。用 noclobber 占名字：查重和建文件是同一步，两个进程不会占到同一个名字。
# 计划审查的报告写在文档旁边，每轮覆盖上一轮的。
review_report_path() {
  local reviewer="$1" file seq=1
  if [[ "$KIND" == "plan" ]]; then
    case "$reviewer" in
      codex) printf '%s/%s_review.md' "$DOC_DIR" "$DOC_BASE" ;;
      *) printf '%s/%s_%s_review.md' "$DOC_DIR" "$DOC_BASE" "$reviewer" ;;
    esac
    return 0
  fi
  mkdir -p "$OUT_DIR"
  file="${OUT_DIR}/${reviewer}-code-review_${TIMESTAMP}.md"
  until ( set -o noclobber; : > "$file" ) 2>/dev/null; do
    if [[ ! -e "$file" ]]; then
      echo "Error: cannot create ${file}" >&2
      return 1
    fi
    seq=$((seq + 1))
    file="${OUT_DIR}/${reviewer}-code-review_${TIMESTAMP}-${seq}.md"
  done
  printf '%s' "$file"
}

# review_write_report <审查人> <输出文件> <排在它前面的记录条数> [<它失败的退出码>]：建报告。
# 换过人的第一行写谁审的、排在它前面的几位为什么没审成；换人链全失败、留下最后一位的部分输出时写明它没审完。
# 条数为 0 又没给退出码（没换过人）就不写这一行，报告和换人之前一样。
review_write_report() {
  local reviewer="$1" out="$2" before="$3" failed="${4:-}" report who header=""
  report="$(review_report_path "$reviewer")" || return 1
  if (( before > 0 )) || [[ -n "$failed" ]]; then
    case "$reviewer" in
      codex) who="Codex" ;;
      neon) who="Neon (review.neon_command)" ;;
      claude) who="Claude (claude ${CLAUDE_ARGS[*]})" ;;
    esac
    header="> Reviewer: ${who}"
    if [[ -n "$failed" ]]; then header="${header}, which did not finish (exit ${failed})"; fi
    if (( before > 0 )); then header="${header}. Before it: $(review_notes "$before")"; fi
    header="${header}."
  fi
  {
    if [[ -n "$header" ]]; then printf '%s\n\n' "$header"; fi
    cat "$out"
  } > "$report" || { echo "Error: could not write the review to ${report}" >&2; return 1; }
  printf '%s' "$report"
}

if [[ -z "$ACTUAL" ]]; then
  if (( ${#NOTES[@]} == 0 )); then
    # 没换过人：主审查人自己失败了，照换人之前的样子留报告（没输出也留，计划审查的同名报告因此被清空）、说同一句话
    REPORT="$(review_write_report "$LAST_RAN" "$LAST_OUT" 0)" || exit 1
    echo ">>> $(review_cmd_label "$LAST_RAN") failed (exit ${LAST_STATUS}); partial output kept in ${REPORT}" >&2
    exit "$LAST_STATUS"
  fi
  echo ">>> No reviewer finished. $(review_notes)" >&2
  if [[ -n "$LAST_RAN" ]]; then
    if [[ -s "$LAST_OUT" ]] && REPORT="$(review_write_report "$LAST_RAN" "$LAST_OUT" "$LAST_NOTES_BEFORE" "$LAST_STATUS")"; then
      echo ">>> $(review_cmd_label "$LAST_RAN") failed (exit ${LAST_STATUS}); partial output kept in ${REPORT}" >&2
    else
      echo ">>> $(review_cmd_label "$LAST_RAN") failed (exit ${LAST_STATUS}); it wrote no review" >&2
    fi
  fi
  exit "$LAST_STATUS"
fi

REPORT="$(review_write_report "$ACTUAL" "$ACTUAL_OUT" "${#NOTES[@]}")" || exit 1

echo "" >&2
echo ">>> Review saved to: ${REPORT}" >&2
# 实际答上的审查人交给要它的调用方（MCP 的审查工具），不往 stderr 加行：没配换人时输出和换人之前逐字一样
if [[ -n "${QQ_REVIEW_RESULT_FILE:-}" ]]; then
  printf '%s\n' "$ACTUAL" > "$QQ_REVIEW_RESULT_FILE" || true
fi

# 审查真跑完了才立审查门（按会话 id；见 platform/detect.sh 的 qq_review_gate_open）。
# 带上技能实际跑的流程：技能参数选了 prototype-loop 而配置是重审核时，门照它不立
qq_review_gate_open "$WORKFLOW"
