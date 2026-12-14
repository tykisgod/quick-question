---
description: "Cross-model code review via Codex CLI — reviews uncommitted changes by default in one round; red-line fixes are proven by a test and a real run, not by another round. Use after implementation (e.g. /qq:execute), before /qq:test and /qq:commit-push."
---

> Run qq scripts as `${CLAUDE_PLUGIN_ROOT}/bin/<name>`: they are not on PATH, so a bare `code-review.sh` exits 127.

Respond in the user's preferred language (detect from their recent messages, or fall back to the language setting in CLAUDE.md).

> **Workflow:** take `--workflow <name>` from `$ARGUMENTS` if present, else run `qq-config.py field workflow`. On `prototype-loop`, run the single round of [`shared/prototype-loop.md`](../../shared/prototype-loop.md) §Code review instead of the round below (it ends with recording the review and, when the work is finished, §Closeout); on `heavy-review` (the default), follow this file as written.

Arguments: $ARGUMENTS
- No arguments: review uncommitted changes (default)
- `--base <branch>`: full branch diff against a base
- `--commits`: review only the most recent commit
- `--files "a.cs b.cs"`: explicit file list
- `--spec <path>` (repeatable): also check the changes against these specs (design doc, plan, or any doc that records the user's decisions)

## Review Scope Selection (no scope argument)

`--spec`, `--prompt`, and the other flags do not choose the scope. Unless `$ARGUMENTS` has `--base`, `--commits`, or `--files`, pick the scope below and pass it along with the other flags. `--auto` belongs to this skill and the script ignores it; `--workflow <name>` the script uses only to decide whether to open the review gate.

**Default: uncommitted changes.** Run `{ git diff --name-only HEAD -- '*.cs'; git ls-files --others --exclude-standard -- '*.cs'; } | sort -u` to get the changed and new files.

Override order:
1. **User specified a scope** (e.g. "review Phase 8") → follow user intent
2. **No uncommitted changes but branch has commits** → `git diff --name-only develop...HEAD -- '*.cs'`
3. **User says "review the whole branch"** → `--base develop`

Pass the file list to the review script as `--files`.

A "Focus on" and "Critical only when" written for this change go in through `--prompt`; other agents still changing the working tree: review the committed snapshot instead, under the original checkout's workflow and review gate. How: [`shared/large-work.md`](../../shared/large-work.md) §Review prompt additions and §Reviewing a committed snapshot.

## Spec Check

When the changes finish a feature or a milestone, also pass its design doc and plan with `--spec` (next to the scope from above). The review then also lists what the specs ask for that the code does not do, what it does differently, and protections or restrictions nobody asked for. Skip it for small fixes. Code written for confirmed Missing or Wrong `[Spec]` items is proven like any fix (step d); a piece too big for that is the next block of work and gets its own review round.

## Execution Flow

### 1. Review Round

One round per block of work (the scope picked above): review, verify, fix, prove the fixes. Don't ask the user between the steps, and don't start a second round: fixes are proven by running them (d), and only fixes in the riskiest code go back to the reviewer, once (e).

**`[Critical]` means a red line, nothing else:** the change crashes or hangs; it loses or corrupts saved or persisted data; a core feature stops working; or it does the opposite of what the user decided. A finding marked `[Critical]` that is none of these is handled as `[Moderate]`.

#### a. Send to Codex for Review
If `qq-policy-check.sh` is available, first run it on the same changed `.cs` files and treat its deterministic findings as established.

Run in the background (Bash tool, `run_in_background: true`):
```bash
${CLAUDE_PLUGIN_ROOT}/bin/code-review.sh $ARGUMENTS
```
The script runs `codex exec` on a diff it builds, with the Unity best-practice checklist in the prompt (sent on stdin; long argv is truncated on Windows), at the model's highest reasoning level by default. It always adds a test-quality section (and a spec-conformance section with `--spec`), even with a custom `--prompt`; don't repeat them in yours. Results go to stdout and `Docs/qq/<branch-name>/codex-code-review_<timestamp>.md`.

Override reasoning effort per run with `--effort <level>` (any level the model supports, e.g. `high`, `xhigh`, `ultra`; `config` inherits `~/.codex/config.toml`) or globally via the `QQ_CODEX_EFFORT` env var. If Codex answers 400 "model is not supported when using Codex with a ChatGPT account", the CLI is usually older than the model: `npm i -g @openai/codex@latest`.

**When Codex can't review:** if the Codex CLI is not installed, or Codex fails with its usage limit, the script moves down `review.fallback` from the qq config (usually set once per machine, e.g. `[neon, claude]`; see the configuration reference, Reviewer fallback): Neon runs `review.neon_command` (user config or `QQ_REVIEW_NEON_COMMAND` only), Claude runs `claude -p` with `review.claude_model` / `review.claude_effort`. It skips a reviewer that is not set up and moves on when Neon fails. The report is named after the reviewer that answered (`neon-code-review_<timestamp>.md`, `claude-code-review_<timestamp>.md`, same folder) and starts with a line saying who reviewed and why the earlier ones didn't; the rest of this skill runs unchanged. With no `review.fallback`, or on any other Codex error, the run fails as before: report the error, don't switch reviewers by hand.

A review takes 5-15 minutes and you are notified when it finishes; meanwhile you can keep talking with the user.

#### b. Read and Summarize Review Results
Read the report named on the script's `>>> Review saved to:` line (after a fallback it is not `codex-code-review_*`; say which reviewer answered) and summarize the findings for the user by severity (`[Critical]`, `[Moderate]`, `[Suggestion]`), with any `[Spec]` items (only with `--spec`) listed apart from the severities.

#### c. Independent Verification
Verify every critical and moderate finding with a subagent, not with a quick look of your own. Verify Missing, Wrong, and Unrequested `[Spec]` items the same way, passing the spec paths. Needs-runtime-check items and the not-due-yet line are not verified: give the user at most 5 runtime checks (the likeliest to be wrong); the rest stay in the review file.

In a Unity project, work out the live Editor channel once — `qq-unity-cli.py channel --project "$PWD"` prints `unity-cli` (calls go through `unity command --project-path "$PWD" --json --no-banner …`), `tykit` or `none`; see [`shared/unity-live-state.md`](../../shared/unity-live-state.md) — and name it in each verifier's prompt (on `tykit`, also give it [`shared/tykit-reference.md`](../../shared/tykit-reference.md)). Item 7 of the verification prompt says how a verifier uses it.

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

**Aggregation:** After all subagents return, present each finding's verdict and evidence to the user.

#### d. Fix the Code
- For each **confirmed** red-line `[Critical]`, locate and fix the code
- For findings marked **confirmed but over-engineered**, fix using the simpler alternative, not Codex's original suggestion
- For confirmed moderate issues, fix at discretion
- Fix a bug by correcting the logic or the numbers. Protections, added restrictions, and scope cuts are the user's call ([`shared/user-decisions.md`](../../shared/user-decisions.md)): if the only fix you see is one of them, or a confirmed Unrequested `[Spec]` item is one without the user's words, put it on the "Needs the user's decision" list and keep the normal rule in the code
- **Confirmed Missing or Wrong `[Spec]` items:** finish or fix them (not-due-yet items wait for their milestone); if one is too big for this pass, list it in the handoff, never drop it silently
- After this round's fixes, compile and run the tests covering the changed code (`/qq:test` with the narrowest scope)
- **Prove each red-line fix by running it, not by reviewing it again:** before fixing, write a test that reproduces the finding and run it on the unfixed code: it must fail on its assertion; after the fix it passes. Then run the fixed path once for real (the game in the editor or a build, or the actual command or tool) and note what you saw. When no automated check can catch the finding (how something looks or feels on screen), say so: the real run, with a capture of what you saw, is the proof. Code written for Missing or Wrong `[Spec]` items gets the same proof
- Present a summary of changes to the user, with the proof each red-line fix actually has: its test (red, then green) or why no check can catch it, and what the real run showed

**Test failures unrelated to this change** (e.g. existing bugs in other modules): ask the user whether to investigate and fix them, or note them and continue the review. Don't decide on your own that they can be skipped.

#### e. Fix Check (riskiest code only)
Only when a fixed red line sits in a save format, payments, or code that can lose or corrupt user or player data: run the review script once more, as the fix check of [`shared/large-work.md`](../../shared/large-work.md) §Proving a fix. It reviews only the files the fixes changed (`--files`), and its `--prompt` quotes the fixed findings and asks only whether each one is now fixed, with no new findings. The check counts only once you have its report (the script's `>>> Review saved to:` line): an exit 0 that printed `No code changes found` reviewed nothing. `--files` splits its list at spaces, so when a fixed file's path has a space, commit the fixes and check a clean snapshot of the fix commit with `--commits` instead ([`shared/large-work.md`](../../shared/large-work.md) §Reviewing a committed snapshot). It is not a new round, and it runs once. It opens the review gate again: when it confirms every fix, there is nothing to verify; only the fixes it says are still wrong are verified, as in c (write the verifier count to the gate), then fixed again and proven as in d, without another check.

#### f. Close the Round
- No confirmed `[Critical]` is still open (each one fixed and proven, or rejected) → output "Review passed"
- Every `[Critical]` was rejected and nothing was fixed → also report the rejections with their reasons
- A confirmed `[Critical]` is still open (not fixed, its fix not proven, or waiting on the user's decision) → output the final status, naming each one

### 2. Clean Up Gate
When the round ends (the fix check included), record how it ended and close the gate with the one command below, run as a single Bash call: it writes the record, then removes the gate file and its `.announce` marker. Split into separate calls, the PostToolUse hook after the first call can still find the marker and write `locked` over the record, and `/qq:go` recommends the review again.

- **Passed:** no confirmed `[Critical]` is still open (each one fixed and proven, or rejected), also when there was nothing to verify → `STATUS=verified`, so `/qq:go` stops recommending the review.
- **Not passed:** a confirmed `[Critical]` is still open (not fixed, its fix not proven, the fix check says it is still wrong, or it waits on the user's decision) → `STATUS=failed`, with `SUMMARY` naming each one and what it still lacks. This replaces the `verified` the gate wrote when the verifiers returned, which only said the findings were checked.

```bash
STATUS=verified; SUMMARY="review passed"   # not passed: STATUS=failed; SUMMARY="<each open red line and what it lacks>"
"${CLAUDE_PLUGIN_ROOT}/bin/qq-run-record.py" record --project . --stage review_gate --command "/qq:codex-code-review" --status "$STATUS" --summary "$SUMMARY" --state-only
source "${CLAUDE_PLUGIN_ROOT}/scripts/platform/detect.sh"
if qq_session_id; then rm -f "$QQ_TEMP_DIR/review-gate-$QQ_SESSION_ID" "$QQ_TEMP_DIR/review-gate-$QQ_SESSION_ID.announce"; fi
```
When the missing proof comes in later (the test red then green, the real run), run the same command with `STATUS=verified`; the review is not run again.

## Handoff

After the review round ends, recommend the next step:

- **Review passed, no issues** → "Code looks good. Want to run `/qq:test` to verify?"
- **Issues were found and fixed** → "Fixed N issues.", then each red-line fix with the proof it actually has (a test red then green, the real run, a capture when no check can catch it), then "Want to run `/qq:test` to make sure nothing broke?"
- **Open `[Spec]` items or "Needs the user's decision" entries** → list each with its spec line, and whether it waits for a later milestone or for the user (also in `--auto` mode; don't wait for answers)
- **A red line still open** → list each with what it still lacks (the fix, its test, the real run, or the user's decision), then "Fix or prove these, then record the review as passed with the Clean Up Gate command; or run `/qq:test` to check impact?"

**`--auto` mode:** when the review passed, run `qq-execute-checkpoint.py pipeline-advance --project . --completed-skill "/qq:codex-code-review" --next-skill "/qq:test"`, then invoke `/qq:test --auto`. When a red line is still open (`STATUS=failed` above), stop here instead of going on to `/qq:test`: run `qq-execute-checkpoint.py pipeline-clear --project . --status abandoned`, so the Stop hook does not send you back into this review, and end with the handoff naming each open red line and the proof it still lacks.

## Notes
- `code-review.sh` needs a configured Codex CLI, or a `review.fallback` with a reviewer that can run.
- **Zero findings on a 20+ file diff:** check that the call really reviewed: the codex header line `reasoning effort:` (no `--effort` / `QQ_CODEX_EFFORT` override lowered it), the exit code, and stdout for errors. Re-run only when that shows the call failed (an error, or a lowered effort); a valid zero-finding review closes the round as it is.
- When fixing, only address the actual issues Codex identified — do not opportunistically refactor surrounding code
