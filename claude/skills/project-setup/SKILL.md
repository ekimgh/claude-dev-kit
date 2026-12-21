---
name: project-setup
description: Get a project running locally. Use for "/project-setup", "set this up", "get the tests running", "install dependencies", or right after /project-onboard. Figures out setup from the docs and code, installs project dependencies, starts local services, prepares the dev and test databases, and proves the app and tests both run.
---

# /project-setup

Goal: go from a fresh clone to **the app and tests both running locally**, set up the way
a developer would by hand, then record how so nobody has to figure it out again. Getting a
few tests to pass is not enough: the dev database must exist and the usual tools (like
`psql -d <dev db>`) must work from a normal terminal.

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
- **Use the standard way, not a workaround.** If a service has to be installed or
  initialized, do it the way its own app or installer does by default, so it behaves like
  any developer's machine. Never invent your own configuration (custom auth, custom data
  directories, a server started by hand that nothing restarts). If the standard way isn't
  possible, stop and ask instead of improvising.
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
   Include **system packages** the code shells out to: read the CI config and Dockerfile
   for what they install (e.g. `pdftk`, `clamav`, `imagemagick`) and grep the code for
   `System.cmd`/`exec`/`subprocess` calls. Ask once, in one batch, for all missing ones.
4. **Start local services** the app and tests need. Wait until they're healthy.
   - **Docker available:** use the project's docker-compose (`docker compose up -d <db>`).
   - **No Docker, Postgres needed:** use the native install the user already has, set up
     the way its default setup would do it:
     - **Postgres.app:** initialize through the app (or match exactly what its Initialize
       button does: local connections need no password, plus a superuser named after the
       Mac user). Make sure the app manages the server and starts it at login, and that
       its `bin` directory is on the user's PATH (`/etc/paths.d/postgresapp`, which needs
       sudo, so ask).
     - **Homebrew:** `brew services start postgresql@<version>` (its defaults already
       work the same way).
     - Create whatever database user the project's config expects (e.g. `postgres`) with
       the password from the checked-in dev config.
     - If none of these is installed, ask which one to install. Don't run `initdb` by hand.
5. **Prepare the databases** with the project's own commands: the **dev** database
   (create, migrate, seed, e.g. `mix ecto.setup`) and the test database.
6. **Prove it works.**
   - Pick 1–3 small, representative test files (ideally one that touches the database
     and one that uses a system package) and run just those.
   - Connect to the dev database the way the user would: `psql -d <dev db>`, no flags.
   - Start the app briefly and check it boots, then stop it.
7. **Fix setup problems, not code.** If tests fail because of the environment (missing
   service, env var, version), fix that. If a test genuinely fails on a clean checkout,
   note it and move on. Don't change the test. Stop after 3 attempts at the same error.

## Summary
```
Setup: ✅ ready  |  ⚠️ partly ready  |  ❌ blocked
Checked with: <test files run> → <result>; psql -d <dev db> → <ok?>; app boots → <ok?>

Commands
Start services: <command>
Run one test file: <command>
Run full suite: <command>
Run the app: <command>

Non-default choices
- <anything set up differently from the standard way, and why>

Needs your attention
- <secrets to fill in .env, global installs waiting for approval,
  tests that fail on a clean checkout, or what blocked setup>
```
Leave out "Non-default choices" and "Needs your attention" if they're empty. There should
normally be no non-default choices; if there are, the user must hear about them here.

Then one line:
`Save these commands to the project's CLAUDE.md so future sessions know them?`
If yes, add a short `## Commands` section (or update the existing one). Don't replace
anything else in the file.
