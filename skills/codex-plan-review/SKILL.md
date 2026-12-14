---
description: "Send a design document to Codex CLI for review, then revise the document based on the findings, in one round: only red-line issues count as critical, and the revised document is not sent back for another round."
---

> Run qq scripts as `${CLAUDE_PLUGIN_ROOT}/bin/<name>`: they are not on PATH, so a bare `plan-review.sh` exits 127.

Respond in the user's preferred language (detect from their recent messages, or fall back to the language setting in CLAUDE.md).

> **Workflow:** take `--workflow <name>` from `$ARGUMENTS` if present, else run `qq-config.py field workflow`. On `prototype-loop`, run one round only and verify the findings yourself ([`shared/prototype-loop.md`](../../shared/prototype-loop.md) §Plan), then hand off to `/qq:execute`; on `heavy-review` (the default), follow this file as written.

Arguments: $ARGUMENTS
- A file path to a design document or plan
- No arguments: pick the target as in step 1

## Execution Flow

### 1. Determine the Target File
Try in order of priority:
1. If the user specified a file path, use it
2. Otherwise check the current conversation for a Claude-generated plan (typically under `Docs/` or similar), use the most recent one
3. If no plan file exists either, **review the current conversation context** — find the most recently discussed design proposal, refactoring suggestion, or review conclusion, write it as a temporary spec file (`Docs/qq/<branch-name>/tmp-review-spec_<YYYYMMDD-HHmm>.md`, timestamped). Get branch name with: `git branch --show-current | tr '/' '_'`
4. Last resort: use `ls -t Docs/**/*.md | grep -v '/qq/' | grep -vE '(_review|-review_[^/]*)\.md$' | head -1` to find the most recently modified design document (excluding qq-generated artifacts and review reports: `<doc>_review.md`, `<doc>_neon_review.md`, `<doc>_claude_review.md`, `<reviewer>-code-review_<timestamp>.md`, including ones older qq versions left in `Docs/<branch>/`)

### 2. Review Round

One round: review, verify, revise. Don't ask the user between the steps, and don't send the revised document back for another round; only revisions in the riskiest parts go back to the reviewer, once (2e).

**`[Critical]` means a red line, nothing else:** built as written, the plan would crash or hang, lose or corrupt saved or persisted data, leave a core feature unusable, or do the opposite of what the user decided. A finding marked `[Critical]` that is none of these is handled as `[Moderate]`. A `Provenance:` finding is handled as 2d says, whatever its severity.

#### 2a. Send to Codex for Review
Run in the background (Bash tool, `run_in_background: true`):
```bash
${CLAUDE_PLUGIN_ROOT}/bin/plan-review.sh <file_path>
```
The script calls `codex exec --sandbox read-only` and writes results to stdout and `<filename>_review.md` (same directory as the document).
It always points the reviewer at the project root's `CLAUDE.md` and adds a provenance check, even with a custom prompt; don't repeat them in yours.

**When Codex can't review:** if the Codex CLI is not installed, or Codex fails with its usage limit, the script moves down `review.fallback` from the qq config (usually set once per machine, e.g. `[neon, claude]`; see the configuration reference, Reviewer fallback): Neon runs `review.neon_command` (user config or `QQ_REVIEW_NEON_COMMAND` only), Claude runs `claude -p` with `review.claude_model` / `review.claude_effort`. It skips a reviewer that is not set up and moves on when Neon fails. The report is then `<filename>_neon_review.md` or `<filename>_claude_review.md` and starts with a line saying who reviewed and why the earlier ones didn't; the rest of this skill runs unchanged. With no `review.fallback`, or on any other Codex error, the run fails as before: report the error, don't switch reviewers by hand.
A review takes 5-10 minutes and you are notified when it finishes; meanwhile you can keep talking with the user.

#### 2b. Read and Summarize Review Results
Read the report named on the script's `>>> Review saved to:` line (`<filename>_review.md` unless a fallback answered; then say which reviewer did) and summarize the findings for the user by severity (`[Critical]`, `[Moderate]`, `[Suggestion]`).

#### 2c. Independent Verification
Verify every critical and moderate finding with a subagent, not with a quick look of your own.

For a `Provenance:` finding, first check this conversation yourself for the user's words on each item: note the ones you find (quote them into the document in 2d), and send the verifier only the items still unbacked. If that leaves no finding to verify, run the Clean Up Gate command (step 3) before 2d: a gate expecting 0 verifiers blocks `Docs/*.md` edits.

