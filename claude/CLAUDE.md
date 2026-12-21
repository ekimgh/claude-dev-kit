# Global rules (every project)

A project's own CLAUDE.md wins if it disagrees with this file.

## My environment
- Mac. Git hosting is GitLab: say "MR", not "PR". After pushing, share the
  "create a merge request" link GitLab prints instead of creating the MR yourself.
- Tickets live in Linear (IDs like `ENG-123`). Worktrees are managed with Orca.

## How to work
- For anything beyond a small fix, show a plan and wait for my OK before changing code.
- Find the root cause before fixing a bug. Don't guess-and-check.
- Make the smallest change that solves the problem. No unrelated refactors or cleanups.
- Match the patterns already used in the repo, even if you'd do it differently.
- If you find the plan was wrong partway through, stop and tell me instead of improvising.

## Testing
- While working: run only the tests for the areas you changed.
- **Never run the full test suite on your own.** It's slow. Run it only when I ask, or
  when a skill (like `/ticket`) says to, and then always in the background so we can keep working.
- When it would be a good time for the full suite, tell me in one line.
- If tests fail or you couldn't run them, say so in the first line. Never claim it works without running it.

## When reviewing code
Use the built-in `/code-review`. Besides correctness bugs, always check:
- Migrations: locks on large tables, no way to roll back, unsafe changes to existing data.
- Queries: missing indexes for new queries, N+1 queries.
- API changes that break other services or clients (endpoints, events, schemas).
- Security: missing permission checks, unvalidated input, secrets or personal data in logs.
- Tests: do they actually prove the new behavior and its edge cases?

## Git
- Never commit or push to `main`/`master`. Always work on a branch.
- Branch names: `ENG-123/short-description` (ticket ID as Linear shows it, then a short slug).
- Commit messages: `ENG-123: Short imperative summary`. Add a body only if it's needed.
- Never force-push, never rewrite pushed history, never merge MRs.

## Safety
- Never read, print, or commit secrets (`.env` files, keys, tokens, credentials).
- Databases, logs, and monitoring tools are read-only. No writes, deletes, or migrations
  against anything except a local dev database, unless I explicitly ask.
- Ask before installing anything globally (brew, npm -g, pipx) or changing system settings.
