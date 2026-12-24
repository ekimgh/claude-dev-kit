---
name: watch-mr
description: Watch one GitLab merge request and handle review comments automatically. Use for "/watch-mr", "/watch-mr 123", "/watch-mr" with a GitLab MR link, or "watch the MR". Checks every 10 minutes, runs /resolve-mr when new unresolved threads appear, and when the MR is merged asks before deleting the Orca worktree.
argument-hint: [MR number or URL, defaults to the current branch's MR]
---

# /watch-mr

Watches **one** MR from the session in that MR's worktree. Closing the session stops
the watch; run `/watch-mr` again to restart it.

The watcher is `watch.sh` in this skill's folder. It costs no tokens while it waits.
It checks the MR every 10 minutes and exits with one line when something needs you:

| Line | Meaning |
|---|---|
| `THREADS <n>` | n unresolved threads, and the newest comment is 5+ minutes old (reviewers have stopped typing) |
| `MERGED` / `CLOSED` | the MR is done |
| `REARM` | it hit its ~2h run limit with nothing to report |
| `ERROR <msg>` | glab failed 3 checks in a row |

---

## Step 1: Find the MR
- If given a URL or number, use that MR. Otherwise use the MR for the current branch
  (`glab mr view --output json`).
- **No MR for this branch yet** (e.g. right after `/ticket` pushed): don't fail. Run a
  background `until` loop that checks `glab mr view --output json` every 2 minutes and
  exits once the MR exists (give up after 2 hours and say so). Then continue.
- Note the IID and the worktree path (`git rev-parse --show-toplevel`).
- Say: `Watching !<IID>. Checking every 10 minutes.`

## Step 2: Start the watcher
Run from the repo, as a **background** Bash command with `timeout: 7200000`:
```
~/.claude/skills/watch-mr/watch.sh <IID> 600
```
Then stop and wait for it to finish. Don't poll it or sleep.

## Step 3: When it finishes, act on its line
- **`THREADS <n>`** → count the rounds of this watch. **On the 3rd round, don't run
  `/resolve-mr`.** Stop and tell the user it is looping, in one block: how many rounds and
  threads so far, what kind of comments keep coming (and whether they are about the MR's
  own changes or older text), and what you'd do instead (usually: decline the rest as
  Skip without pushing). Wait for their answer. Otherwise, run `/resolve-mr <IID>` fully. Then:
  - Finished normally → go back to Step 2. Threads left open because someone
    replied mid-round are picked up by the next check.
  - **Blocked** → don't restart the watcher (the same threads would wake it right
    away). Show the blocked message and add: `Watch paused. Run /watch-mr once this is sorted.`
- **`REARM`** → go back to Step 2 silently.
- **`ERROR <msg>`** → stop. Say `Watch stopped: <msg>.` in one line.
- **`CLOSED`** → stop. Say `!<IID> was closed without merging. Stopped watching; worktree left as is.`
- **`MERGED`** → Step 4.

## Step 4: Merged: offer to delete the worktree
Check, from the worktree:
1. **It's an Orca worktree and not the main checkout:** `orca worktree show --worktree
   path:<path> --json`, and `isMainWorktree` is false.
2. **No child worktrees:** `childWorktreeIds` is empty.
3. **Nothing uncommitted:** `git status --porcelain` is empty.
4. **Nothing unpushed:** `git merge-base --is-ancestor HEAD <MR's sha>`, using `sha`
   from `glab mr view <IID> --output json` (works even if GitLab deleted the branch).

If any check fails, don't offer. Say what's blocking, e.g.
`!<IID> merged, but the worktree has 2 uncommitted files and a child worktree (ENG-130). Not offering to delete.`

If all pass, **always ask and wait for a yes**. Never delete without one:
```
!<IID> merged · <MR title>
Worktree is clear (no children, nothing uncommitted or unpushed).
Delete it? (y/n)
```
- **No** → `Keeping the worktree. Stopped watching.`
- **Yes** → this ends the session, so print the final line first:
  `Deleting worktree for !<IID>. This session will close.` Then run:
  ```
  orca worktree rm --worktree path:<path> --delete-branch --json
  ```
  `--delete-branch` only removes the local branch when Orca proves it's merged.
  If the command refuses (it returns an error instead of `removing: true`), show
  the error in one line and leave everything in place. Never retry with `--force`.
