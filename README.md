# claude-brain

A personal second brain for software engineers, maintained by Claude Code. Tickets, PRs, meetings, decisions, and corrections all flow into structured markdown that Claude reads at the start of every session — so it never repeats the same mistake and your annual review doc isn't a blank page at year-end.

Built for [Claude Code](https://claude.ai/code). Designed as a **shareable template**: fork it, clone it, run `/brain:setup` once, and your personal data stays local while the prompt logic stays in sync with upstream.

---

## What it does

- **Remembers across sessions.** `lessons/` (mistakes, preferences, patterns, gotchas) is read into context at every session start. Earned from real corrections, never drafted.
- **Tracks what matters.** JIRA tickets, PRs, meetings, decisions — all ingested into structured markdown you can search.
- **Keeps you current.** Every morning, a tight summary of today's priorities synthesized from everything that came in.
- **Fills your review doc as you go.** `/brain:log-review` and `/brain:compress` accumulate evidence-backed entries. `/brain:draft-review` synthesizes a polished draft.

---

## Quick start

```bash
# 1. Clone
git clone https://github.com/<you>/claude-brain ~/brain

# 2. Install commands + aic wrapper
bash ~/brain/install.sh
# Creates ~/.claude/commands/brain symlink and ~/.local/bin/aic

# 3. Onboard — identity, GitHub auth, Atlassian MCP, JIRA defaults, security config
cd ~/brain
claude
/brain:setup

# 4. First session — use aic instead of claude from now on
aic
/brain:resume
```

That's it. `/brain:setup` writes `brain.config.yaml` (gitignored) and copies `security.template.json` to `~/.config/ai-memory/security.json` for PII redaction. The rest of the repo is generic.

### Prerequisites

- [Claude Code](https://claude.ai/code) installed.
- `gh` CLI installed and authenticated: `gh auth login`.
- `~/.local/bin` in your `PATH` (for `aic`): `echo 'export PATH="$HOME/.local/bin:$PATH"' >> ~/.zshrc`
- Optional but recommended: claude.ai Atlassian MCP authenticated (used by `/brain:ingest-jira`).

---

## Daily workflow

### Morning (30 seconds)
```
/brain:morning
```
Pulls fresh JIRA + PR data if stale, updates each project state, rewrites `wiki/now.md` with today's top 5.

### Starting any Claude session
```bash
aic                  # replaces: claude
```

### Managing Claude Code sessions
```bash
brain-sessions                        # interactive picker — select to delete
brain-sessions list                   # show all with name, age, size, path
brain-sessions delete "Databricks"    # delete by name substring
brain-sessions delete 3               # delete by index from list
brain-sessions delete 1,4,7           # delete multiple by index
brain-sessions delete --all           # delete everything (prompts confirm)
```
Uses `fzf` for multi-select if installed (`brew install fzf`). Falls back to numbered menu.
`aic` auto-detects your current git branch, loads the matching project context silently into `CLAUDE.local.md`, then runs `claude`. You get full task context without typing anything extra. Falls back to `/brain:inject` on-demand if no pre-computed state exists.

Use `aic --no-inject` to bypass context injection when you don't want it.

### Switching into focused project work
```
/brain:switch <project>
```
Loads that project's state, gotchas, recent decisions. Also prompts to wire your current branch to the project — one click and future `aic` sessions on that branch auto-load context.

### When Claude gets something wrong
Correct it, then:
```
/brain:preserve
```
This is the only moment the brain actually learns. Do not skip it.

### Quick idea dump
```
/brain:capture <idea>
```
Routes to `raw/inbox/`. No thinking required.

### When something ships or you drive something notable
```
/brain:log-review execution      # or impact | leadership | craft
```
10 seconds now saves 3 days at review time.

### End of any substantive session
```
/brain:compress
```
Writes session log, proposes review entries, flags lessons.

### Weekly
```
/brain:lint
```
Finds contradictions, stale state, processes inbox into wiki.

### At review time
```
/brain:draft-review
```
Produces a polished draft in a structured format from everything accumulated.

---

## All commands

| Command | Use when |
|---|---|
| `/brain:setup` | First-time onboarding — writes config, security.json, installs aic |
| `/brain:resume` | Start of any session — auto-loads branch-matched project |
| `/brain:morning` | First thing in the day |
| `/brain:track [desc]` | Formalize current work — wires branch to project automatically |
| `/brain:switch <slug>` | Focus on one project — prompts to wire current branch |
| `/brain:inject` | Output compact JSON context blob (called by `aic`, rarely manual) |
| `/brain:capture <thing>` | Quick dump, no conversation needed |
| `/brain:preserve` | Just corrected Claude or made a decision worth keeping |
| `/brain:log-review <bucket>` | Something review-worthy just happened |
| `/brain:ingest-jira` | Daily JIRA pull |
| `/brain:ingest-prs` | Daily PR pull |
| `/brain:compress` | End of a substantive session — writes raw/daily, redacts PII |
| `/brain:close-ticket KEY` | Ticket done — transition JIRA, remove from active state, archive snapshot |
| `/brain:lint` | Weekly vault health + inbox processing + security audit |
| `/brain:draft-review` | At review time |

---

## What goes where

You never have to decide. Tell Claude, Claude routes.

| What | Where | How it gets there |
|---|---|---|
| Random ideas | `raw/inbox/` | `/brain:capture` |
| Tracked work (with JIRA ticket) | `raw/jira/` | `/brain:track` or `/brain:ingest-jira` |
| PRs | `raw/prs/` | `/brain:ingest-prs` |
| Meeting notes | `raw/meetings/` | Paste; Claude writes |
| Daily log | `raw/daily/<date>.md` | Claude appends as you work |
| Design docs | `raw/docs/` | Paste or `/brain:capture` |
| Decisions | `wiki/decisions/` or `wiki/projects/<slug>/decisions/` | `/brain:preserve` → decision |
| Lessons | `lessons/*.md` | `/brain:preserve` → mistake / preference / pattern / gotcha, or auto-promoted by universal memory |
| Behavioral patterns (raw) | `raw/patterns/asks.jsonl` | Auto-logged by `/brain:compress` Step 3.5 |
| Sessions | `wiki/projects/<slug>/sessions/` | `/brain:compress` (only if a project tag was identified) |
| Review entries | `wiki/reviews/<period>.md` | `/brain:log-review` or `/brain:compress` |
| People context | `wiki/people/<Name>.md` | `/brain:preserve` → person note |
| Project state (live, refreshed) | `wiki/projects/<slug>/_state.md` | Refreshed by `/brain:morning` and `/brain:compress` |
| Project matchers (auto-tagging config) | `wiki/projects/<slug>/matcher.yml` | Created by `/brain:track`; you extend with new epics/labels over time |

---

## How project tagging works

Each project under `wiki/projects/<slug>/` owns a `matcher.yml` describing how to recognize its work:

```yaml
# wiki/projects/auth-rewrite/matcher.yml
jira:
  epics:
    - PROJ-189            # parent epic for this workstream
  summary_patterns:       # fallback when ticket has no parent epic
    - "(?i)\\bauth\\b"
  labels:
    - auth-rewrite

github:
  repos: ["myorg/auth-svc"]
  paths: ["services/auth/**"]
  labels: ["area/auth"]
  title_patterns: ["^auth:"]

git:
  branch_patterns:        # auto-wired by /brain:track and /brain:switch
    - "^you/pr/auth.*"    # matches you/pr/auth-refactor, you/pr/auth-cleanup, etc.
```

When `/brain:ingest-prs` and `/brain:ingest-jira` run, they walk the **JIRA-key chain** (PR → linked ticket → parent epic → matching project) first, and fall back to GitHub labels / paths / title patterns when no JIRA key is present. Items that match nothing get `needs_triage: true` and surface in `/brain:morning`'s "Needs quick call" section (top 5/day) and `/brain:lint`'s weekly straggler sweep.

`git.branch_patterns` is used by `aic` and `/brain:resume` to auto-load project context when you switch branches — no manual `/brain:switch` needed once a branch is wired.

There is **no global mapping file** — config lives with each project. Renaming/deleting a project is `mv` / `rm -rf`, no other coordination needed.

---

## Sharing the brain

The repo is structured so you can fork it as a template and have everything *non-personal* track upstream while your data stays local.

**Committed (shareable):**
- `CLAUDE.md`, `README.md`, `install.sh`
- `commands/*.md` (the prompt logic)
- `bin/aic` (the CLI wrapper)
- `bin/brain-sessions` (session manager utility)
- `security.template.json` (PII patterns — generic, org-customizable)
- `wiki/projects/_template/` (the scaffold for new projects)
- Empty stub directories with `.gitkeep`

**Gitignored (personal):**
- `brain.config.yaml` (your identity + integrations)
- `raw/*` (everything you ingest, including `raw/patterns/asks.jsonl`)
- `wiki/projects/*` except `_template/` (your real projects)
- `wiki/people/*`, `wiki/reviews/*` (sensitive)
- `lessons/*` content (your earned corrections)
- `.claude/CLAUDE.local.md` (auto-generated by `aic`, never committed)

**Lives outside the repo (generated by `/brain:setup`):**
- `~/.config/ai-memory/security.json` — your personal PII config, never in git
- `~/.config/ai-memory/<repo>/<branch>.inject.json` — pre-computed context blobs, ephemeral

To pull upstream improvements: `git pull` brings new command logic without touching your personal data.

---

## Universal memory — zero-friction preference inference

Every time you run `/brain:compress`, Claude passively scans the session for implicit behavioral preferences you expressed — no corrections required, no `/brain:preserve` needed. Patterns are logged to `raw/patterns/asks.jsonl` across four categories:

- **code_style** — naming, formatting, library choices
- **output_format** — response length, tables vs prose, always/never include X
- **tool_workflow** — CLI preferences, order of operations
- **communication** — verbosity, skip preambles, clarifying question behavior

Once any pattern reaches **4 occurrences** across sessions, Claude auto-proposes it at the next compress run. Approve it and it lands in `lessons/preferences.md`, loaded at every future session start. The entry is annotated with `<!-- inferred: <key>, N sessions, promoted YYYY-MM-DD -->` so you can audit or remove it.

This means the brain learns from *usage* rather than requiring you to remember to teach it. The 4-instance threshold filters one-off asks from genuine durable preferences.

## Security and PII

All writes to `raw/` go through a redaction pass driven by `~/.config/ai-memory/security.json` (copied from `security.template.json` by `/brain:setup`). Patterns cover: emails, JWTs, API keys, AWS credentials, private key blocks, passwords.

**One carve-out:** internal `@<your-org>.com` email addresses are allowed — they're team attribution context, not customer PII. Everything else is redacted in place with a labelled replacement like `[JWT]` or `[EMAIL]`.

If a `block`-class pattern fires (e.g. a raw private key), the entire entry is aborted and the user is told what was detected.

`/brain:lint` runs a weekly security audit — scans `raw/` for any pattern that slipped through and reports unredacted hits.

---

## Three discipline points that make it work

1. `/brain:preserve` when corrected. Miss this and the brain stops learning.
2. `/brain:log-review` when something ships. Miss this and your review file stays thin.
3. `/brain:morning` most days. Miss this and `now.md` goes stale.

---

## Customizing for your org

Most customization happens via `brain.config.yaml` (`/brain:setup` writes it). For deeper org-specific behavior:

- **Review framework:** pick `linkedin | generic | custom` in setup. Drives bucket structure in `/brain:log-review`, `/brain:compress`, `/brain:draft-review`.
- **JIRA project keys:** `jira.default_project_key` is the default for `/brain:track`-created tickets. Per-project epics live in matcher files.
- **GitHub default org:** `github.default_org` informs PR filtering.

If you need to add a new framework or change how matchers work, the commands are plain markdown — edit them in `commands/` and your fork carries the change.

---

## License

MIT. Fork and fill in your own brain.
