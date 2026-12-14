#!/usr/bin/env bash
# review-prompts.sh — The review prompt text, for review.sh (every reviewer gets the same prompt).
# Source this file; it defines functions only. Each function prints one prompt section to stdout.
#
#   qq_review_code_criteria             -> code review: default criteria (replaced by --prompt)
#   qq_review_plan_criteria             -> plan review: default criteria (replaced by the custom prompt argument)
#   qq_review_code_context              -> code review: project context and the Unity checklist
#   qq_review_provenance_section        -> plan review
#   qq_review_test_quality_section      -> code review
#   qq_review_spec_section <path>...    -> code review, only with --spec
#
# 默认标准之外的几段永远附在审查提示后面，不放进可被 --prompt / 第二个参数整段替换的默认标准里：
# 各技能会传自定义提示（大块活每块的 Focus on / Critical only when；最要命那几类修完后的那一次修复核对，只问修对没有），
# 默认标准里的条目会被一并换掉。
#
# 默认标准里 [Critical] 只认红线（崩溃卡死、丢失或写坏存档等持久化数据、核心功能用不了、和用户定了的做反），
# 与各审查技能里的写法一致：一块只审一轮，红线问题修完靠先红后绿的测试加真跑一遍证明，不再交一轮审查。
#
# 出处检查只管三类（保护、额外加的限制、砍范围），而且只认用户本人的话：
# 「作者自拍」、agent 自己记的决策日志、没引用户原话的旧文档都不算——否则标一句就能过审，等于没管。
# 其余普通规则、数值、技术选择一律不查，免得文档到处是出处标签。三类的定义见 shared/user-decisions.md。

qq_review_code_criteria() {
  cat <<'EOF'
Review the following code changes.

Review criteria:
1. Bugs: Logic errors, off-by-one, null derefs, race conditions
2. Architecture: Dependency violations, coupling issues, layering breaks
3. Performance: O(N^2) in hot paths, unnecessary allocations, missing cleanup
4. Security: Injection, XSS, unsafe deserialization (if applicable)
5. Style: Violations of project coding standards (see below)

Classify each finding by severity: [Critical] [Moderate] [Suggestion]
[Critical] is only for a red line: the change crashes or hangs; loses or corrupts saved or persisted data; stops a core feature from working; or does the opposite of what the user decided. Everything else, however worth fixing, is [Moderate] or [Suggestion].
For each finding, cite the specific file and line range.
For anything you're unsure about, mark it [Uncertain] — do NOT guess.
Be concise. Only output review findings.
EOF
}

qq_review_plan_criteria() {
  cat <<'EOF'
Review the following design document / implementation plan.

Review criteria:
1. Architecture: Is the design clean, well-decoupled, and maintainable?
2. Correctness: Are there logical flaws, contradictions, or missing edge cases?
3. Completeness: Are there missing call sites, migration steps, or integration points?
4. Feasibility: Can this be implemented as described without hidden blockers?

Classify each finding by severity: [Critical] [Moderate] [Suggestion]
[Critical] is only for a red line: built as written, the plan would crash or hang, lose or corrupt saved or persisted data, leave a core feature unusable, or do the opposite of what the user decided. Everything else, however worth fixing, is [Moderate] or [Suggestion]. The provenance check below sets its own severity.
For anything you're unsure about, mark it [Uncertain] — do NOT guess.
Be concise. Only output review findings, nothing else.
EOF
}

qq_review_code_context() {
  cat <<'EOF'
## Project Context

Read the CLAUDE.md file at the project root for coding standards.
Read the AGENTS.md file at the project root for architecture rules (if it exists).

## Unity Best-Practice Checklist (18 rules — check every one)

Anti-Patterns:
1. [High] FindObjectOfType in runtime code — use Registry/Manager (Editor code exempt)
2. [Moderate] Untyped object[] message parameters — use strongly-typed interfaces
3. [High] Accessing shared data in Awake/Start — use lifecycle ready callbacks
4. [High] Caching read-only interface then mutating through it
5. [Moderate] SendMessage/BroadcastMessage — use C# events or interfaces
6. [Notice] Unsolicited UI code changes

Performance:
7. [High] GetComponent in Update/FixedUpdate/LateUpdate — cache in Awake/Start
8. [High] Per-frame heap allocations (new List, string concat, LINQ, closures in Update)
9. [High] Coroutines started without cleanup in OnDisable
10. [Moderate] gameObject.tag == string comparison — use CompareTag()

Runtime Safety:
11. [High] Event subscription without matching unsubscription
12. [Moderate] Missing [RequireComponent] for GetComponent dependencies

Architecture:
13. Circular dependency risk (check using directives)
14. Missing .asmdef references
15. [Moderate] Incorrect namespace conventions
16. [Moderate] Public fields instead of [SerializeField] private

Code Quality:
17. Excessive null checks (project style: minimal, trust contracts)
18. Missing documentation comments on public classes
EOF
}

