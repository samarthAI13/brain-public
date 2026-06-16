# Brain — Your personal second brain

This is a personal knowledge repo. Everything you work on flows in here; Claude maintains it; it remembers things across sessions so mistakes don't repeat and reviews don't require reconstruction.

**Owner & integrations:** see `brain.config.yaml` (gitignored). Loaded at session start by `/brain:resume`. If missing, run `/brain:setup` to (re)generate it.
**Active products:** derived from `wiki/projects/` directory listing (excluding `_template/` and dotfiles) at runtime — single source of truth, no duplicate to maintain.
**Today's date:** use the system date; convert all relative dates ("yesterday", "last week") to absolute `YYYY-MM-DD` when writing.

---

## The three layers

```
raw/       firehose — ingested or pasted data, timestamped markdown, never hand-edited
wiki/      compiled — you maintain this. Structured, backlinked, kept current from raw/
lessons/   durable rules — loaded into every session. This is what makes the brain evolve.
```

`raw/` is ugly and append-only. `wiki/` is tight and rewritten. `lessons/` is the memory that persists across everything.

## Full map

```
brain/
├── CLAUDE.md                  # this file — orchestration rules (committed, generic)
├── README.md                  # setup and usage manual
├── brain.config.yaml          # personal identity + integration config (GITIGNORED)
├── bin/
│   └── aic                    # CLI wrapper — injects branch context before every Claude session
├── install.sh                 # symlinks commands/ into ~/.claude/commands/brain + aic into ~/.local/bin
├── raw/
│   ├── jira/                  # JIRA ticket snapshots (YYYY-MM-DD-KEY.md)
│   ├── prs/                   # PR snapshots (YYYY-MM-DD-repo-NNNN.md)
│   ├── meetings/              # meeting transcripts (YYYY-MM-DD-slug.md)
│   ├── daily/                 # daily notes (YYYY-MM-DD.md)
│   ├── patterns/              # universal memory — asks.jsonl behavioral pattern log
│   ├── docs/                  # pasted/ingested design docs, RFCs
│   └── inbox/                 # paste anything — process later
├── wiki/
│   ├── index.md               # top-level map
│   ├── now.md                 # today's priorities — REGENERATED every morning
│   ├── projects/
│   │   ├── index.md           # one-line status per project
│   │   ├── _template/         # copy this to onboard a new project
│   │   └── <your-project>/    # one dir per project
│   │       ├── _state.md      # current state (rewritten by morning/compress)
│   │       ├── overview.md    # static project description
│   │       ├── gotchas.md     # project-specific landmines
│   │       ├── references.md  # external links
│   │       ├── matcher.yml    # epic/label/path + git.branch_patterns for auto-tagging and aic injection
│   │       ├── decisions/     # ADR-style decisions scoped to this project
│   │       ├── runbooks/      # project-specific procedures
│   │       └── sessions/      # compressed session logs for this project
│   ├── people/                # one file per person you work with
│   ├── topics/                # cross-cutting knowledge areas
│   ├── decisions/             # ADR-style significant decisions
│   └── reviews/               # half-yearly / annual review files
└── lessons/                   # ALWAYS loaded at session start via /brain:resume
    ├── mistakes.md            # "don't do X because Y"
    ├── preferences.md         # how you like things done
    ├── patterns.md            # recurring structures across work
    └── gotchas.md             # surprising behaviors in your systems
```

---

## Core rules

### Writing conventions
- All dates in `YYYY-MM-DD` format. Never relative.
- Filenames: lowercase, hyphens, no spaces.
- `raw/` files: timestamped, append-only. Never edit them.
- `wiki/` files: maintained, rewritten. These are the truth.
- `lessons/` files: earned from corrections. Don't draft them — grow them.

### What Claude does in this repo
- **Reads** all of `lessons/` at every session start (`/brain:resume`)
- **Writes** `raw/` during ingest commands
- **Rewrites** `wiki/` to reflect current reality
- **Appends** session logs to `wiki/projects/<slug>/sessions/` at end of each substantive session (only when a project tag exists; untagged sessions are not preserved)
- **Logs** behavioral patterns to `raw/patterns/asks.jsonl` at `/brain:compress` time — infers preferences from repeated asks without requiring manual correction
- **Never** edits `raw/` after initial write
- **Never** deletes files — mark outdated content with a `STALE:` header

### Security rules — enforced before every write to raw/

Before writing any content to `raw/` (daily logs, session blobs, inbox, JIRA snapshots), Claude **must**:

1. **Load security config:** read `~/.config/ai-memory/security.json`. If missing, fall back to `$BRAIN/security.template.json`. Log a warning in the write output: `[WARN] Using template security config — run /brain:setup to generate your personal security.json`.

2. **Apply PII patterns:** run each regex in `pii_patterns` against the content being written. For each match:
   - `action: redact` → replace matched text with the pattern's `replacement` value
   - `action: block` → abort the entire write, output the `message` to the user, skip the file

3. **Enforce field rules:** for each field in `field_rules`, truncate to `max_bytes` and apply `apply_pii_patterns` setting.

4. **Apply global instructions:** before writing `terminal_state_blob` or any free-form terminal output, verify it doesn't contain content listed in `blocked_content_types`. If uncertain, invoke semantic redaction if `semantic_redaction.enabled` is true.

5. **Log violations:** append a one-line entry to today's `raw/daily/YYYY-MM-DD.md` for any redaction applied (format from `on_violation.log_entry`). This creates an audit trail without blocking the write.

6. **Internal email exception:** `@abnormalsecurity.com` addresses are team attribution context and may be stored. All other email addresses must be redacted per the `email_address` pattern.

