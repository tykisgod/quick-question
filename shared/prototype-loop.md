# Prototype Loop

qq has two workflows, picked by the `workflow` config key:

- **`heavy-review`** (Heavy Review, the default): every skill runs as its own file describes: a post-design review, a review of every plan, per-phase review subagents, and a code review whose findings are each verified by a subagent behind the review gate.
- **`prototype-loop`** (Prototype Loop): the rules below. The user approves a numbered acceptance checklist, every slice of work starts with a failing check, the main agent verifies the review findings itself, and an agent that did not do the work checks the checklist at the end.

Both review each block of work in one round: `[Critical]` means a red line, a red-line fix is proven by a test and a real run, not by another round, and only fixes in the riskiest code get one fix check (the code review skills' steps d and e).

This is not `work_mode: prototype`. That work mode skips design and plan; the prototype loop keeps both but makes them short, and changes how review and execution run.

**Which workflow applies:** `--workflow <name>` in the skill's arguments wins (a `--auto` pipeline passes it when it resumes a step); otherwise run `qq-config.py field workflow`. Exit code 2 means `qq.yaml` or `.qq/local.yaml` is broken: report the error and stop.

**What is off:** the `review_gate` hook is dropped from `enabled_hooks` under this workflow, so review scripts open no gate, unless the project names it in `hooks.enable`. Findings are verified by the main agent, not by subagents. If a project did re-enable the gate, verify findings with subagents as the review skill's own verification step says, still for one round only.

## The acceptance checklist

The contract for the whole run. Every later step reads it; nothing outside it gets built.

```markdown
# <Feature Name>: Acceptance Checklist

User's request: "<their exact words, 1-3 lines>" (where and when)
Outcome: <one sentence with a number the closeout will measure, e.g. "a 60-crew ship keeps 50 fps in the port scene">
Approved: "<the user's words when they agreed>" (<date>)

## Needs the user's decision
Omit if none. Plain `- ` bullets; keep this heading in English, verbatim.

## References
What was looked up before writing this checklist, and what we take from it. Each with a source the closeout can find:
- <public practice: a conference talk, an engine or studio engineering blog, official docs or a course, a paper, a well-known open-source project>: <how they do it, the pitfalls they hit, what we take and what we leave>
- <a reference game, only if it has a similar feature>: <how it does it, how ours differs and why>
- <prior art in this codebase, if any>: <what is reused>
A small change (a number, a small bug fix) says "Small change, nothing to look up."

## Checklist
1. <what the user gets>. See it: <where: screen, command, file>. Done when: <an observable check>.
2. ...

## Not doing
- <item> (user: "<their words>")
```

- Number the items; never use `- [ ]`: `/qq:execute` ticks unchecked boxes.
- "Not doing" entries that cut part of the user's request need the user's words ([`user-decisions.md`](user-decisions.md)); entries that only draw a boundary around what was never asked for do not.
- Changing the checklist after approval (adding, dropping or rewording an item) needs the user's OK first.

## Design

Write only *what is wanted*: the acceptance checklist above, saved to `Docs/qq/<branch-name>/<feature-name>_design.md` (branch name from `git branch --show-current | tr '/' '_'`). Read the code enough to make "See it" and "Done when" concrete.

Before writing the checklist, look up how others have done it: a short look-up, minutes rather than a research project. Public practice comes first: conference talks (GDC and the like), engine and studio engineering blogs, official docs and courses, papers, well-known open-source projects. Only when the feature has a counterpart in the project's reference games, see how those games do it; take it as a reference, not something to copy. Note prior art in this codebase too. Write what you found, with sources, into the checklist's References section; the user reads it when approving. `/qq:tech-research` and `/qq:design-research` are there when a question needs more than a quick look. Skip design sections and `/qq:post-design-review` unless the user asks.

Present the checklist and wait for the user to approve it. This is the only hard stop of the workflow, and it applies with `--auto` too: write the user's words into the `Approved:` line, and only then move on. With `--auto`, before you wait, stop any pipeline still running in this checkout: otherwise the Stop hook keeps pushing its next skill and tells you not to ask the user. Run `qq-execute-checkpoint.py pipeline-clear --project . --status abandoned` (harmless when there is none). The new pipeline starts after the approval: run `qq-execute-checkpoint.py pipeline-start --project . --type feature --current-skill "/qq:design" --workflow prototype-loop --branch "$(git branch --show-current)"`, then the `--auto` handoff of `/qq:design` step 9 (its `pipeline-advance` records the design doc for the later steps). Without `--auto`, recommend `/qq:plan`.

**`/qq:post-design-review`** is not part of this workflow. If the user invokes it directly, run one review round, verify the findings yourself, and stop.

## Plan

The plan is a slice list, saved to `Docs/qq/<branch-name>/<feature-name>_implementation.md`:

```markdown
# <Feature Name>: Implementation Plan

Design doc: <path>
User's request: <copied verbatim>

## Slices
- [ ] **Slice 1: <title>**. Covers checklist 1, 3. Estimate: <agent time>.
  - Check first: <the test, scenario test, or measuring script>, how to run it, and why it fails today
  - Files: <paths to create or modify>
- [ ] **Slice 2: <title>**. ...
```

Every checklist item is covered by a slice or sits under "Not doing" with the user's words. Checkboxes go only on slices.

Send the plan to review (one round of `/qq:codex-plan-review` or `/qq:claude-plan-review`) only when it touches save data or another persisted format, threading, or a public interface other modules call: those are hard to undo. Otherwise hand off straight to `/qq:execute`. With `--auto`, either way run the `pipeline-advance` of `/qq:plan` §6 (with `--plan-doc` and `--design-doc`) naming the review skill or `/qq:execute` as `--next-skill`, then invoke it with `--auto`.

**Plan review skills** under this workflow: one round, with `--workflow prototype-loop` passed to the review script so it opens no review gate. Verify the Critical and Moderate findings yourself against the plan and the code, fix the confirmed ones (a revision in the riskiest parts gets the skill's one fix check, step 2e, with `--workflow prototype-loop` too; check its answer yourself, and if the project re-enabled `review_gate`, clear the gate the check opened with the skill's Clean Up Gate command once you have), and hand off to `/qq:execute` without a second round.

## Execute

`/qq:execute` keeps its worktree guard, resume check, preflight, compile and checkpoint commands, and its §5 Completion. What changes, in its §4:

- **Each slice:** write its check and run it to see it fail for the reason the plan gives (red). Then implement until the check and the compile pass (green). Then re-read the checklist items the slice covers and note which are met, with the evidence.
- **The spec** (the project's design, architecture or interface docs; not the approved acceptance checklist, which changes only with the user's OK), for work above the trivially-small line ([`large-work.md`](large-work.md) §When to use): before each slice, read what changed in the spec since you last read it ([`spec-sync.md`](spec-sync.md) §Before each step), and put every detail the slice settles that the spec does not settle, or settles differently, on the write-back list as it happens ([`spec-sync.md`](spec-sync.md) §Write-back list); code that departs from a rule the user decided goes back to the rule ([`spec-sync.md`](spec-sync.md) §Which side wins).
- **No review subagents per phase.** Implementation subagents are still fine for independent slices.
- **Look it up first** when a slice uses an engine API, package or engine feature for the first time, builds something many have built before (pathfinding, save data, physics, a UI framework, netcode), or an error has survived one round of debugging: check public practice before writing more code, and note what you used in the plan or the commit message.
- **Re-read the checklist** after writing the plan, when dispatching a subagent, after a context compaction, at the end of each slice, and before handing off. A subagent's prompt contains the checklist verbatim and the line "Findings outside the checklist: note them, don't act on them."
- **Checklist changes** go to the user first; never drop or reword an item on your own.
- **Time:** when a slice has taken more than twice its estimate, tell the user what is taking long and the new estimate before going on.

When all slices are done and the work has a write-back list, merge it into the spec first ([`spec-sync.md`](spec-sync.md) §Merging back into the spec), so the code review's `--spec` compares the merged spec with the code (pass that spec with `--spec` too). Then finish with `/qq:execute` §5 as written: the seams grep, then `qq-execute-checkpoint.py clear --project .` (without it the checkpoint stays `running` and `/qq:go` keeps sending the work back to `/qq:execute`), the summary, and the handoff to the code review with `--spec <design-doc> --spec <plan>`.

## Code review

`/qq:codex-code-review` and `/qq:claude-code-review` run one round:

1. Run the review script once, with the same scope selection and `--spec` rules as the skill, plus `--workflow prototype-loop` so it opens no review gate whatever the config says.
2. Verify each Critical and Moderate finding, and each Missing, Wrong and Unrequested `[Spec]` item, yourself against the code. Present the verdicts.
3. Fix the confirmed ones under the skill's fix rules (`[Critical]` means a red line; protections, added restrictions and scope cuts stay the user's call), then run the checks that cover the fixed code. Prove each red-line fix by running it: a test that fails on the unfixed code and passes after the fix, and one real run of the fixed path (when no check can catch how it looks or feels, the real run with a capture is the proof). In the riskiest code run the one fix check as the skill's step e says, with `--workflow prototype-loop` too, and check its answer yourself; if the project re-enabled `review_gate`, the check opens the gate again: once you have checked the answer, clear it with the step-4 command (`--status failed` while a fix still has to be redone, run again with `verified` once it is proven; write a verifier count to the gate only when you dispatch verifiers). No second round.
4. Record how the review ended with the skill's Clean Up Gate command, one Bash call that also clears a gate the project re-enabled: `qq-run-record.py record --project . --stage review_gate --command "/qq:<this skill>" --status verified --state-only` only when no red line is still open, so `/qq:go` stops recommending the review; otherwise `--status failed` with a `--summary` naming each open red line and the proof it still lacks.
5. With a red line still open, stop as the skill's Handoff says: no `/qq:test`, and under `--auto` clear the pipeline. Otherwise, if this review finishes the plan's work, run the closeout below; then hand off to `/qq:test`; with `--auto`, `pipeline-advance` to it and invoke `/qq:test --auto`.