qq_review_provenance_section() {
  # 三类的定义与 shared/user-decisions.md 一致（test.sh 核对：保护、额外限制逐字相同，砍范围以它为前缀，spec 段带上同一句豁免）：审查进程未必读得到插件目录，所以这里内联一份
  cat <<'EOF'
## Provenance Check (always apply, in addition to the criteria above)

Check only three kinds of items. They are the user's call, never the author's:
- Protection: something exempt from a rule everything else follows (cannot be hit, cannot be destroyed, keeps a minimum, skipped by targeting).
- Added restriction: a rule whose purpose is to stop, or make costlier, a player choice the other rules allow (anti-exploit rules, "to prevent the player from X", e.g. refusing a one-sided trade). Not this kind: how a new thing works (where it can be placed, what it needs, what it connects to), or a gate without which the game crashes or gets stuck. Blocking a choice because the numbers come out wrong is not a gate: fix the numbers.
- Scope cut: delivering less than the user's request: dropping part of it, deferring it out of the plan, or replacing it with a smaller or different version. Putting work into a later milestone of the same plan is not a cut. Compare the document with the user's request quoted at its top; if none is quoted, say so in one line outside the Provenance finding (a missing quote alone is not a finding).

Only the user's words back these: an inline (user: "...") quote, or a citation that quotes them. Open every citation and check that it actually covers this item. Not a source: a decision stretched to a new case, a citation you cannot find, "the author's call", a decision-journal entry without the user's words, an earlier doc that does not quote the user, "the user approved this section", a blanket note such as "unmarked lines are the user's". If the document says the user wrote it, its own text is their words. In an implementation plan, an item taken from the design doc it names is backed only if the design doc backs it.

Report all unbacked items as ONE [Critical] finding that lists them, starting with "Provenance:". Skip items on the document's "Needs the user's decision" list. Do not report ordinary rules, numbers, or technical choices.
EOF
}

qq_review_test_quality_section() {
  cat <<'EOF'
## Test Quality (only when the diff adds or changes tests)

For each new or changed test:
1. Would it fail if the behavior it protects broke? Flag tests that still pass after a plausible bug, e.g. they only assert "no exception", or assert a value the test assigned itself.
2. Where do the expected values come from? An expectation computed with the same formula, code path, or config as the code under test is a tautology, not a check. Hand-calculated literals, worked examples from the design, or real-world data are independent.
3. Where it matters, does it check both directions: the thing happens when it should, and does not when it should not?
4. For values designers will keep tuning, assert relations (greater than, monotonic, conserved) instead of literals; keep the independent literals of point 2 for rules that should not change.

Report problems as [Critical] / [Moderate] / [Suggestion].
EOF
}

qq_review_spec_section() {
  printf '%s\n\n' "## Spec Conformance (report separately from the severity findings)"
  printf '%s\n' "Specs for this change; read them from disk:"
  local p
  for p in "$@"; do
    printf -- '- %s\n' "$p"
  done
  cat <<'EOF'

Compare what the code now does against these specs. If a spec has an Acceptance Checklist, go through it item by item; also check every concrete thing a spec names for change (classes, fields, comments, "must" and "also fix" lines). Report in a section of its own titled "Spec Conformance", with these lists:
1. Missing or partial: the spec requires it, and the code does not do it, or does only part of it.
2. Wrong: implemented, but behaves differently from what the spec says. If the code documents a deliberate deviation with a reason (a comment or commit), say so in the item.
3. Unrequested: protections or added restrictions in the diff that no spec line or user quote asks for (a protection is exempt from a rule everything else follows; an added restriction exists to stop or tax a player choice the other rules allow). Not this kind: how a new thing works (where it can be placed, what it needs, what it connects to), or a gate without which the game crashes or gets stuck. Leave out ordinary rules, numbers, and details the spec leaves open.
4. Needs runtime check: things only the running game can confirm, each with how to check it.

How to judge:
- Not due yet is not missing: when the plan splits the work into Milestones, items in milestones the code has not reached (judge from the plan's ticked steps or progress notes) and items under "Not in this plan" go in one line ("N items not due yet"). When you cannot tell, list the item as Missing.
- Before listing something as Missing, check whether it already exists elsewhere in the codebase; the diff may cover only part of the feature. Where a spec says to keep existing behavior, follow that code path one step before calling it missing.
- Every finding above that breaks a spec line is listed here too.
- For every item in lists 1 and 2, cite the spec file and heading, and quote the line.
- Tag every item [Spec] instead of a severity.
EOF
}
