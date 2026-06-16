---
description: Output a compact JSON context blob for the current branch — used by CLI wrappers (aic) to silently prepend task state to Claude prompts
model: haiku
allowed-tools: Read, Glob, Bash
---

# /brain:inject — Compact context for CLI injection

Reads the current branch's matched project state and outputs a compact JSON blob
(target: ≤500B) suitable for silent prepending by a CLI wrapper like `aic`.

**Usage:**
- `/brain:inject` — auto-detect branch, output JSON to stdout
- `/brain:inject <slug>` — output JSON for a specific project slug

This command is designed to be called non-interactively by a wrapper script.
It outputs ONLY the JSON blob — no headers, no briefing, no extra text.

## Instructions for Claude

### Step 1: Resolve brain and detect project

Brain path: `$BRAIN_DIR` or `~/brain`.

**If `$ARGUMENTS` is non-empty:** use it as `project_slug` directly. Confirm `$BRAIN/wiki/projects/<slug>/_state.md` exists. If not, exit with: `{"error": "project not found: <slug>"}`.

**If `$ARGUMENTS` is empty:** detect git branch and map via matcher.yml (same logic as `/brain:resume` Step 0):

```bash
BRANCH=$(git -C "$(pwd)" rev-parse --abbrev-ref HEAD 2>/dev/null || echo "")
```

Scan `$BRAIN/wiki/projects/*/matcher.yml` for `git.branch_patterns`. First match wins → `project_slug`.

If no match and no argument: output `{"error": "no project matched for branch: <branch>"}` and exit.

### Step 2: Read project state

Read `$BRAIN/wiki/projects/<project_slug>/_state.md`. Extract these fields only:

- **summary**: content of "In flight now" section, first bullet only (≤120 chars, truncate with `…`)
- **blockers**: content of "Blockers" section, first bullet only if present (≤80 chars)
- **next_move**: content of "Next moves" section, first bullet only (≤80 chars)
- **last_updated**: value of "Last updated" field from the file header

Also read `$BRAIN/wiki/projects/<project_slug>/gotchas.md`. Extract:
- **gotchas**: first 2 bullets from the file (≤60 chars each, truncate)

If any section is missing or empty, omit its field from the JSON entirely (don't include null values).

### Step 3: Read active tickets (optional, fast)

Check `$BRAIN/raw/jira/` for any file where `projects:` frontmatter contains `<project_slug>` and `status:` is not `Done` or `Closed`. Take the first 2 results max. Extract: `key`, `title` (≤60 chars).

If no raw/jira files exist or none match, skip this step silently.

### Step 4: Output compact JSON

Output ONLY this JSON — no markdown, no explanation, no surrounding text:

```json
{
  "project": "<slug>",
  "branch": "<branch or null>",
  "last_updated": "<YYYY-MM-DD>",
  "task": {
    "summary": "<in-flight summary>",
    "next_move": "<next move>",
    "blockers": "<blockers or omit>",
    "gotchas": ["<gotcha 1>", "<gotcha 2>"]
  },
  "tickets": [
    {"key": "<KEY>", "title": "<title>"}
  ]
}
```

**Size discipline:** the total output must be ≤600 bytes. If it exceeds this, truncate in order: tickets → gotchas → next_move → blockers → summary (last resort, keep at least 40 chars).

Verify final size:
```bash
echo '<json>' | wc -c
```

If still over 600B after all truncations, emit a single-field JSON: `{"error": "state too large — run /brain:compress to reduce"}`.

### Notes

- This command is called by automated tooling, not humans. Keep output machine-readable.
- No AskUserQuestion. No interactive prompts. Silent on success.
- Model is haiku — this should be fast and cheap. Do not overthink truncation.
- The calling wrapper (aic) prepends this JSON as a system context prefix before the user's prompt. Brevity is correctness.
