---
name: handoff
description: Hand a long T3 Ava chat off to a fresh thread on the same model — write a concise, secret-free HANDOFF.md, launch a new thread in the same project (and worktree, if any), and archive the old one. Use when the user types /handoff, "hand off", "fresh chat", or "restart this chat", and use /handoff resume [path] in a new thread to pick up cleanly.
---

# /handoff [resume [path]]

Two modes: `/handoff` (default) writes `HANDOFF.md` and opens a fresh thread; `/handoff resume [path]` picks up from an existing handoff file.

Use this when a chat's context window is getting full (around 40–60%) or before closing/restarting a long thread. Only launch a new thread automatically when the user asked for the handoff in this chat.

## Writing and handing off (`/handoff`)

1. **Check the facts first (never rely on memory):**
   - Current thread ID and title: `t3_thread_list` (`currentThreadId` and its row).
   - Project and workspace root: `t3_project_list` (match `projectId` to get `workspaceRoot`).
   - Working folder (`pwd`): if it differs from `workspaceRoot`, this thread is in a git worktree and the new thread must stay in that same worktree.
   - Repo state: `git status --short` and `git log -5 --oneline` in the working folder.
   - Live work: any running background jobs, systemd services, `~/.progress/*.json` bars, or delegated child threads (`t3_thread_list` with `includeSubagents: true`, matching `parentThreadId`).

2. **Choose the handoff file path:**
   - Default path: `<working folder>/HANDOFF.md`.
   - If `HANDOFF.md` already exists:
     - Same thread title: move the old file to `.handoff/HANDOFF-<UTC timestamp>.md` first (keep anything still true) and write the new `HANDOFF.md`.
     - Different thread title: leave it alone and write `HANDOFF-<short-title-slug>.md` beside it.
   - Ensure `.handoff/` and handoff files are git-ignored; never commit a handoff file unless asked.

3. **Write the handoff** — concise, plain, and complete enough for a fresh session with zero memory of this chat:
   ```markdown
   # Handoff: <project> (<UTC date time>)
   Session: <thread id> · title "<title>" · project "<project>"
   Restart: folder `<folder>` · first message `/handoff resume <absolute path of this file>`

   ## Role and goal
   What this session owns and which rules files to read first (e.g. AGENTS.md).

   ## Where we are
   Current item, what is done, what is half-done. One line per step.

   ## Results so far
   Key facts and numbers, each with its source (file, commit, or command) and whether verified.

   ## Running now
   Background tasks, services, progress IDs, or child delegates: how to check each and whether it survives closing this thread.

   ## Uncommitted changes
   Changed files and whether to commit, finish, or discard them.

   ## Decisions and user preferences
   Choices made in this chat that are not already in repo docs (with reasons).

   ## Rejected approaches
   Dead ends tried and why they were dropped so the next thread does not repeat them.

   ## Next step
   One concrete next action and how to know it is done.

   ## Open questions for the user
   At most three real questions (or "none").

   ## Pointers
   Key files, scripts, commits, and docs as absolute paths.
   ```
   **Never write secrets** (passwords, API keys, tokens, cookies, signed URLs, or raw credential logs) into the handoff; note where they are stored instead.

4. **Rename this thread first** so two live threads never share a title:
   - Call `t3_thread_update` (omit `threadId` for this thread) with `action: "rename"` and `title: "<original title> (handed off)"`.

5. **Launch the fresh thread** via `t3_thread_launch`:
   - `title`: original title
   - `clientRequestId`: `"handoff-<this thread id>"` (reuse on retry so retries never create duplicates)
   - Omit `projectId`, `modelSelection`, and modes so the new thread inherits this project, model, and permissions automatically.
   - If working in a git worktree (`pwd` != `workspaceRoot`), pass `workspaceStrategy: { type: "existing_worktree", worktreePath: "<folder>" }`.
   - `message`: `"/handoff resume <absolute path of handoff file> — also check old thread <this thread id> and archive it if idle and not yet archived."`
   - If launch fails, rename this thread back and tell the user.

6. **Close cleanly:**
   - Reply with one short summary naming the next step and the new thread's verbatim `link`.
   - As the very last tool call, archive this thread with `t3_thread_organize` (`action: "archive"`, omit `threadId`) — **unless** a delegated child thread or session-tied background job is still running (if so, leave this thread idle and say why).

## Resuming (`/handoff resume [path]`)

1. Read the named handoff file (or `<folder>/HANDOFF.md` if omitted) plus any rules files it references.
2. Verify current state before acting (`git status --short`, check any listed running jobs or child threads).
3. If the handoff names the previous thread and it is still unarchived and idle, archive it via `t3_thread_organize`, then continue from **Next step**.
