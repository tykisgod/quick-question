# Large Work

How to carry a piece of work that needs a plan and several steps from an approved design to a merge: research in blocks, several agents writing at once, proving that new tests catch bugs, and reviewing a committed snapshot while the working tree is still changing. It adds no review round, stop, or gate: how often plans and code are reviewed stays with the workflow ([`prototype-loop.md`](prototype-loop.md) for `prototype-loop`; the skills as written for `heavy-review`). When the project's own rules (its `AGENTS.md` or `CLAUDE.md`) say otherwise, they win.

## When to use

Work that needs a plan and several steps: a subsystem, a server slice, a port of a whole reference implementation. Below the line `/qq:execute` already draws in §1 Worktree Guard (≤ 3 steps touching ≤ 3 files, no compilation) this guide does not apply.

Whether the main agent only coordinates and writes no implementation code itself is still `/qq:execute` §3's Large classification (> 8 steps, or > 12 files across > 3 modules).

## Checklist

Copy into your reply and tick as you go:

```
Large work:
- [ ] 1 Research in blocks
- [ ] 2 Draft the plan
- [ ] 3 Plan review, as the workflow says
- [ ] 4 Fix the plan; commit the plan and the review
- [ ] 5 Before each step: read the spec again
- [ ] 6 Each step: the code and its checks (check first under prototype-loop)
- [ ] 7 Code review, as the workflow says
- [ ] 8 Closeout check at the end of the review (prototype-loop)
- [ ] 9 Merge as the project says; clean up (§Closeout)
```

1. §Research in blocks: `/qq:plan` §2's exploration, split by block.
2. Write the plan with `/qq:plan`. Under `prototype-loop` every slice names its failing check first ([`prototype-loop.md`](prototype-loop.md) §Plan). Details the spec does not settle and the plan does go on the write-back list ([`spec-sync.md`](spec-sync.md) §Write-back list).
3. `prototype-loop`: one round, only for hard-to-undo plans (§Plan there). `heavy-review`: one round of `/qq:codex-plan-review` or `/qq:claude-plan-review`, for every plan. Whenever the plan is reviewed, give the review script a custom prompt (its second argument) that keeps the default criteria (architecture, correctness, completeness, feasibility; `[Critical] [Moderate] [Suggestion]`, Critical only for red lines; `[Uncertain]` instead of guessing) and adds: check the plan against <the spec> and the existing code under <dirs>, the spec wins where they disagree, and list the spec sections and files read before the findings.
4. Fix the confirmed findings in the plan as the review skill says, or write why not. The plan review scripts save their report next to the plan (`foo_review.md`, or `foo_neon_review.md` / `foo_claude_review.md` when Neon or Claude reviewed, for `foo.md`); commit it with the plan.
5. [`spec-sync.md`](spec-sync.md) §Before each step.
6. `/qq:execute`. Under `prototype-loop`: the failing check first, then green ([`prototype-loop.md`](prototype-loop.md) §Execute). Several agents at once: §Several agents writing at once.
7. `/qq:codex-code-review` or `/qq:claude-code-review` as the workflow runs them, with this block's §Review prompt additions in `--prompt`. Working tree still being changed by other agents: §Reviewing a committed snapshot. Red-line fixes are proven by running them, and only the riskiest get one fix check: §Proving a fix.
8. Under `prototype-loop`, the one closeout the code review already ends with ([`prototype-loop.md`](prototype-loop.md) §Code review step 5, then §Closeout); its checker also does §Prove the new tests catch bugs below. No second closeout. `heavy-review` has no closeout check.
9. The project's merge rules, then §Closeout's cleanup: worktrees left clean or removed, exports deleted.

## Research in blocks

Split the research by block: a module, or one direction of inquiry. One agent per block (with a single block, or when the design already looked up public practice, the main agent can do it, and the plan says what was read) reads the spec, the existing code, and public practice (official docs, well-known open-source projects, engineering write-ups), and brings back the points with where it found them (spec section, `file:line`, link). The prompt is under §Subagent prompts. `/qq:tech-research` is there when one question needs more than this.

## Several agents writing at once