These rules apply to **all commands** that write to `raw/` — not just `compress`. When in doubt, omit rather than risk storing restricted data.

### Universal memory — automatic preference inference

`raw/patterns/asks.jsonl` is an append-only behavioral pattern log. At every `/brain:compress`, Claude scans the session for implicit preferences across four categories: `code_style`, `output_format`, `tool_workflow`, `communication`. Each detected instance is logged as a JSONL entry with a normalized `key`.

When any key accumulates **≥ 4 occurrences** across sessions, Claude auto-proposes it at the next compress run. User-approved entries land in `lessons/preferences.md` with an inline annotation `<!-- inferred: <key>, N sessions, promoted YYYY-MM-DD -->`.

This is **zero-friction** learning: no `/brain:preserve` required, no manual lesson authoring. Patterns emerge from usage. The 4-instance threshold prevents noise from one-off asks.

`raw/patterns/asks.jsonl` is gitignored (personal data), append-only, and never hand-edited.

### Lessons discipline
Lessons in `lessons/*.md` are the brain's actual memory. They get written when:
1. You correct Claude on something → `/brain:preserve`
2. Claude proposes a lesson at `/brain:compress` and you accept it
3. A behavioral pattern crosses the 4-session threshold → auto-proposed by universal memory (Step 3.5 of compress)

Do not draft lessons from scratch. Do not write "general best practices." Every lesson must trace back to a real incident or a real observed pattern.

### Ticket lifecycle
Open a ticket with `/brain:track`. Close it with `/brain:close-ticket KEY-123`. Never delete raw files — archive them. The "Recently closed" section in `_state.md` caps at 5 entries; older closures live in `raw/jira/_archive/`.

### Session discipline
Every substantive session ends with `/brain:compress`. This:
- Writes a compressed session log to `wiki/projects/<primary-slug>/sessions/` (skipped if no project tag was identified — run `/brain:track` first)
- Proposes review-worthy entries for `wiki/reviews/`
- Flags any lessons worth saving

If you skip this, the work is lost.

---

## Initial setup

For a brand-new clone of this brain template, run `/brain:setup` once. It walks you through identity, GitHub auth, Atlassian MCP auth, JIRA defaults, and writes `brain.config.yaml`.

## Adding a project

The recommended path is **`/brain:track`** — it creates the project inline (with optional JIRA epic, scaffolds files, updates `wiki/projects/index.md`), and tracks the first work item under it in one flow.

Manual fallback if you don't want to use `/brain:track`:
```bash
cp -r wiki/projects/_template wiki/projects/<your-project>
# edit wiki/projects/<your-project>/overview.md
# add a line to wiki/projects/index.md
# create wiki/projects/<your-project>/matcher.yml
```

The active project list is read at runtime from `wiki/projects/`. No CLAUDE.md edit needed.

---

## Two-layer architecture

Brain operates as two complementary layers:

```
brain (this repo)   = historical memory — decisions, lessons, sessions, reviews, JIRA, PRs
aic / abctx layer   = live context — what you're doing right now, per branch, injected silently
```

They share one data path: `raw/daily/` is written by `/brain:compress` (Step 8.7) and read by both `/brain:morning` (to refresh `_state.md`) and the `aic` fast path (to serve pre-computed `inject.json` without calling Claude).

### aic — the context wrapper

Use `aic` instead of `claude` for all interactive sessions. It:
1. Reads `~/.config/ai-memory/<repo>/<branch>.inject.json` if fresh (<4h) — fast path
2. Falls back to `/brain:inject` on-demand if no pre-computed file exists
3. Writes the result to `.claude/CLAUDE.local.md` at repo root (auto-read by Claude Code, never committed)
4. Passes all arguments through to `claude` unchanged

```bash
aic                        # interactive session — context auto-loaded
aic "fix the logout bug"   # one-shot — context prepended silently
aic --no-inject            # bypass injection when you don't want context
```

### Branch wiring

Each project's `matcher.yml` has a `git.branch_patterns` list. Once a branch is wired:
- `/brain:resume` auto-loads that project's context at session start
- `aic` injects the compact state JSON before every prompt

Branches get wired automatically when you run `/brain:track` or `/brain:switch` — one prompt, one click, permanent.

### /brain:inject

New command that outputs a ≤600B JSON blob of current branch task state. Called by `aic`; not intended for manual use. Uses Haiku for speed. Output shape:

```json
{
  "project": "<slug>",
  "branch": "<branch>",
  "last_updated": "<YYYY-MM-DD>",
  "task": { "summary": "...", "next_move": "...", "gotchas": ["..."] },
  "tickets": [{"key": "KEY-1", "title": "..."}]
}
```

---

## JIRA integration

`/brain:ingest-jira` and `/brain:track` use the **claude.ai Atlassian MCP** (`mcp__claude_ai_Atlassian__*`). Cloud ID, account ID, and default project key live in `brain.config.yaml`.

Per-project JIRA ticket matching (parent epic → brain-project) is configured in each project's `wiki/projects/<slug>/matcher.yml` under the `jira:` block.

If you don't have a JIRA MCP, skip JIRA-aware commands. Use `/brain:capture` to paste JIRA content manually.

---

## PR integration

`/brain:ingest-prs` uses the `gh` CLI. Run `gh auth login` if not already authenticated. The default org and your GitHub handle live in `brain.config.yaml`.

Per-project PR matching is configured in each project's `wiki/projects/<slug>/matcher.yml` (epic keys, repos, title patterns, paths). No global mapping file needed.
