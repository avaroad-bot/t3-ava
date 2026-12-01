---
name: save-chat
description: Save a chat, or just a highlighted / pasted part of one, into an Obsidian vault or Markdown notes folder (default ~/ai-memory or $AI_MEMORY_VAULT) as permanent memory, organized by area and project. Use when the user types /save-chat, "save this chat to Obsidian", "put this in my vault / AI memory", asks to save another chat by link or title, or quotes/pastes part of a chat and says "save this". Also use to look things up: "what did we decide about X" can be answered from the vault.
---

# /save-chat [chat link | thread id | Claude session id] [--title "..."]

Saves full chats or highlighted excerpts as clean, searchable Markdown notes in your vault (default `~/ai-memory`, or override with `$AI_MEMORY_VAULT` / `--vault DIR`). Everything is handled by `save-chat-note` (installed from `scripts/save-chat-note` into `~/bin/save-chat-note`); your job is writing a sharp summary.

## Saving a full chat

1. **Pick the chat:**
   - No argument: this chat. In T3 Ava / T3 Code that uses `$T3CODE_THREAD_ID` (`--t3`); in Claude Code it uses the newest session for the current folder (`--claude`).
   - A T3 thread link (`t3-thread://v2/<env>/<id>`) or thread ID: `--t3 <id-or-link>`.
   - A Claude session UUID or `.jsonl` path: `--claude <id-or-path>`.

2. **Check where it will land:**
   - Run `save-chat-note <source> --print | head -5` to see the planned note path and `Area/Project`.
   - Routing is controlled by `<vault>/_Rules/Sorting.md`, using one line per project folder (most specific path wins):
     ```markdown
     - `~/projects/my-app` -> Work/My App
     - `~/notes/research` -> Research/General
     ```
   - Unmapped folders go to `Inbox/Unsorted`. If a chat lands in `Inbox`, mention it and offer a one-line rule for `_Rules/Sorting.md` instead of inventing a new area.

3. **Write a short, scannable summary** to a temporary file for someone with zero memory of the chat:
   - **What it was about** (one line)
   - **Decided** (include the user's reasons, quoting short phrases when helpful)
   - **Results** (key numbers or outcomes, with their basis and whether verified)
   - **Built or changed** (files, services, commits, where things live)
   - **Open / next step** (exact current state)

   Keep it easy to read in Obsidian: a bold line per section, short bullets (one idea each, at most two lines, no nested bullets), and put file paths or references in a **Pointers** line at the end rather than cluttering every bullet. `save-chat-note` automatically spaces paragraphs and bullets cleanly.
   - For the current chat, summarize directly from context.
   - For another chat, read it first with `--print` (in pieces if long).
   - **Never put passwords, API keys, tokens, or secrets in the summary.**

4. **Save:**
   - Run `save-chat-note <source> --summary-file <file>`. It outputs JSON with the note path, area, project, and message count.
   - Re-saving the same chat updates the note in place and preserves the user's `## My notes` section.

5. **Confirm in one or two lines:** state the `Area/Project` and note filename.

## Saving only part of a chat (highlights)

Use this when the user quotes or pastes part of a chat with `/save-chat` ("save this", "save just this part").

- **T3 quote:** when the user selects text and quotes it in T3, their message includes `[Assistant quote](t3-citation://v1/...)` links. Pass each link verbatim: `save-chat-note --citation '<link>'` (repeat `--citation` for multiple quotes). The link carries the excerpt, user remark, and source thread.
- **Pasted text:** write the exact pasted text to a temporary file and run `save-chat-note --t3 --quote-file <file>` (or `--claude --quote-file <file>`). Pass another chat ID if filing under a different thread.
- **Described excerpt** ("save your last answer", "save the part about caching"): copy that text verbatim from the chat into the temp file; do not paraphrase.
- Add `--title "<short title>"` and `--comment "<user's remark>"` when helpful.
- Each highlight is saved as its own note in `<Area>/<Project>/Highlights/`, linked back to the full chat note if one exists, and indexed under `<Area>/<Area>.md`. Report where it went in one line.

## Looking up past decisions

When the user asks "what did we decide about X" or "check my vault for Y":
1. Search the vault (`grep -ril` in `$AI_MEMORY_VAULT` or `~/ai-memory`).
2. Read the matching notes' `## Summary` sections first before opening full transcripts.
3. Answer concisely and name the note(s) the answer came from.

## Rules

- `save-chat-note` opens T3's SQLite database strictly read-only and never writes outside the vault. Never edit T3's database directly.
- Never edit or delete the user's `## My notes` section or any user-owned inbox/notes folders.
- Scrub secrets before saving; never store credentials, keys, or tokens in vault notes.