- When agents each commit their own block: one branch and one worktree per block. The main agent creates them **one at a time** before dispatching anyone: several `git worktree add` running at once fight over the repository lock.
- Never let several agents commit in one checkout: their commits trample each other.
- Only the main agent merges the blocks (in `/qq:execute`'s Large mode, the wiring after the merges is one more dispatched step). Merge one block, run the checks, then the next.
- The Agent tool's `isolation: "worktree"` (`/qq:execute` §4) gives each agent a fresh worktree of its own; the rule above is for worktrees you create yourself.

```bash
# main agent, in its own worktree, one line per block, each finished before the next
git worktree add -b <block-branch> <dir-outside-the-repo>/<repo>-wt-<block> <start-commit>
# later, one block at a time
git merge <block-branch>    # then run the checks before merging the next block
```

Branch names and where worktrees live follow the project's rules.

## Progress notes

`/qq:execute`'s checkpoint resumes the main agent only. Every agent writing code keeps a notes file (its path in the agent's prompt): where it is, what it is unsure of, where it departed from the plan. On start, and when resuming, it reads `git log`, `git status` and the notes, and continues half-done work, uncommitted changes included, instead of starting over. A re-dispatched agent then picks up where the last one stopped.

## Subagent prompts

Every subagent prompt carries these lines (under `prototype-loop` also the checklist verbatim and "Findings outside the checklist: note them, don't act on them.", [`prototype-loop.md`](prototype-loop.md) §Execute):

```
Working directory: <worktree absolute path>, branch <name>. Change files in this directory only. (Read-only agents: change no file.)
Delete no file the plan does not call for, and clear no directory, scratch directories included. Run no git command that drops or rewrites existing commits.
Exports (an older version, or the code under review to test or break) go only to <scratch dir outside the repo>, read-only agents included; never link them or copy them into the repository. List the exports you made when you return.
```

A read-only agent's prompt also names the in-place commands it must not run (`sed -i`, `perl -pi`, `git checkout -- <file>`, formatters that rewrite files).

**Research block:**

```
You research "<block>" for the plan of <this work>. Change no file except <path> below.
Read: <spec path and sections>, the existing code under <dirs>; public practice as needed (official docs, open-source projects, engineering write-ups).
Write to <path>:
1. What the spec asks of this block, item by item, with section numbers
2. What the code already has and what is missing, with file:line
3. How others do it, which way we take and why, with links
4. Where this block meets the others, and what you are unsure of
```

**One implementation step** (one agent per block). Keep one of the two bracketed lines: a step's check comes first only under `prototype-loop` ([`prototype-loop.md`](prototype-loop.md) §Execute) or when the plan says so.

```
You implement step <N> "<name>": <the step, pasted from the plan, with the interfaces it uses from earlier steps>.
Work in <this block's worktree> on <this block's branch>: commit there only; merge nothing into the main branch and push nothing; the main agent merges the blocks.
First read git log, git status and <notes path>. Work left half done (uncommitted changes included): understand it and continue, don't start over.
Then check the specs: <spec kept on the main branch> — see whether it changed on origin/<main branch> (fetched by the main agent just before dispatch) since <commit last read>; if it did, it wins, note it. <the design doc and plan on this work's branch> stay the source as approved.
<prototype-loop, or the plan names this step's check first:> Write this step's check first and run it on the commit before your change: it must fail (note on which assertion). Then implement until it passes.
<otherwise:> Implement the step and run the checks the plan names for it.
Run the tests with <the test command>.
Keep <notes path> current: where you are, what you are unsure of, where you depart from the plan. Whoever resumes after you relies on it. Details you settle that the spec does not: add them to <write-back list> as you go.
Return: the commit id; the new checks (and, when written first, where each failed before the change); what differs from the plan, and why.
```

## Prove the new tests catch bugs

Two checks. Under `prototype-loop` the closeout checker does them (no extra agent); `heavy-review` does not require them. Both run in exports outside the repository, never in the worktree.

