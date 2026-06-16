---
description: Close a completed ticket — transition JIRA to Done, remove from active state, archive raw snapshot
model: sonnet
allowed-tools: Read, Write, Edit, Bash, AskUserQuestion, mcp__claude_ai_Atlassian__getJiraIssue, mcp__claude_ai_Atlassian__getTransitionsForJiraIssue, mcp__claude_ai_Atlassian__transitionJiraIssue
---

# /brain:close-ticket — Close a completed ticket

Run when work on a ticket is done. Transitions JIRA, cleans the active project state, and archives the raw snapshot. Non-destructive: history is preserved in `raw/jira/_archive/`, never deleted.

**Usage:**
- `/brain:close-ticket KEY-123` — explicit ticket key
- `/brain:close-ticket` — auto-detect from current branch/project context

## Instructions for Claude

### Step 1: Resolve brain, load config

Brain path: `$BRAIN_DIR` or `~/brain`. Confirm `$BRAIN/CLAUDE.md` exists. If not, stop with: `No brain at <path>.`

Load `$BRAIN/brain.config.yaml`. Need: `jira.cloud_id`, `jira.site_url`.

### Step 2: Resolve ticket key

**If key was passed as argument:** use it directly.

**If no argument:** detect from context in this order:
1. Current branch name — extract JIRA key pattern (`[A-Z]+-[0-9]+`) from branch name.
2. Current project's `_state.md` "In flight now" section — list all keys found.
3. If multiple candidates: ask via AskUserQuestion (single-select): `Which ticket are you closing?` with one option per key + `Other — I'll type it`.

If no key can be resolved, prompt free-text: `Ticket key (e.g. PROJ-123):`

### Step 3: Fetch JIRA state

Call `mcp__claude_ai_Atlassian__getJiraIssue` with the resolved key.

- On success: capture `summary`, `status.name`, `assignee`, `parent` (epic).
- On error: warn `Could not fetch JIRA state — will proceed with local-only closure.` and skip Steps 4–5.

Show a one-line summary:
```
KEY-123: <summary>
Status: <current status>  →  Done
```

### Step 4: Confirm scope

Ask via AskUserQuestion (multi-select, all checked by default):
- Question: `What should /brain:close-ticket do for KEY-123?`
- Options:
  - `Transition JIRA to Done`
  - `Remove from project _state.md (In flight now / Blockers)`
  - `Archive raw/jira/ snapshot to _archive/`
  - `Append closure entry to raw/daily/`

Proceed only with what the user selected.

### Step 5: Transition JIRA (if selected)

Call `mcp__claude_ai_Atlassian__getTransitionsForJiraIssue` to get available transitions.

Find the transition whose name matches `Done` (case-insensitive) or is closest to a done/closed/resolved state. If multiple candidates, ask via AskUserQuestion (single-select): `Which transition?`

Call `mcp__claude_ai_Atlassian__transitionJiraIssue`. On failure: print error, continue with remaining steps (don't abort).

### Step 6: Update project `_state.md` (if selected)

Find the project that owns this ticket: scan all `wiki/projects/*/sessions/*.md` and `wiki/projects/*/_state.md` for the key. Also check the current branch's matched project from `matcher.yml`.

For each `_state.md` that mentions the key:
- Remove the bullet containing the key from **"In flight now"**.
- Remove the bullet from **"Blockers"** if present.
- Remove from **"Pending tasks"** if present.
- Add a line to a **"Recently closed"** section (create if absent):
  ```markdown
  ## Recently closed
  - **KEY-123** — <summary> — closed YYYY-MM-DD
  ```
  Cap this section at 5 entries; drop the oldest when adding a new one.
- Update `Last updated: YYYY-MM-DD`.

Use Edit (targeted changes only — do not rewrite the whole file).

### Step 7: Archive raw snapshot (if selected)

Find the raw file:
```bash
find $BRAIN/raw/jira -name "*KEY-123*" -not -path "*_archive*" 2>/dev/null
```

If found:
```bash
mkdir -p $BRAIN/raw/jira/_archive
git mv $BRAIN/raw/jira/<filename> $BRAIN/raw/jira/_archive/<filename>
```

If git is not available (non-git brain):
```bash
mv $BRAIN/raw/jira/<filename> $BRAIN/raw/jira/_archive/<filename>
```

If no raw file found: note `No raw snapshot found for KEY-123 — skipping archive step.`

### Step 8: Append closure entry to raw/daily (if selected)

Target: `$BRAIN/raw/daily/YYYY-MM-DD.md` (today). Create with minimal header if missing.

Append:
```markdown
## <HH:MM> — closed KEY-123

**Ticket:** KEY-123 — <summary>
**Project:** <slug>
**JIRA transition:** <transition name or "skipped">
**Archived:** raw/jira/_archive/<filename>  (or "no snapshot found")
```

Apply PII redaction per CLAUDE.md security rules before writing.

### Step 9: Confirm

```
CLOSED.

KEY-123: <summary>

JIRA:      Transitioned → Done  (or "skipped" / "failed: <reason>")
State:     Removed from <slug>/_state.md In flight now  (or "not found in any _state.md")
Archive:   raw/jira/_archive/<filename>  (or "no snapshot found")
Daily log: raw/daily/YYYY-MM-DD.md  (entry appended)

"Recently closed" in <slug>/_state.md now shows <N> entries.
```

## Notes

- **Never deletes files.** Archive moves to `_archive/`, never `rm`. History is always recoverable.
- **Multiple projects:** if the ticket appeared in multiple `_state.md` files (shared work), updates all of them.
- **No JIRA config:** if `jira.cloud_id` is missing from `brain.config.yaml`, Step 5 is silently skipped. Local-only closure still runs.
- **Batch closing:** to close multiple tickets, run `/brain:close-ticket` once per ticket. No bulk mode — each closure gets its own confirmation and daily log entry.
- **Reopening:** if a ticket is incorrectly closed, transition back via JIRA directly and run `/brain:track KEY-123` to re-add it to the active project state.
