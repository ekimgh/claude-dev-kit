# claude-dev-kit

My Claude Code setup: output style, global rules, safety settings, and skills.

## Install (Mac)
```
git clone https://github.com/ekimgh/claude-dev-kit.git ~/claude-dev-kit
~/claude-dev-kit/install.sh
```
This links everything into `~/.claude` and backs up anything already there.
Update with `git -C ~/claude-dev-kit pull`. Remove with `./install.sh --remove`.

## What's in it

| File | What it does |
|---|---|
| `claude/CLAUDE.md` | Global rules for every project: how to work, testing, review checks, git, safety |
| `claude/output-styles/terse.md` | Short, direct answers with plain-sentence examples (default style) |
| `claude/settings.json` | Sets the default style; blocks reading secrets and risky git commands |
| `claude/hooks/protect-files.sh` | Blocks editing or reading secrets files, and hand-editing lock files |

## Skills

| Command | What it does |
|---|---|
| `/ticket ENG-123` | Brief + plain-language plan → you accept → implement, test, review twice, full suite in background, push, MR link |
| `/resolve-mr [MR]` | Fixes unresolved MR review threads on the same branch, pushes, replies to and resolves each thread |
| `/watch-mr [MR]` | Checks an MR every 10 min, runs `/resolve-mr` on new threads, asks before deleting the Orca worktree once merged |
| `/project-onboard` | Short read-only tour of an unfamiliar codebase |
| `/project-setup` | Installs dependencies, starts local services, proves tests run, records the commands |
| `/prod-investigate` | Root cause of a prod issue using AppSignal, Graylog and Postgres (needs connectors) |

## Needs
- Claude Code (recent enough to have the built-in `/code-review`)
- Linear connector for `/ticket`; `glab auth login` for `/resolve-mr`

## Not done yet
Connectors setup, plugin packaging, background Linear worker.
