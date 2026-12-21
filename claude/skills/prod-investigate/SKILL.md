---
name: prod-investigate
description: Investigate a production or staging problem. Use for "/prod-investigate", "why is X failing in prod", "users are seeing Y", an AppSignal alert, a log spike, or slowness. Gathers evidence from AppSignal, Graylog and the database (read-only), ties it to the code, and reports the root cause.
---

# /prod-investigate

Goal: go from a symptom to a **root cause backed by evidence**, without changing anything
in production.

## Hard rules
- **Read-only everywhere.** SELECT queries only. No writes, restarts, deploys, config
  changes, or resolving/closing alerts.
- **No personal data in your answers.** Don't repeat emails, names, tokens, or payment
  details from logs or the database. Refer to records by ID.
- **Keep queries cheap.** Always use a time range and a LIMIT on log and database
  queries. Never run unbounded queries on big tables.

## Where to look (use whichever connectors are available)
- **AppSignal:** errors, incidents, slow endpoints, performance samples.
- **Graylog:** application logs around the time of the problem.
- **Postgres (read-only):** the actual state of the records involved.
- **git:** recent changes and deploys in the affected code.

If a connector isn't set up, say so in one line and continue with what's available.

## Steps
One progress line per step, nothing more.

1. **Pin down the symptom.** What fails, for whom, since when, how often? Start from
   whatever the user gave you: an error message, request ID, user ID, or alert link.
   If you have nothing to start from, ask one question.
2. **Timeline (AppSignal).** When did it start? Is it new, or a spike in something old?
   Which endpoint, job, or host?
3. **Details.** One or two real samples from AppSignal (stack trace, request shape),
   then Graylog logs around those times, by request ID if possible.
4. **What changed.** A deploy, migration, config change, or dependency update just
   before it started? `git log` the files in the stack trace.
5. **Check the data** if the bug depends on it: do the records look the way the code
   expects?
6. **Read the code path** from the stack trace and form a cause.
7. **Test the cause against the evidence.** It must explain all the samples, and why it
   started when it did. If it doesn't, keep looking.

## Report
```
Problem: <one plain sentence>
Example: <one plain sentence describing a real case where it happens>
Impact: <who and how many, since when, with numbers from AppSignal>

Cause: <one or two plain sentences on what's actually wrong>
Why now: <what changed (deploy, data, config), or "unknown">

Evidence
- <specific error sample, log line, query result, or commit, one line each, 3–5 total>

Fix options
- <option you'd pick, one sentence, with its tradeoff>
- <alternative, if there's a real one>

Confidence: high / medium / low, and what would make it higher
```

If the evidence doesn't point to one cause, say so. Give the top 2 possibilities and what
would tell them apart. Never present a guess as a finding.

End with one line:
`Next: fix it now, or draft a Linear ticket for it?`
Don't change any code or create a ticket unless the user picks one.
