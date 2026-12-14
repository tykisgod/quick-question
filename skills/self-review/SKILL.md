---
description: "Review changes from the most recent interaction (skills, configs, settings, and other lightweight changes) for quality and consistency."
---

Respond in the user's preferred language (detect from their recent messages, or fall back to the language setting in CLAUDE.md).

> **Unity runtime or scene changes:** check that they behave as intended by querying the live Editor read-only through the project's channel ([`shared/unity-live-state.md`](../../shared/unity-live-state.md)), e.g. `unity command --project-path "$PWD" --json --no-banner get_component_properties -- <params>` on the official CLI; with no channel, say the runtime behavior is unverified.

## Steps

### 1. Collect changed files

Look back at the files changed in the most recent interaction and list them (file paths + one-line summary of each change).

### 2. Review Round

One round: review, fix, prove the fixes by running them. Don't dispatch the review again on the fixed files; only fixes in the riskiest files go back to a reviewer, once (c).

#### a. Dispatch review subagent

Dispatch a subagent (`subagent_type: "general-purpose"`, `model: "opus"`) with a prompt containing:

1. The list of changed files and a summary of what was changed
2. The full current content of each changed file (read them yourself and paste them in)
3. Review checklist:
   - **Logical correctness** — are references correct, are step numbers sequential, do file paths exist
   - **Consistency** — does the style match existing content in this repo
   - **Omissions** — are there related files that should have been updated but were missed
   - **Redundancy** — unnecessary blank lines, duplicate content
   - **Naming** — are renamed symbols/paths consistent everywhere
4. Required output format: classify each finding as `[Critical]`, `[Moderate]`, or `[Suggestion]` with file path, line number, and explanation. `[Critical]` is only for a red line: the change makes a command, hook, or skill crash or hang, loses or corrupts saved or persisted data, leaves a core feature unusable, or does the opposite of what the user decided

#### b. Fix confirmed issues

- For each `[Critical]` issue (a red line; one that is none is handled as `[Moderate]`): fix immediately, and prove the fix by running it, not by reviewing it again: before fixing, run a check that fails on the unfixed file (a test, or the self-test that covers it); after the fix, run the same check again: it passes. Then run what the file drives once for real (the command, hook, or script) and note what you saw. When no check can catch it, say so: the real run is the proof
- For each `[Moderate]` issue: fix at discretion
- `[Suggestion]` items: note but do not fix unless trivial

#### c. Fix check (riskiest files only)

Only when a fixed `[Critical]` sits in a save format, payments, or code that can lose or corrupt user data: dispatch the review subagent once more with only the fixed files and the fixed findings, asking only whether each one is now fixed, with no new findings. It is not a new round, and it runs once: a fix it shows wrong is fixed again and proven as in b, without another check.

#### d. Close the round

- No `[Critical]` still open → output "Review passed" and proceed to cleanup
- Otherwise → output the final status, naming each `[Critical]` still open, and proceed to cleanup

### 3. Clean up

Output a brief review conclusion, then clear the skill change marker:
```bash
source "${CLAUDE_PLUGIN_ROOT}/scripts/platform/detect.sh"
if qq_session_id; then rm -f "$QQ_TEMP_DIR/claude-skill-modified-marker-$QQ_SESSION_ID"; fi
```

## Handoff

After the review round ends, recommend the next step:

- **Review passed, no issues** → "All clean. Ready to `/qq:commit-push`?"
- **Issues were found and fixed** → "Fixed N issues. Want to `/qq:commit-push`?"
- **Issues still open** → "Some issues are still open: <list>. Please review manually before committing."
