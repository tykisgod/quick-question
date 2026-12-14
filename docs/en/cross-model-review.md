# Cross-Model Review (Codex Tribunal)

> This document covers both review modes: cross-model (Codex) and Claude-only. Both share the same verification step, gate mechanism, and one-round rule.

Single-model code review has blind spots. A model reviewing its own output tends to share the same assumptions that produced the code in the first place. Cross-model review addresses this by having Codex independently review the diff while Claude verifies each finding against the actual source. Each model catches things the other misses, producing higher-confidence results than either alone.

## The Tribunal Flow

The cross-model review (`/qq:codex-code-review`) runs one round per block of work:

1. Claude sends the diff to Codex CLI for review via `code-review.sh`
2. Codex returns findings classified by severity (Critical, Moderate, Suggestion); Critical is kept for red lines (see Severity below)
3. The Review Gate activates -- Edit and Write operations are blocked
4. Claude has a subagent verify each finding against the actual source code (one subagent for the whole round by default, a few in parallel when the findings are many)
5. Each subagent performs an over-engineering check: is the proposed fix proportionate to the problem?
6. The gate unlocks once ALL verification subagents complete
7. Confirmed critical issues are fixed; over-engineered suggestions get simpler alternatives
8. Each red-line fix is proven by running it, not by another review: a test that fails on the code before the fix and passes after it, plus one real run of the fixed path
9. Only fixes in save or persisted formats, payments, or code that can lose or corrupt user data go back to the reviewer once: the same script on just the fixed files, asking only whether each fix is right. It raises no new findings and is not a new round

```mermaid
flowchart TD
    A["Codex reviews diff"] --> B["Claude verifies each finding"]
    B --> C{"Confirmed?"}
    C -->|No| D["Discard"]
    C -->|Yes| E{"Over-engineered?"}
    E -->|Yes| F["Simpler fix"]
    E -->|No| G["Apply fix"]
    F --> P["Red-line fix: test red before, green after, plus a real run"]
    G --> P
    P --> R{"Save format, payments, or user data at risk?"}
    R -->|Yes| K["Reviewer checks those fixes once"]
    R -->|No| I["Done"]
    K --> I
    D --> I
```

## Review Gate Mechanism

The review gate is a mechanical constraint that prevents code edits while findings are unverified.

- **Gate file:** `$QQ_TEMP_DIR/review-gate-<session_id>`
- **Format:** `<ts>:<completed>:<expected>` — timestamp, number of completed verification subagents, total expected
- **Activation:** `code-review.sh`, `claude-review.sh`, `plan-review.sh`, and `claude-plan-review.sh` open the gate themselves once a review has actually run; the PostToolUse(Bash) hook only announces it
- **Effect:** The PreToolUse hook blocks all Edit and Write operations on `.cs` files and on `.md` files under `Docs/` at the project root; files outside the project are not blocked
- **Release:** The gate unlocks once ALL verification subagents complete (`completed >= expected`), tracked by the PostToolUse Agent hook
- **Stop hook:** `review-gate.sh stop` blocks the stop once while verification is still incomplete; the gate outlives the turn until verification is done, the skill cleans it up, or it expires 2 hours after the review
- **Isolation:** Each session scopes its gate file by its Claude Code session id, so concurrent sessions do not interfere

The gate is cleaned up automatically when the review round ends.

## Severity

All review commands -- cross-model and Claude-only alike -- classify findings into three tiers:

| Severity | What it means | Action |
|----------|---------------|--------|
| Critical | A red line: a crash or hang, lost or corrupted saved or persisted data, a core feature that stops working, the opposite of what the user decided | Fixed; the fix is proven by a test (red before, green after) and a real run |
| Moderate | A real problem below the red lines: logic, performance, error handling, architecture | Fixed at discretion |
| Suggestion | Style, naming, small clean-ups | Reported, usually not acted on |

No finding triggers another review round. The one exception is the fix check above, for the riskiest code only.

Some checks ride along on every run, even when a custom prompt replaces the criteria:

- **Plan / design review — provenance:** protections, restrictions added to stop a player choice, and scope cuts need the user's own words ([`shared/user-decisions.md`](../../shared/user-decisions.md)). Unbacked items come back as one Critical finding; the fix is to cite the user or move the item to a "Needs the user's decision" list.
- **Code review — test quality:** new or changed tests are checked for whether they can fail and whether their expected values are independent of the code under test.
- **Code review — `--spec <path>` (optional, repeatable):** also checks the code against design docs and plans: Missing, Wrong, Unrequested, and Needs runtime check. These come back tagged `[Spec]`, separate from the severities. Confirmed ones are acted on too (missing work is finished or handed off, unrequested protections go to the user); code written for them is proven like any fix, and a piece too big for that is the next block, with its own review round.

## Claude Review Alternative

`/qq:claude-code-review` provides the same review round using `claude-review.sh`, which invokes `claude -p` as a process-isolated reviewer. This is architecturally symmetric with the Codex path: a separate process performs the initial review, then verification subagents check each finding against the actual source. The verification step is structurally identical — parallel subagents verify each finding with the same over-engineering checks — but because the reviewer and verifiers share the same model family, the cross-model blind-spot advantage is reduced. The one-round structure, review gate, red-line severity, and fix proof are all shared.

## Plan Review

The cross-model pattern extends beyond code. Both `/qq:codex-plan-review` and `/qq:claude-plan-review` apply the same review, verify and fix round to design documents and implementation plans instead of code diffs. This catches architectural issues before they reach implementation.

## Requirements

- **Codex review** (`/qq:codex-code-review`, `/qq:codex-plan-review`): Requires Codex CLI (`npm install -g @openai/codex`). When it is not installed or Codex reports its usage limit, the review can move to Neon and then Claude, as `review.fallback` says ([Reviewer Fallback](configuration.md#reviewer-fallback)); the command that runs Neon, `review.neon_command`, is read only from the user config or `QQ_REVIEW_NEON_COMMAND`, never from files inside the project; the report is then named after the reviewer that answered
- **Claude review** (`/qq:claude-code-review`, `/qq:claude-plan-review`): Requires Claude CLI (`claude`); `review.claude_model` / `review.claude_effort` set its `--model` / `--effort`
- **MCP one-shot review**: `qq_code_review` and `qq_plan_review` MCP tools are available for non-Claude hosts (one-shot, no verification step); `reviewer` is `claude`, `codex` (with the same fallback) or `neon`, and the result's `reviewer` names the one that answered

## Related Docs

- [Hook System](hooks.md) -- review gate hooks (PreToolUse, PostToolUse, Stop)
- [Architecture Overview](../dev/architecture/overview.md) -- where review fits in the plugin layers
- [Configuration](configuration.md) -- `policy_profile` controls review intensity
