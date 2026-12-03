# Choice pages

Pages where the user picks between things they can see: art approaches, lighting and shadows, texture, pixel density, animation, size, the result of combining two things. The user judges by looking; the text only annotates the images. Recording, encoding, contact sheets and the review page are the steps of [`../SKILL.md`](../SKILL.md). How to word the question, the recommendation and the record of the answer: [`shared/asking-the-user.md`](../../../shared/asking-the-user.md).

## Checklist

Copy into your working notes (the reply to the user carries the page and its question) and tick as you go:

```
Choice page:
- [ ] 1 One question per page: compare one thing
- [ ] 2 Everything else equal: list what stays the same and what alone changes; same scene, same size, settled effects on
- [ ] 3 Material: video for anything that moves; the main image from the player's view
- [ ] 4 Page layout: make and mark the images before writing; on the page, the same / changed / not the same table on top, then question → images → options; inputs listed; what the text names is marked on the image
- [ ] 5 Self-check: contact sheets and a screenshot of the page read; the must-pass list gone through
- [ ] 6 Send one page, one link, one question at a time; a new version is re-issued under a new name
```

## One question per page

A question compares one thing: one light, one way of drawing, one body part. When several comparisons are ready at once, still one page each, named after its question, sent one after another; never piled into one page or one message (a page that lists several open questions links each choice page: [`shared/asking-the-user.md`](../../../shared/asking-the-user.md) §One question at a time).

## Everything else equal

Otherwise the user cannot compare.

- Before making anything, list what must stay the same and the one thing that changes. A variant that cannot be made the same goes in another group, or is marked in red with the reason.
- Every effect already decided is on, in every variant; only the thing under comparison changes.
- The same scene: the same objects, placed the same way, through the same camera (start state, seed and post effects locked, and variants that differ visibly, as in [`../SKILL.md`](../SKILL.md) §1).
- Size, proportions and pixel scale follow the reference version (the first version, or the approved one). Don't pick a size yourself and scale up: enlarging adds no detail, it only blurs and smooths.
- Comparing pixel density or grain: the subject is the same size on screen, in the same window at the same zoom step. Don't line variants up by internal conversions (units per pixel, zoom factors).
- All variants of one question come from the same machine at the same window size: a high-DPI screen doubles the image size and every side-by-side crop is off.
- Frame rate or cost numbers: same machine, same session, alternating A B B A. Numbers measured one variant after the other don't count.

## Material

- Anything that moves (light, shadow, water, motion) is a video; stills only supplement it ([`../SKILL.md`](../SKILL.md) §1 Medium).
- The main image is what the player normally sees: the opening camera, the default zoom, the whole frame unstretched, the part to judge facing the camera and not covered ([`../SKILL.md`](../SKILL.md) §1 Camera).
- Variants that don't fit on one screen: record each on its own and show them side by side at original size; never shrink them into one frame.
- To judge grain, add enlarged crops: the same crop box for every variant, lossless PNG, enlarged 4 to 8 times, side by side (video compression smears single pixels). Label them "enlarged N×"; they never replace the main image.

## Page layout

Put the images together and mark them first, then write.

- At the top, a small table: what is the same / what alone changes / what could not be made the same, in quantities the user can see (how tall the subject is on screen, which effects are on), not implementation parameters.
- The question: one sentence → one row of images (the recommended one tagged) → one line per option → the recommendation in one line → how to answer (one letter). Background and the reasons for the recommendation follow [`shared/asking-the-user.md`](../../../shared/asking-the-user.md) §Writing the question, cut to one screen.
- Examples show their inputs: for a combination, the parents, "parent A + parent B → child 1 / child 2", each image saying which it is and in what share. Before and after: before comes first.
- Whatever the text points at is circled or boxed on the image, with a one- or two-word label. Terms are labelled on the image too. Internal codes and parameter names stay off the page: "75% parent A", not the field that stores it.

## Self-check

- Videos: read their contact sheets ([`../SKILL.md`](../SKILL.md) §6). Is it the moment under comparison, and is the part to judge in view?
- Take a screenshot of the page and look at it: are the images there, do the marks and the text agree?
- Must-pass: the table on top; variants that could not be made the same are marked; inputs listed; what the text names is marked on the image; little text; settled effects all on; video for whatever moves.

## Re-issuing a page

A new version gets a new file name and a new page; check that old and new really differ before sending. A reader who opens the same file name may get the cached old one.