1. **Red on the old code.** Export the commit before the change, copy every new and changed test into it, run them. They should fail on their assertions. A test that fails only because a table or file is missing proves nothing about its assertions: check 2 has to cover it. A test that was not copied in, or not found, is not a red: fix the copy and run again.
2. **Break it on purpose.** In an export of the code under review (its commit, or, when it is not committed yet, the working tree's tracked and new files), first run the related tests unbroken: they must pass, or a break proves nothing. Then break one place at a time and run them again: delete a condition, turn `<` into `<=`, drop a column from a constraint or trigger, let a forbidden state through, skip a write that must happen. Pick the most important few, not every line. Record one row per break: what was broken, which test should fail, whether it did. A break no test catches is a test gap: report it, and the main agent adds the test (red first, as for any fix) before handing over. A break in a path the checklist says is checked by reading the code goes in the report, and is not a test gap.

In projects whose tests need an engine editor, do this in another checkout that can run them. A fresh worktree or export may need the engine's import step before its tests run (Godot: `godot --headless --path <dir> --import` once); give the test command `< /dev/null` and a time limit, so a test stuck in a debugger prompt fails instead of hanging. If you cannot run them, say in the report that it was not done and why; never skip it silently.

```bash
set -o pipefail
B=<commit before the change>
X=<scratch dir outside the repo>/base-${B:0:8}
mkdir -p "$X"
git archive "$B" | tar -x -C "$X" || exit 1
mkdir -p "$(dirname "$X/<same relative path>")"
cp <worktree>/<new test file> "$X/<same relative path>" || exit 1    # every new and changed test; a copy that fails stops the check
# dependency folders (node_modules and the like): link them inside the export only. Already there (a link from an earlier run):
# leave it, never link again: ln into an existing directory puts the link inside it
D="$X/<subdir>/node_modules"
[ -e "$D" ] || [ -L "$D" ] || ln -s <worktree>/<subdir>/node_modules "$D" || exit 1
(cd "$X/<subdir>" && <the test command>)                     # expect red; note which assertion

C=<reviewed commit>
M=<scratch dir outside the repo>/mut-${C:0:8}
mkdir -p "$M"
git archive "$C" | tar -x -C "$M" || exit 1
# not committed yet: copy the working tree's tracked and new files instead (run in the worktree)
#   git ls-files -z --cached --others --exclude-standard |
#     while IFS= read -r -d '' p; do if [ -e "$p" ] || [ -L "$p" ]; then printf '%s\0' "$p" || exit 1; fi; done |   # skip files deleted in the tree
#     tar --null -T - -cf - | tar -x -C "$M" || exit 1
D="$M/<subdir>/node_modules"                                    # dependency links as above, inside $M only
[ -e "$D" ] || [ -L "$D" ] || ln -s <worktree>/<subdir>/node_modules "$D" || exit 1
(cd "$M/<subdir>" && <the related tests>) || exit 1             # unbroken first: must pass
f="$M/<implementation file>"
cp "$f" "$f.orig"
# break one place in $f with the edit tool (only in $M, never in the worktree)
(cd "$M/<subdir>" && <the related tests>); echo "exit $?"
mv "$f.orig" "$f"                                             # restore, then break the next place
```

## Reviewing a committed snapshot

When other agents are still changing the working tree, don't review it: the review would read half-made changes. Commit your own changes and review the commit.

1. Open a clean worktree on the commit under review (`C=<its full id>`), outside the repository: `git worktree add --detach <scratch dir>/review-${C:0:8} "$C"`.
2. Make the snapshot run under the same workflow and review gate as the original checkout. The workflow is the one the review skill runs: its `--workflow` argument when it got one, otherwise what `qq-config.py field workflow` says in the original checkout. `.qq/local.yaml` is not tracked, so it does not follow into a new worktree, and an uncommitted `qq.yaml` change does not either; nor do `CLAUDE.md`, `AGENTS.md` or `.mcp.json` where the project leaves them untracked, and the reviewer reads those, so copy them over. Run in both:
   ```bash
   "${CLAUDE_PLUGIN_ROOT}/bin/qq-config.py" field workflow --project <dir>
   "${CLAUDE_PLUGIN_ROOT}/bin/qq-config.py" hook-enabled review_gate --project <dir>
   "${CLAUDE_PLUGIN_ROOT}/bin/qq-config.py" hook-enabled review_gate --workflow <that workflow> --project <dir>
   ```
   The review script opens the gate only when both gate answers are `true`. If any answer differs between the two, copy the difference into the snapshot (the original's `.qq/local.yaml`, its uncommitted `qq.yaml`) and run both again. Review only once they match.
3. Run the review script from the session that owns the task (the review gate is keyed by session), in the snapshot (`(cd <snapshot> && <review script> …)`), with `--base <base commit>` (or `--commits` when only the last commit is under review) and `--workflow <that workflow>`. Not `--files`: it reviews uncommitted changes, and a clean snapshot has none.
4. The review changes no reviewed code. The snapshot has no branch, so the script writes its report directly under the snapshot's `Docs/qq/`: copy it to the original checkout's `Docs/qq/<branch-name>/`, where the skills look for it. Write the full 40-character commit id reviewed into the notes, or into the report while copying it with the shell (a review gate blocks editing `Docs/` until verification ends), so everyone knows which version it covers.
5. Verification is dispatched from the same session in the original checkout (the review gate counts there); the verifiers read the reviewed commit in the snapshot, not the working tree. Fixes, tests, recording the review state and clearing the gate happen in the original checkout, in the same session. Commit only the files you fixed, by path (never `git add -A` or `commit -a`); run tests that other agents' unfinished changes would disturb in an export of your fix commit (§Prove the new tests catch bugs).
6. When verification is done, check out the tracked files step 2 changed in the snapshot, delete the untracked ones it copied, the report and any generated files there by name, and `git worktree remove` it without `--force`. The fix check (§Proving a fix), when one is due, reviews a new snapshot of the fix commit.

## Review prompt additions

For this block, write two paragraphs into the review prompt: **Focus on** (what this block most risks: duplicate or lost writes under retries, states the spec forbids, existing flows broken by this step, tests that don't test what they claim) and **Critical only when**: the red lines, said for this block (for example: a crash or hang; lost, duplicated or corrupted saved data, money or items, including through a migration or a protocol that cannot be changed after merge; a core feature of this block that stops working; the opposite of a decision the user made, as the spec records it). Everything else, a test that does not test what it claims included, is Moderate at most; wording and style are never Critical. Each Critical says where (`file:line`), why it is wrong, how to trigger it (the concrete input and order), and how to fix it.

Pass them with the review script's `--prompt`. `--prompt` replaces the default criteria, so keep those in it too (bugs, architecture, performance, security, style; `[Critical] [Moderate] [Suggestion]`; cite file and lines; `[Uncertain]` instead of guessing). The script still adds its test-quality and spec sections. This is the same review round, not another one.

## Proving a fix

A review round is not followed by another round. Each confirmed red-line finding is fixed, then proven by running it:

1. **A test, red then green.** Before fixing, write a test that reproduces the finding with the trigger the review wrote down, and run it on the unfixed code: it must fail on its assertion (note which); one that fails only because a table or file is missing proves nothing. Fix, and run it again: it passes. When other agents' unfinished changes would disturb the run, run it in an export (§Prove the new tests catch bugs).
2. **A real run.** Run the fixed path once the way a user meets it (the game in the editor or a build, the command or tool itself), and note what you did and what you saw.

When no automated check can catch the finding (how something looks or feels on screen), say so and let the real run be the proof, with a capture of what you saw; don't build a heavy test just to have one.

Write both into the progress notes and the handoff. Code written for Missing or Wrong `[Spec]` items is proven the same way; a piece too big for that is the next block, with its own review round.

**The fix check.** Only fixes in a save format, payments, or code that can lose or corrupt user or player data go back to the reviewer, once, and only those fixes. Run the same review script on just the files the fixes changed: `--files` (it diffs them against `HEAD`, so run it before committing the fixes), or, when the round reviewed a committed snapshot or a fixed file's path has a space (`--files` splits its list at spaces), a new snapshot of the fix commit (the fixes in one commit) with `--commits`. The check counts only once you have its report (the script's `>>> Review saved to:` line); an exit 0 that printed `No code changes found` reviewed nothing. Its `--prompt` replaces the criteria with one request: here are the round's report (its path; one per block when the round was split) and the fixed findings, quoted with their triggers; replay each trigger against the fixed code and answer for each only "fixed" or "not fixed, because …"; report nothing else, including from the sections the script appends. The check is not a new round and runs once. When it confirms every fix, there is nothing to verify; only the fixes it says are still wrong are verified, as the workflow verifies a round (`heavy-review`: a subagent, counted by the review gate; `prototype-loop`: yourself), then fixed again and proven as above, without another check.

## Splitting one review round

When the change is too big for one reviewer to read (a whole ported subsystem), run the review script once per block in the same round, each with a `--prompt` naming that block's files (or `--files` for uncommitted changes). Run them all before verifying anything: each run resets the review gate. Then verify every finding of the round together, as the workflow says (`heavy-review`: the review skill's verification step; `prototype-loop`: yourself, or subagents when the project re-enabled the gate, as [`prototype-loop.md`](prototype-loop.md) says), into one conclusion. That is the round's division of labour, not an extra round.

## Closeout

- Must-fix items the closeout check found (`prototype-loop`) are fixed before the handoff, and the handoff still quotes the checker's report unedited and says what was fixed since: items not met, test gaps and spec violations, code red then green; write-back entries merged; stale question-log or spec text and quotes that are not the user's words corrected; recommendations that teach an exploit or add an unrequested restriction rewritten, and anything that is a protection, added restriction or scope cut put on "Needs the user's decision" ([`user-decisions.md`](user-decisions.md)); Critical merge-back findings fixed. Moderate findings go on the list for later, kept in the notes and repeated in the handoff.
- `git status --short` in every worktree shows nothing extra (links, copied files).
- Exports are disposable. The main agent deletes the ones it and its subagents made, by name, and never a whole scratch directory. Subagents delete nothing.
