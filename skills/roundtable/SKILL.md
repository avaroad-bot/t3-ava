---
name: roundtable
description: Open discussion between several models in one chat. The current model moderates (and takes part unless told not to); models from different providers speak in rounds, each seeing the full transcript, and their replies are posted verbatim. Use when the user types /roundtable <topic> or asks several models to discuss or brainstorm a topic. For one hard-to-reverse decision with a fixed format, use /debate instead.
---

# /roundtable <topic> [--with codex,opus,gemini,grok,...] [--rounds N] [--moderate-only] [--pause]

Purpose: several models discussing back and forth in one chat, each answering what the others said. Not a vote and not a consensus machine: the summary preserves real disagreements.

## Setup
- **Speakers.** Call `orchestrator_capabilities` to pick configured models across providers (omit any speaker that is already the host model). `--moderate-only`: you do not argue, only run rounds and summarize.
- **Rounds.** Default 3; more only if the user asks (state the cost first). Stop early when nobody changes position and nobody raises anything new, or when the user says stop.
- **Needs T3 Ava** (`delegate_task`).
- **What they may see.** Speakers can read files inside the project. Never put secrets in a brief. For sensitive topics, confirm with the user before sending context to a new provider.
- **Files.** Store transcripts in `<roundtable dir>/<UTC yyyymmdd-hhmm>-<slug>/` (default `~/roundtables/`, outside any git repo unless the user asks otherwise): `meta.json` and `transcript.md`.
- Optional progress bar (if `progress` is installed): `progress set rt-<slug> --done 0 --total <rounds> --name "Roundtable: <short>" --step "round 1"`.

## Each round
1. **Your own turn first** (unless `--moderate-only`): write it to `transcript.md` before dispatching the other speakers, so you see only earlier rounds, just like them.
2. **Dispatch every other speaker at once**: one NEW `delegate_task` each (never `t3_thread_send` into an old thread), `role: "research"`, `mode: "async"`, `isolation: "worktree"` when inside a git repo (else `"shared"`), `title: "Roundtable <slug> r<N>: <name>"`, and this brief:
   > You are <name> (<model>) in a roundtable with <other names and models>, moderated by <host model>, on: <topic>.
   > [If code is involved: the project is at `<path>`; read inside it only.] Do not edit, commit, or push anything.
   > Below is the full transcript so far. This is round <N> of <max>. Reply to the others by name: say where you agree, where you think someone is wrong and why, and what you now think. Change your mind openly when an argument is better; don't agree just to agree. Cite where factual claims come from (file:line, data, or reasoning only). At most ~400 words. End with two lines: `POSITION: <one sentence>` and `CHANGED: yes|no (<what changed it>)`.
   > <transcript.md>
3. **When they return** (follow `next`; don't poll), append each reply verbatim under `### Round N · <name> (<model>)` and show the round to the user. If a speaker fails or times out, record `<name>: no reply (<error>)` and continue without silently swapping models. Update the progress bar if used.
4. **Between rounds.** If the user adds input, append it under `### User` so every speaker sees it next round. With `--pause`, ask "Next round?" and wait; otherwise start the next round automatically.

## Ending
Write a concise `## Summary` (and share it with the user): TOPIC · SPEAKERS · WHERE EACH ENDED · AGREED · REAL DISAGREEMENTS · WHAT CHANGED AND WHY · CLAIMS CHECKED · OPEN QUESTIONS. Label your own position as `<host model> (a speaker)` if you participated. Close the progress bar if used (`progress done rt-<slug>`) and cancel any leftover tasks.
