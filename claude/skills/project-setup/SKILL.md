---
name: project-setup
description: Get a project running locally. Use for "/project-setup", "set this up", "get the tests running", "install dependencies", or right after /project-onboard. Figures out setup from the docs and code, installs project dependencies, starts local services, and proves tests can run.
---

# /project-setup

Goal: go from a fresh clone to **tests runnable locally**, then record how so nobody has
to figure it out again.

## Rules
- **Fine without asking:** project-local installs (npm install, bundle install, a Python
  venv, go mod download) and starting local services with docker compose.
- **Ask first (one line, with the exact command):** anything global (brew, npm -g,
  pipx), changing a language version, or anything needing sudo. Batch these into
  one question if there are several.
- **Secrets:** never invent or fetch real credentials. If there's no `.env`, create it
  with `cp .env.example .env` (the only way the safety hook allows). You can't read or
  edit `.env` after that, so list which values the user must fill in, based on
  `.env.example` and the docs.
- Never point anything at a non-local database or service.
- **Don't run the full test suite** (see CLAUDE.md). Prove setup works with a small set
  of tests instead.

## Steps
One progress line per step, nothing more.

1. **Read the setup instructions.** README, CONTRIBUTING, Makefile/justfile targets,
   `bin/setup` or `scripts/`, CI config (often the most accurate, because it has to
   work), docker-compose.yml, and version files (.tool-versions, .nvmrc,
   .python-version, .ruby-version).
2. **Check tools and versions.** Compare what's required with what's installed. If
   something is missing or the wrong version, ask first (see Rules).
3. **Install dependencies** with the project's own package manager and lock file.
4. **Start local services** the tests need (usually `docker compose up -d <db>`). Wait
   until they're healthy.
5. **Prepare the database:** create, migrate, seed, using the project's own commands.
6. **Prove tests run.** Pick 1–3 small, representative test files (ideally one that
   touches the database) and run just those.
7. **Fix setup problems, not code.** If tests fail because of the environment (missing
   service, env var, version), fix that. If a test genuinely fails on a clean checkout,
   note it and move on. Don't change the test. Stop after 3 attempts at the same error.

## Summary
```
Setup: ✅ ready  |  ⚠️ partly ready  |  ❌ blocked
Checked with: <test files run> → <result>

Commands
Start services: <command>
Run one test file: <command>
Run full suite: <command>
Run the app: <command>

Needs your attention
- <secrets to fill in .env, global installs waiting for approval,
  tests that fail on a clean checkout, or what blocked setup>
```
Leave out "Needs your attention" if it's empty.

Then one line:
`Save these commands to the project's CLAUDE.md so future sessions know them?`
If yes, add a short `## Commands` section (or update the existing one). Don't replace
anything else in the file.
