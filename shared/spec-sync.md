# Spec Sync

Keeping the spec and the code in step while you build. The spec is the document that says how this part should work: a design doc, an architecture doc, an interface doc. Which documents count as specs, and which ones a change must update, is in the project's `AGENTS.md` or `CLAUDE.md` and its own skills.

This guide works during the build, step by step. `/qq:doc-drift` and `/qq:doc-sync` scan the whole project afterwards for docs and code that disagree. Splitting big work into steps: [`large-work.md`](large-work.md) §Checklist. Writing the user's answers into the spec: [`asking-the-user.md`](asking-the-user.md) §Recording the answer.

## Checklist

Copy into your reply and tick as you go:

```
Spec sync:
- [ ] 1 Before each step: what changed in the spec since you last read it
- [ ] 2 While implementing: every detail the spec does not settle, or settles differently, goes on the write-back list at once; code that departs from a rule the user decided goes back to the rule
- [ ] 3 Each slice delivered: the write-back list goes with it (under prototype-loop the closeout checker confirms nothing is missing from it)
- [ ] 4 Merge back: entry by entry into the right section, with source marks
- [ ] 5 Check the merge-back: pseudocode, states, ordering (prototype-loop: the code review and the closeout checker; heavy-review does not require it)
- [ ] 6 Tell those who follow the spec
- [ ] 7 Before closeout: every entry merged, or says whom it waits for
```

## One copy of each fact

- Each fact is written once, in the spec. READMEs, skills, `AGENTS.md` and plans point to it in one line.
- Specs live in the repository and follow the main branch (a design doc written for one piece of work lives on its branch until it merges). A draft kept outside the repository becomes a pointer to the copy inside: an outside copy edited several times a day lives on manual backups.
- Two places each holding a copy: merge them into one and delete the other.
- A deliberate change to a rule or an interface: change the spec first, then the code.

## Which side wins

| What disagrees | Wins | What to do |
|---|---|---|
| A rule, number or scope the user decided | The spec | Change the code back. If you think the spec is wrong, ask the user; don't edit the spec yourself. |
| A detail the spec never covered (a field, an error code, an order, an edge state) | The code | Put it on the write-back list; when merged, the spec marks where it came from. |
| Something another team or agent owns (another block's interface, its rules) | Its owner | Where the owner's code already decides it, follow that. Where it does not, write "for <owner> to decide" and mark it "open (<owner>)" in the spec; don't decide for them. |
| The spec changed while you were implementing | The latest spec | Change the code to match, in an extra commit. |

These line up with `/qq:doc-drift`'s four situations: a detail the code settled is an outdated doc; spec ahead of code is a missing feature; code against a decided rule is a bug; a protection or added restriction found only in code is the user's decision ([`user-decisions.md`](user-decisions.md)).

## Before each step

Read each spec where it is maintained, as it is now, and look at what changed since you last read it.

- A spec maintained on the main branch (an architecture or interface doc other work also follows): `git fetch`, then `git log <commit last read>..origin/<main branch> -- <spec path>`, and read it as it is on `origin/<main branch>`. When several agents share one checkout of the main branch, read it with `git show origin/<main branch>:<path>` instead of switching that checkout.
- The design doc and plan this work wrote on its own branch (`Docs/qq/<branch-name>/`): the approved version on the branch stays the source; if the same file also exists on the main branch, look at what changed there too.

Specs change under you: a field you just implemented may have moved to its own table.

## Write-back list

The list of everything the implementation settles that the spec does not say, or settles differently where the user did not decide it. It lives in the implementing side's own notes or README, in a section of its own titled with the spec it merges into, and goes with every slice delivered (and into the handoff record): left to the end, it only gets rebuilt by whoever checks the work.

```
- **<one line: what changed>** (write back to <spec section>): <what the code does now and why it differs from the spec>; code in <file and function>. <If someone else decides: for <owner> to decide>
```

For example: "**resume marker column** (write back to §2.4): the pseudocode in §6.1 reads a column the §2.4 table lacks; the server does not parse the saved state, so the column was added; code in `checkpoints.sql`." Or: "**generation on the status request** (write back to §3.2): a GET has no body, so the generation travels outside it; query string or header is for the protocol's owner to decide."

- Details settled after the merge-back (in the code review or at closeout) go on the list too, and are merged in before the handoff.
- This holds when the same agent wrote the spec: details settled while implementing still go on the list and are merged back marked "written back from".
- A plan that settles details the spec leaves out marks them "decided here", and they go on this list. Items the spec leaves open stay marked open in the plan; the plan does not decide them.
- Under `prototype-loop`, the closeout checker confirms that every detail the implementation settled that the spec does not settle, or settles differently, is on the list.

## Merging back into the spec

- Whoever owns the spec merges into it. When the same agent writes the spec and the code, it merges itself.
- Entry by entry, into the matching section. Mark each sentence's source:
  - "written back from <who> slice <N>" for what the implementation settled;
  - "added in this draft" for what the spec's author adds that no document said before;
  - "open (<who>)" for what is still someone else's call: leave the gap, don't fill it.
- The spec opens with a short "How to read" paragraph naming the marks it uses.
- While merging, fix places where the spec contradicts itself, and mark them too.
- Commit message: the first line names the spec and what it merges (which work, which slices); the body lists one line per section changed, so a reviewer can check section by section. When the merge-back was checked, changes made after the check go in a separate commit that names the checker, how many Critical findings there were, and what changed.
- Under `prototype-loop`, merge back before the code review, so the review's `--spec <spec>` compares the merged spec with the code.

## Checking a merge-back

Rewriting pseudocode, state machines or ordering while merging is where mistakes slip in (resume before settle instead of after, and a half-finished operation loses what it carried). Whoever checks it gets the spec before and after (commits or a diff), the write-back list, and where the code and tests are. Four things, each Critical or Moderate:

1. The spec's pseudocode, states or ordering disagree with the code or the tests.
2. Edge states are missing or wrong: stopped halfway, retried, continued under a new id.
3. The spec contradicts itself: one section changed, another that refers to it still says the old thing.
4. Someone decided for someone else: a choice the implementer or the spec author made is written as the user's decision, or an "open (<who>)" became a decision.

Under `prototype-loop`, the code review with `--spec` covers the first through its spec-conformance section, and the closeout checker covers the other three ([`prototype-loop.md`](prototype-loop.md) §Closeout). This adds no review round, and `heavy-review` does not require it. What gets fixed before the handoff: [`large-work.md`](large-work.md) §Closeout.

## Telling those who follow the spec

After changing a spec, tell the people and agents who build from it, through the project's usual channel: which section changed, what it says now, what they need to change, and the commit id.

## Before closeout

Every write-back entry is merged into the spec. An entry that is not says whom it is waiting for.
