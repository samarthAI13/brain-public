---
description: Switch into a specific project — load state, gotchas, recent decisions, relevant lessons
model: opus
allowed-tools: Read, Edit, Bash, Glob, Grep, AskUserQuestion
---

# /brain:switch — Load project context

**Usage:** `/brain:switch <slug>` — e.g. `/brain:switch auth-rewrite`

Loads everything needed to work productively on one project. Use when you're about to dive into focused work.

## Instructions for Claude

### Step 1: Resolve brain path and validate argument

Brain path: `$BRAIN_DIR` env var, or default `~/brain`. Confirm `$BRAIN/CLAUDE.md` exists (`test -f`). If not, stop with: `No brain at <path> — set BRAIN_DIR or run from a brain directory.`

Build the **valid project list**: `ls $BRAIN/wiki/projects/`, then drop `_template` and any entry starting with `.` or `_`. The remaining names are the only valid `<project>` arguments.

Validate `$ARGUMENTS`:
- **Empty:** print the valid project list and ask the user which. Do not assume.
- **Exact match (case-insensitive)** against a valid project name: proceed with the canonical lowercase form.
- **No match:** print the valid project list and ask the user to pick. Do not auto-suggest "closest match" — the project list is short, fuzzy matching adds risk.

### Step 2: Read the project stack

In order:

1. `wiki/projects/<name>/_state.md` — current state
2. `wiki/projects/<name>/overview.md` — what it is (skim)
3. `wiki/projects/<name>/gotchas.md` — project landmines
4. `wiki/projects/<name>/references.md` — where things live
5. Most recent 3 files in `wiki/projects/<name>/decisions/` (by filename date)
6. Recent raw/ for this project — grep frontmatter `project: <name>` in `raw/jira/`, `raw/prs/`, `raw/meetings/`, last 7 days

### Step 3: Also load

- **All of `lessons/*.md`** — already loaded if `/brain:resume` ran, but reconfirm
- **Sessions for this project (primary location):** `ls -t $BRAIN/wiki/projects/<name>/sessions/*.md 2>/dev/null | head -3` — read the summary block (everything before `## Raw session log`). For each session, also extract the `tickets:` frontmatter array — it lists every JIRA key the session touched.
- **Sessions for this project tagged elsewhere (cross-project):** `grep -l "projects:.*\\b<name>\\b" $BRAIN/wiki/projects/*/sessions/*.md 2>/dev/null | grep -v "/<name>/sessions/"` — capture the few that may exist if a cross-project session was filed under another project's primary. Read summaries. Cap total sessions surfaced at 3.

### Step 4: Output focused briefing

```
══════════════════════════════════════════════
 SWITCHED TO: <project>
══════════════════════════════════════════════

PHASE: {from _state.md}
LAST UPDATED: {from _state.md}

IN FLIGHT:
- {bullet from _state.md}

BLOCKERS:
- {bullet from _state.md}

RECENT DECISIONS:
- YYYY-MM-DD — title — link
- ...

GOTCHAS (do not re-learn):
- {top 3–5 from project gotchas.md}

RECENT ACTIVITY (last 7 days):
- N JIRA updates, M PR events, K meetings — see raw/

RECENT SESSIONS (last 3 for <project>):
- YYYY-MM-DD HH:MM — <topic> — <one-line outcome>
  Tickets: <KEY1>, <KEY2>                              (omit line if tickets is empty)
  Resume: claude --resume <claude_session_id>          (omit line if null)
- ...

NEXT MOVES (from _state.md):
1. ...
2. ...

BRANCH: <branch-name> → wired  |  not wired (see below)

READY. What are we doing on <project>?
```

### Step 5: Wire current branch to this project (if not already)

Detect current branch:
```bash
BRANCH=$(git -C "$(pwd)" rev-parse --abbrev-ref HEAD 2>/dev/null || echo "")
```

Skip silently if: branch is empty, `HEAD`, `main`, or `master`.

Read `$BRAIN/wiki/projects/<name>/matcher.yml`. Check if any pattern in `git.branch_patterns` already matches the current branch. If yes, set `BRANCH` line in briefing to `wired` and stop — nothing to do.

If no pattern matches, set `BRANCH` line to `not wired` and ask via AskUserQuestion (single-select):

- Question: `Wire branch "${BRANCH}" to <project> for auto-context in future sessions?`
- Options:
  - `Yes — add pattern` (recommended)
  - `No — skip`

On Yes:
- Derive pattern: take branch name, make suffix a wildcard at the last token boundary.
  - `samarthc/pr/redis-sessions` → `^samarthc/pr/redis.*`
  - `feat/add-logging` → `^feat/add-logging`  (no further wildcard — short enough to be specific)
  - Rule: if branch has 3+ `/`-separated segments, wildcard the last segment. Otherwise use full name as literal prefix.
- Append to `git.branch_patterns` in `matcher.yml` via Edit. If the `git:` block is absent, add it after the `github:` block (or at end of file).
- Update `BRANCH` line in output to `wired`.
- Confirm: `Branch pattern added — aic and /brain:resume will auto-load <project> on this branch.`

On No: leave matcher.yml unchanged.