## Closeout

Before the work is handed over, dispatch one agent that did not take part in the work (Agent tool, `subagent_type: "general-purpose"`, `model: "opus"`). Its prompt holds the checklist verbatim and the design and plan paths (and, where they exist, the base commit, the code under review (its commit, or the working tree), the test command, the write-back list, the spec before and after the merge-back, and the question log), and tells it to:

- measure the Outcome's number first and report it as measured value against target;
- go through the checklist item by item and demand evidence for each: run the check, open the file, read the code. An item without evidence is "not met", never "probably met";
- check that every source under References can be found: the link opens, the talk or document exists, the class name is in the code;
- list separately the items only a person can judge (feel, look, fun), each with how to try it;
- for work above the trivially-small line ([`large-work.md`](large-work.md) §When to use), and only where the material exists:
  - prove the new tests catch bugs: they fail on the code before the change, and a test fails for each of the most important places broken on purpose ([`large-work.md`](large-work.md) §Prove the new tests catch bugs); what it could not run, and why, goes in the report;
  - check that every detail the code settled that the spec does not settle, or settles differently, is on the write-back list, that every entry was merged into the spec or says whom it waits for ([`spec-sync.md`](spec-sync.md) §Before closeout), and that the merge-back left no missing edge state, no contradiction inside the spec and no decision made for someone else ([`spec-sync.md`](spec-sync.md) §Checking a merge-back);
  - with a question log, check it for stale "pending" items, quotes that are not the user's exact words, and recommendations that teach an exploit or add a restriction the user did not ask for ([`asking-the-user.md`](asking-the-user.md) §Before closeout);