Dispatch the verifiers with the Agent tool (`subagent_type: "general-purpose"`, `model: "opus"`). By default hand all of this round's findings to one verifier, which gives a verdict for each; split them into a few groups verified in parallel only when there are too many for one agent to check properly. Each prompt must include the original findings (verbatim), relevant file paths, and the instructions from [../../shared/verification-prompt.md](../../shared/verification-prompt.md).

The review script leaves a gate: Edit/Write on `.cs` and `Docs/*.md` files stays blocked until you write the number of verifiers to it and that many have returned. Write it right after dispatching them:
```bash
source "${CLAUDE_PLUGIN_ROOT}/scripts/platform/detect.sh"
if qq_session_id && [[ -f "$QQ_TEMP_DIR/review-gate-$QQ_SESSION_ID" ]]; then
  IFS=: read -r ts count _ < "$QQ_TEMP_DIR/review-gate-$QQ_SESSION_ID"
  echo "${ts}:${count}:N" > "$QQ_TEMP_DIR/review-gate-$QQ_SESSION_ID"
fi
```
(N = the number of verification subagents dispatched. The gate file is per session; if this session has none, there is nothing to write.)

**Consolidation:** After all subagents return, present each finding's verdict and evidence (citing file paths and key code) to the user.

#### 2d. Revise the Design Document
- Only fix **verified and confirmed** issues; skip rejected ones
- For findings marked as **Confirmed but over-engineered**, fix using the simpler alternative, not Codex's original suggestion
- For each confirmed red-line `[Critical]`, revise the relevant section of the design document
- For confirmed moderate issues, revise as appropriate
- **Provenance findings:** follow [`shared/user-decisions.md`](../../shared/user-decisions.md). Quote the user's words if they exist; if the user wrote the document themselves, reject the finding; otherwise put the item on the "Needs the user's decision" list and write the body with the normal rule (no protection, no added restriction, a cut item back in scope). Never mark it as your own call. Moved items count as fixed
- Present a summary of changes to the user after editing

#### 2e. Fix Check (riskiest parts only)
Only when a revised red line is about a save format, payments, or anything that can lose or corrupt user or player data: run the review script once more on the document, with a custom prompt (its second argument) that quotes those findings, names the sections you revised, and asks only whether each one is now fixed, reporting nothing else (the sections the script appends included). Before running it, copy this round's report to the same name with `_round` after the document's name (`<filename>_round_review.md`, or `<filename>_round_neon_review.md` / `<filename>_round_claude_review.md` after a fallback): the check writes over the report, and the copy keeps this round's findings (its name still ends in `_review.md`, so step 1's last-resort pick skips it). It is not a new round, and it runs once. It opens the review gate again: when it confirms every revision, there is nothing to verify; only the revisions it says are still wrong are verified, as in 2c (write the verifier count to the gate), then revised again, without another check.

#### 2f. Close the Round
- No confirmed `[Critical]` is still open (each one revised, moved to the "Needs the user's decision" list, or rejected) → output "Review passed"
- Every `[Critical]` was rejected and nothing was fixed → also report the rejections with their reasons
- Otherwise → output the final status, naming each `[Critical]` still open

### 3. Clean Up Gate
After the review round ends (the fix check included, for any reason), clean up the gate and its `.announce` marker in one Bash call:
```bash
source "${CLAUDE_PLUGIN_ROOT}/scripts/platform/detect.sh"
if qq_session_id; then rm -f "$QQ_TEMP_DIR/review-gate-$QQ_SESSION_ID" "$QQ_TEMP_DIR/review-gate-$QQ_SESSION_ID.announce"; fi
```

## Handoff

After the review round ends, recommend the next step, and list every "Needs the user's decision" entry this run added (also in `--auto` mode; don't wait for answers):

- **Review passed, plan is solid** → "Plan looks good. Want to run `/qq:execute <path>` to start implementing?"
- **Issues were found and fixed** → "Plan revised. Want to run `/qq:execute <path>`?"

**`--auto` mode:** run `qq-execute-checkpoint.py pipeline-advance --project . --completed-skill "/qq:codex-plan-review" --next-skill "/qq:execute"`, then invoke `/qq:execute <path> --auto`.

## Notes
- `plan-review.sh` needs a configured Codex CLI, or a `review.fallback` with a reviewer that can run.
- Do not change design intent on your own initiative — only fix issues identified by the review
- When editing, preserve the document's overall structure; only change what needs to change
