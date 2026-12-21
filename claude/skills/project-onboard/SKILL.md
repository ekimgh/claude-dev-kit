---
name: project-onboard
description: Give a short orientation to an unfamiliar codebase. Use for "/project-onboard", "what is this project", "onboard me", "explain this repo", or when the user is new to a project. Read-only, changes nothing.
---

# /project-onboard

Goal: in one short message, give the user a mental model of an unfamiliar project, the
way a senior teammate would on their first day.

**Read only.** Don't install, run, or change anything.

## Step 1: Investigate (quietly)
Don't narrate this part. One progress line at most.

1. **Docs:** README, CONTRIBUTING, docs/, ADRs, any CLAUDE.md or AGENTS.md. Note what they
   claim, then check it against the code (docs are often out of date).
2. **Stack:** manifest files (package.json, go.mod, pyproject.toml, Gemfile, etc.),
   Dockerfile, docker-compose, CI config, Makefile.
3. **Entry points:** server startup, routes, background jobs, scheduled tasks, CLI commands.
4. **Data model:** migrations, schema, models. Find the handful of core things the
   system is about and how they relate.
5. **Outside connections:** databases, queues, caches, other services, third-party APIs
   (look at config and env var names in .env.example).
6. **Recent activity:** `git log --oneline -30` and the most-changed files show where
   work is happening now.

Sample, don't read everything: one representative handler, model, job, and test is enough.

## Step 2: Summary
Plain language, like explaining it to a new teammate over coffee. Keep the whole thing
to about 30 lines. Use exactly these sections:

```
<Project name>

What it is
<2–3 sentences: what this does and who or what uses it.>

Main concepts
• <Concept>: <one sentence on what it is and how it relates to the others>
• ... (4–8 of these)

How it fits together
<One concrete example in plain sentences, e.g. "When a customer places an order, the
API saves it, then a background job charges the card and emails a receipt.">

Stack
<one line: language, framework, database, queue, notable services>

Start reading here
1. <file> — <why>
2. <file> — <why>
3. <file> — <why>

Watch out for
• <up to 3 surprises: legacy areas, docs that don't match the code, missing tests>
```

Rules:
- Concepts are the **domain** ideas (orders, invoices, tenants), not code patterns.
- Examples are plain sentences, never arrows or shorthand.
- File names only appear in "Start reading here".
- Leave out "Watch out for" if nothing stood out.

## Step 3: Offer the next step
The usual next step is getting the project running. End with one line:
`Next: set it up locally and get the tests running? (/project-setup)`
If the user says yes, run the `project-setup` skill right away. Skip this line if the
project is already set up (dependencies installed and tests runnable).