- fix nothing, and write its report to `Docs/qq/<branch-name>/<feature-name>_acceptance.md`.

Do not edit its verdicts. What it reports from these added checks gets fixed before the handoff, as listed in [`large-work.md`](large-work.md) §Closeout. Then follow the project's own handoff (its `CLAUDE.md` or `AGENTS.md`), quoting the measured number and every item not met.

## --auto

`/qq:go --auto` under this workflow replaces the `feature` path with:

design → (user approves the checklist) → plan → (one plan review, only for hard-to-undo plans) → execute → one code review round with closeout → test → commit-push

- No approved checklist yet: invoke `/qq:design --auto` **without** `pipeline-start`. Design stops any older pipeline still running here (`pipeline-clear`) before it waits, and starts the new one after the approval (§Design), so no Stop hook pushes on while the user decides.
- Approved checklist, no plan: `pipeline-start` with `/qq:design`, then `pipeline-advance --completed-skill "/qq:design" --next-skill "/qq:plan" --design-doc <design-doc>` and `/qq:plan --auto <design-doc>`. Plan exists: `pipeline-start` with `/qq:execute`, then `/qq:execute --auto <plan>`.
- Each `pipeline-start` gets `--workflow prototype-loop`, so the pipeline records this workflow even when the config says otherwise, and resumes each step with it.
- The `prototype`, `fix` and `hardening` work modes keep their own paths; any design, plan or review step they reach runs the prototype-loop way.
