# Asking the User

How to put a question to the user and record the answer: rules, numbers, scope, trade-offs the user has to decide. Which items are the user's call, and what counts as the user's words, is in [`user-decisions.md`](user-decisions.md); a project's own instructions may hand the user more. `/qq:design` asks its questions this way. A choice the user makes by looking at variants: [`skills/record/reference/choice-pages.md`](../skills/record/reference/choice-pages.md).

## Checklist

Copy into your working notes (not into the message that carries the question, which stays one screen) and tick as you go:

```
Asking the user:
- [ ] 1 Check what was already said
- [ ] 2 Decide whether to ask at all
- [ ] 3 Write it as one question
- [ ] 4 Ask only this one; keep working on what is settled
- [ ] 5 Record the answer
- [ ] 6 Update the spec; tell those who build from it
- [ ] 7 Check which questions the user's new words reopen
```

## Check what was already said

- Before asking, look through the question log for this area, the design doc or spec, summary pages already shown to the user, the spec of the neighbouring work, design docs on branches not merged yet, and the decision journal (`"${CLAUDE_PLUGIN_ROOT}/bin/qq-decisions.py" summary --project .`). Found it: follow it and cite where.
- The user pointed at a reference ("do it the way X does"): answer from the reference first; ask only what it cannot answer.
- Ask only when nothing answers it, and say in one line where you looked.
- Before saying "this is still open" or raising a parked question again, search for the latest record on it, unmerged branches and other sessions included: users often answer in another conversation.
- The user replies "I already answered that": don't argue. Take this answer and record it.

## Whether to ask

Don't ask about:

- an implementation detail, or a setting in a tool or package: note it as configurable with a default, and leave it to whoever builds that part;
- what follows from a principle or framework the user already gave: derive it, and name the principle (never a protection, an added restriction or a scope cut: those need the user's words, [`user-decisions.md`](user-decisions.md));
- what lies outside the scope the user drew: put it on the list for later and name it in one line at closeout;
- a question you cannot trace back to a requirement: step back a level and clear up the requirement first. An answer of "not sure" is the same signal.

## Writing the question

One question, about one thing, in this order, cut until it fits on one screen:

1. One line: what this work is doing, and what the last question settled.
2. What this question is and why it has to be decided now. If it comes from an item on the user's own list, quote that item and say where it came from.
3. Two or three options, each with an example: a small table (options × two or three key numbers, one number per cell), sample numbers, what the player sees. Write concrete situations, walking through one real case or one moment of play; don't ask the user to choose between category names you invented.
4. One recommendation, with two or three reasons.
5. How to answer: "reply A or B", "say OK to take the recommendation".

Detailed numbers, simulations and sources go into working notes; one line at the end says where.

Plain words:

- Explain every term, code name or internal label in one sentence at its first use; don't send the user off to read another file.
- Give background until the user can answer, then stop. Mechanisms, data and sources wait until the user asks.
- State a rule first as three or four sentences a player could remember; cut anything past four. Root causes and case tables go into the notes.
- Use only what exists in the product and what the user has said, and know the source of each mechanism: in the product, said by the user, or new. Explain a new one at its first mention and why it is needed. Something the code has that the user never approved is "the code has X; you haven't decided on it", not settled; something only a document says is "the doc says X", not "you decided X".

## Numbers

- Probabilities and distributions: run a simulation and give its numbers, labelled as an example.
- Before asking with a conclusion a model or simulation produced, check that the model's numbers match the spec, that you have read the code computing it and recomputed one case by hand, and that the conclusion matches the research it rests on. Compare value on the same thing before and after. Keep the model's own assumptions apart from numbers already agreed.
- Money and revenue: first the denominator (per 10,000 installs, first year) and where the paying rate comes from, then "which of these ship → lowest / middle / highest".

## The recommendation

- No exploit in the reasons: a loophole written up as a benefit teaches players how to farm it.
- Add no restriction the user did not ask for (an added restriction, as [`user-decisions.md`](user-decisions.md) defines it), and don't overstate.
- The user's taste is not a reason. An option the user said they dislike still goes on the table when it fits.
- Details this work filled in: check them against common sense first. Drop what contradicts it or has no reason you can state, instead of asking the user to keep it.

## Before sending

- Could someone who has not read the plan or the notes answer from this question alone?
- Are the "you said" quotes only the ones that favour the recommendation? Is any option brushed past without numbers?

## One question at a time

- One question per message (`/qq:design` step 4). Others wait in your log; don't send a table of everything open.
- Keep any order you agreed on ("I'll ask about the next part when the review is back"). When the user cuts in with something else, answer it and wait.
- After sending, don't idle: prepare the next question's material and build what is already settled ([`user-decisions.md`](user-decisions.md) §When there are no user's words).

Two exceptions:

- **The user asks for everything pending at once:** one list, one link or section per item. Details you filled in for the user are numbered: followed unless the user objects by number. A reply of "all OK" accepts them. Items that need a real decision (protections, added restrictions and scope cuts among them) are still asked one at a time.
- **Three or more unrelated questions, already asked, still open:** one page. Each item says what it is, why it needs the user, what each option leads to, the recommendation, and what the user has to do; most urgent first. Reply with the link and how many are on it, not a summary list under every message. When questions change, update the same page.

## Recording the answer

The rules on quotes are in [`user-decisions.md`](user-decisions.md) §What counts as the user's words. In addition:

- Every quote carries its date and where it was said, next to the inline `(user: "<their exact words>")`.
- A short reply ("A", "OK") is recorded together with the question it answers; otherwise nobody can tell what was agreed.
- A hedged answer ("maybe around twenty, I guess") is a leaning, not a decision: record it as such and ask again when it matters; never turn it into a hard rule. If the spec has to carry it before the user confirms, write it as a leaning with the quote and keep the item open (`open (user)`, on the "Needs the user's decision" list). If the user says they never said something, show them the original from the record.
- An answer with two acceptable options, or with a question in it: write which one was taken and which sentence this work added.
- Keep apart what the user said (with the quote's source) and what this work added. "Decided" covers only what the user's words cover; proposals are marked "proposed, not approved".
- Once decided, write it into the spec ([`spec-sync.md`](spec-sync.md) §One copy of each fact) and tell those who build from it.
- Passing a decision on: carry the user's words, and only the item the user named; don't stretch it to other items.

## When new words reopen a question

When the user brings up a new idea midway, work out which questions already asked or decided it changes, fix them, and ask again starting from the most affected one, instead of waiting for an answer to the old question as written.

## Before closeout

What to look for in the question log and the spec before closeout:

- decided items whose text was never updated ("pending", "to be decided"), and places that contradict each other;
- quotes that are not the user's exact words, and "the user decided" backed only by a document;
- recommendations that teach an exploit or add a restriction the user did not ask for.

Fix what turns up before handing over (how: [`large-work.md`](large-work.md) §Closeout). Under `prototype-loop`, for work above the trivially-small line ([`large-work.md`](large-work.md) §When to use), the closeout checker does the going-through when the work has a question log ([`prototype-loop.md`](prototype-loop.md) §Closeout) and reports; the main agent fixes. `heavy-review` does not require it.

## The question log

A log per area, next to the design doc (`Docs/qq/<branch-name>/<feature-name>_questions.md` unless the project keeps them elsewhere). At the top, a question list (number, what is asked, status), updated as each question is decided. One section per question:

```markdown
## Question N (<date>): <what is asked>

Page: <link, if there was one>
- Why ask:
- Options and recommendation: one or two lines each, with the key numbers
- Added by this work:
- Back and forth: the user's words and our replies, kept apart
- **Decided:** "<the user's words>" → written into <spec section>
```

Each decision also goes into the decision journal: `"${CLAUDE_PLUGIN_ROOT}/bin/qq-decisions.py" add --project . --phase <the phase you are in> --key "<question>" --value "<choice>" --reason "user: <their words>"`.
