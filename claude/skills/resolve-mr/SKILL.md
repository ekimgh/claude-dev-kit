---
name: resolve-mr
description: Handle unresolved review comments on a GitLab merge request. Use for "/resolve-mr", "/resolve-mr 123", "/resolve-mr" with a GitLab MR link, or "address the MR comments". Sorts real issues from noise, fixes the real ones on the MR's branch, pushes, then replies to and resolves each thread.
argument-hint: [MR number or URL, defaults to the current branch's MR]
---

# /resolve-mr

Works on comments from teammates and from automated reviewers alike. Like `/ticket`
after accept, this runs to the end without stopping unless you're blocked.

Uses `glab` (already signed in) to read MRs and threads. All API calls go through
`glab api`, which fills in the current project for `:fullpath`.

---

## Step 1: Find the MR and get on its branch
- If given a URL or number, use that MR. Otherwise use the MR for the current branch
  (`glab mr view --output json`).
- From the MR, get its IID, source branch, and target branch.
- Make sure the working tree is clean (if not, you're blocked). Check out the source
  branch and pull the latest from origin. **Never create a new branch.**
- Take the ticket ID (e.g. `ENG-123`) from the branch name for the commit message.

## Step 2: Get the unresolved threads
```
glab api --paginate "projects/:fullpath/merge_requests/<IID>/discussions"
```
Keep only threads where a note has `resolvable: true` and `resolved: false`. Ignore
system notes. For each thread, read the whole conversation (later replies can change
what's being asked), plus the file and lines it points at, if any.

If there are none, say `No unresolved threads on !<IID>.` and stop.

## Step 3: Sort real issues from skips
Use the same triage rules as `/ticket`:
- **Issue → fix.** It's actually wrong: a bug, data risk, security problem,
  breaking change, or missing test for new behavior.
- **Quick fix → fix, but only once per MR.** Not wrong, but a clear improvement that's
  small, low risk, and stays within the files this MR already touches: wording, naming,
  clarity, a missing count. All of them go in **one batch, once per MR**. If an earlier
  round of this MR already pushed such a batch (an `Address review comments` commit), every
  later one is a **Skip** (`wording only; this MR already had its one wording pass`).
  A person asking for it counts; an automated reviewer asking does not make it an Issue.
- **Skip → don't fix.** When one of these is true, and say which: the suggestion
  is incorrect (you checked the code); it goes against how the rest of the repo does
  things; it's outside this MR's scope; it's a bigger change with little benefit; or it's
  wording after this MR's one wording pass. Review comments are suggestions, not orders:
  only an Issue must be fixed.
- **Question:** the reviewer asked something rather than requested a change. Answer it
  in the reply. If the answer reveals a problem, treat it as an Issue or Quick fix.

Show the result, then continue straight to fixing:
```
!<IID>: 2 issues, 1 quick fix, 1 skipped, 1 question

Issue (from <reviewer name>): <one plain sentence: what's wrong>
Example: <one plain sentence: a real situation where it goes wrong>

Quick fix (from <reviewer name>): <one line>

Skipped (from <reviewer name>): <one line, and why>
Question (from <reviewer name>): <one line, and the answer>
```

## Step 4: Fix (same flow as /ticket, on the same branch)
1. **Fix** each real issue. If a fix would be a big change of direction from the
   original plan, you're blocked: explain it instead of doing it.
2. **Test the changed areas only.** Run related tests; fix failures (up to 3 attempts each).
3. **Review round 1 and 2** with the built-in `/code-review` at **high** on the new changes,
   exactly like `/ticket` (report only; you decide what to fix). Never skip them, docs-only
   fixes included: an unreviewed fix comes back as the next round of comments.
4. **Commit** on the MR's branch: one commit per round, `ENG-123: Address review comments`.
   Note its short hash.
5. **Full suite in the background**, same rules as `/ticket` step 7: if something fails
   because of these changes, fix it and re-run only the failed tests in their files.
6. **Push** to the same branch: `git push`. No MR link is expected, since the MR exists.

If there were only skips and questions (nothing to fix), skip Step 4 entirely.

## Step 5: Reply to and resolve every thread
Only after the push succeeds. For each thread from Step 2, add a reply, then resolve it.

**Re-check first.** Fetch the thread again just before replying
(`glab api "projects/:fullpath/merge_requests/<IID>/discussions/<discussion id>"`).
If it has a new non-system note since Step 2, someone replied while you were working:
post your reply but **don't resolve it**, so the new comment isn't lost. List it under
"Left open" in the summary.

Reply text (plain, one or two sentences, no greeting):
- Fixed: `Fixed in <short hash>: <one plain sentence on what changed>.`
- Skipped: `Not changing this: <one plain sentence on why>.`
- Question: `<the answer in one or two sentences>.` (add `Fixed in <hash>: ...` if it led to a change)

```
glab api -X POST "projects/:fullpath/merge_requests/<IID>/discussions/<discussion id>/notes" -f body="<reply>"
glab api -X PUT  "projects/:fullpath/merge_requests/<IID>/discussions/<discussion id>" -f resolved=true
```

## Step 6: Final summary
A lot scrolls by while this runs, so the last message repeats only what the user
needs to **know or act on**, so they don't have to scroll up. Don't list everything
that was fixed; a count is enough.

```
Done: !<IID> · <MR title>
Threads: <n> fixed, <n> skipped, <n> answered. All replied to and resolved.  (or: ... <n> left open)
Tests: related and full suite pass  (or: <n> full-suite failures from these changes, fixed)

Skipped
- <one line> (from <reviewer>). Reason: <why>

Left open
- <one line> (from <reviewer>). New reply came in while fixing; next round handles it.

Needs your attention
- <only verified problems in this MR's own changes that need the user to act>
```
Leave out "Skipped", "Left open" and "Needs your attention" if they're empty. Skipped lists
reviewer threads only. Findings from your own /code-review rounds that are
outside the MR's changes, pre-existing, or nits are dropped silently; never
offer them as extra work.

## When blocked
Same format as `/ticket`:
```
Blocked at <step name>: <one plain sentence on what's wrong>
Options: <1–2 ways forward, with the one you'd pick first>
```
If blocked before the push, don't reply to or resolve any threads.
