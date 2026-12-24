---
name: ticket
description: Work a Linear ticket end to end. Use for "/ticket ENG-123", "/ticket" with a linear.app URL, or "work on ENG-123". Shows a brief and a plain-language plan, waits for accept/reject, then implements, tests, reviews twice, runs the full suite in the background, commits, pushes and returns the GitLab merge request link.
argument-hint: <Linear ticket ID or URL>
---

# /ticket

Input: a Linear ticket ID (`ENG-123`) or URL. If it's a URL, take the ID from it.
If no ticket was given, ask for one.

There is exactly **one stop**: plan approval. After the user accepts, run to the end
without asking anything, unless you're blocked (see "When blocked").

---

## Step 1: Read the ticket
Use the Linear connector to fetch the title, description, comments, labels, and
attachments. Then explore the code it touches so the plan is grounded in reality.

If the Linear connector isn't available, say so in one line and ask the user to paste
the ticket text.

If the ticket is too vague to plan (no clear expected behavior), show the brief, then
list up to 3 questions instead of a plan.

## Step 2: Brief + plan, then STOP
Show exactly this, in this order. The brief always comes first so it isn't buried.

```
ENG-123 · <ticket title>

Description: <1–2 sentence summary of the ticket in your own words>

Example: <one plain sentence describing a real situation where the problem
happens, or what the new feature lets someone do>

Plan
<2–4 short paragraphs in plain language. What will change for users and why.
Someone in product should be able to follow it.>

Data changes
• <new tables, columns, schema or API changes, data migrations>
• <what happens to existing data>
(or "Data changes: none")

How we'll know it works
<1–2 sentences describing the result in user terms>

Branch: <ENG-123/short-slug>  (current: <current branch>, will be renamed)
  ← show the "current/renamed" part only when the current branch doesn't match

Accept / reject?
```

Rules for the plan:
- **No file names, code, function names, or links.** Keep technical detail to yourself.
- **Examples are plain sentences.** "If a user logs out and hits the back button,
  they're still logged in." Never arrows or shorthand.
- **Always include Data changes**, even if it's "none". Call out anything that changes
  an API other services use.
- Mention anything risky or uncertain in one sentence at the end of the Plan section.

If the user **rejects** or asks for changes: ask what to change (one question if it's
unclear), update the plan, show the whole brief + plan again, and wait again.

## Step 3: After "accept", run it all

Give a one-line progress update at each numbered step. Nothing more.

1. **Branch.** The branch name **must** be exactly `ENG-123/short-slug` (ID exactly as
   Linear shows it, uppercase, then `/`, then a 2–5 word lowercase hyphenated slug).
   GitLab hooks trigger on this format, so never push any other name.
   Make sure the working tree is clean (if not, you're blocked). Update the default
   branch from origin.
   - Not on a ticket branch yet: create the approved name from the default branch.
   - Already in a worktree/branch for this ticket (e.g. Orca created one): reuse it
     only if its name matches the format exactly. If it doesn't (e.g.
     `erickim/core-45-...`), rename it locally with `git branch -m <approved name>`
     before any commit or push. The plan's `Branch:` line must already have shown
     this rename, so the user approved it.
2. **Implement** the plan. If you find the plan is wrong, you're blocked: don't improvise.
3. **Test the changed areas only.** Add or update tests for the new behavior. Run only
   the tests related to what you changed. Fix failures. Up to 3 attempts per failure.
4. **Review round 1.** Run the built-in `/code-review` at **high** on the branch's changes (report
   only; don't let it apply fixes, you decide what to fix below). Never skip it, docs-only
   changes included: a review comment found after the push costs a whole extra round.
   - Sort each finding using the **triage rules** below, show the result in this
     format, then fix everything marked Issue or Quick fix:
     ```
     Review 1: 2 issues, 1 quick fix, 1 skipped

     Issue: <one plain sentence: what's wrong>
     Example: <one plain sentence: a real situation where it goes wrong>

     Quick fix: <one line: the small improvement>

     Skipped: <one line, and why>
     ```
   - Re-run the related tests.

   **Triage rules** (also used by `/resolve-mr`)
   - **Issue → fix.** It's actually wrong: a bug, data risk, security problem,
     breaking change, or missing test for new behavior.
   - **Quick fix → fix.** Not wrong, but a clear improvement that's small, low risk,
     and stays within the files this change already touches. A clearer name, a
     missing edge-case test, a confusing comment, a duplicated line. Wording and
     clarity suggestions go in **one batch, once per MR**. After that batch, skip them.
   - **Skip → don't fix.** Only when one of these is true, and say which:
     the suggestion is incorrect (you checked the code); it goes against how the rest
     of the repo does things; it's outside this ticket's scope; or it's a bigger
     change (new abstraction, refactor across files) with little benefit.
5. **Review round 2.** Same as round 1 on the updated diff. If nothing real is found,
   say `Review 2: no issues`.
6. **Commit.** `ENG-123: <short imperative summary>`. One commit is fine; split only if
   there are clearly separate changes.
7. **Full test suite, in the background.** Start the project's full test command as a
   background command so the user can keep working, and say:
   `Full suite running in the background (~<estimate if you know it>).`
   While it runs, check its output every few minutes (a Monitor or scheduled check, not a
   long sleep). If it's stuck (no new output, or the same error repeating, like a lost
   database connection) or failures keep piling up, stop it and treat it as blocked. Don't
   wait for it to end on its own.
   When it finishes:
   - **Passes** → continue to step 8.
   - **Fails because of this change** → fix it, then re-run **only the failed tests**,
     using the test file where each one failed (not the whole suite). Once those pass,
     commit the fix and continue to step 8. Don't re-run the full suite; the GitLab
     pipeline runs it again after the push.
   - **Fails on things unrelated to this change** (they also fail on the default
     branch) → you're blocked. Don't push.
8. **Push.** `git push -u origin <branch>`. GitLab prints a "create a merge request"
   link in the push output. Copy that link exactly as printed. Don't run `glab`, and
   never merge anything.

## Step 4: Final summary
A lot scrolls by while this runs, so the last message repeats only what the user
needs to **know or act on**, so they don't have to scroll up. Don't list everything
that was fixed; a count is enough.

```
Done: ENG-123 · <ticket title>
Create MR: <link from the push output>
Tests: related and full suite pass  (or: <n> full-suite failures from this change, fixed)
Reviews: <n> things fixed

Skipped
- <one line>. Reason: <why>

Needs your attention
- <deviations from the plan, risks, things noticed but left alone,
  or something you must do, e.g. run a migration on staging>
```
Leave out "Skipped" and "Needs your attention" if they're empty.

End with this one line, then wait:
```
Watch the MR for review comments? (y/n) I'll start once you've created it.
```
On yes, run `/watch-mr` (it waits for the MR to exist). On no, stop.

## When blocked
Stop and show:
```
Blocked at <step name>: <one plain sentence on what's wrong>
Example: <one plain sentence, if it helps>
Options: <1–2 ways forward, with the one you'd pick first>
```
Never push while blocked. Leave the branch and commits in place so work isn't lost.
