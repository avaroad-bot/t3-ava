---
name: debate
description: Structured debate between the current model and a model from another provider (e.g. Codex, Claude Opus, Gemini, or Grok) on one big, hard-to-reverse decision in any project. Use when the user types /debate <question> or asks for an independent second opinion from another model. Independent first answers, cross-examination, both verdicts kept; the user decides.
---

# /debate <question> [--with codex|opus|gemini|grok|both]

Purpose: an independent second opinion before a decision that is hard to reverse, not manufactured agreement. Agreement between two models is not evidence by itself.

**A project's own debate process wins.** If the project has `.claude/skills/debate/SKILL.md` or `.agents/skills/debate/SKILL.md` or its rules file describes one, follow that instead and stop here.

## Before you start
- **Is it big enough?** One decision with named options that is costly to undo: architecture, data source, validation design, adopting a major change, or going live. Each debate is two runs of the other model at high effort; don't debate small things — just decide or ask.
- **Who argues.** Pick a model from a different provider than the current session (call `orchestrator_capabilities` to see configured providers and exact model IDs). Record the exact model and effort in `meta.json`. If a run fails, stop and tell the user; never switch models or providers silently.
- **What they may see.** The other model can read files inside the project checkout, so the brief tells it to stay inside the project and cite what it relies on. Never put secrets in a brief. For sensitive projects, confirm with the user before sending context to a new provider.
- **How it runs.** In T3 Ava, use `delegate_task` with `role: "design"`, `isolation: "worktree"` (its own checkout so a stray edit cannot touch yours), and `mode: "async"`. Follow its `next`; don't poll. Each round is a NEW `delegate_task` with the full brief, never a message into the old thread.
- Commit first anything the other model must see: a worktree starts from the last commit.

## Steps (in order; stop and tell the user if one fails)
1. **Set up.** Directory `<project root>/debates/<UTC yyyymmdd-hhmm>-<slug>/`. Write `meta.json` (question, options, host and opponent models/efforts, start time).
2. **Context, then your own answer, before anything from the other side.** Write `context.md`: facts, numbers (with basis), file paths, costs of each option, and what is already decided. No conclusions, no secrets. Then write `<host>_initial.md`: your position, reasoning, assumptions, and what would change your mind. Seal both with `sha256sum context.md <host>_initial.md > sealed.sha256`. Never edit them afterwards.
3. **Their first answer** (`<name>_initial.md`). Optional progress bar (if `progress` is installed): `progress set debate-<slug> --done 0 --total 2 --name "Debate: <short>" --step "<name> first answer"`. Save the exact brief to `<name>_brief1.md`:
   > You are <name>, one of two AI reviewers in a structured debate with <host model> about a decision in the project at `<worktree/project root>`. Read only inside it. Do not edit, commit, or push anything. Question: <question>. Options: <options>. Context follows. Give your own position: the option you favour (or a better one), your reasoning, the assumptions it rests on, the evidence or test that would change your mind, and where each claim comes from (file:line, data, or reasoning only). Do not try to guess or match what <host model> thinks. Reply in Markdown; your final message is your answer.
   > <context.md>

   Save its final summary verbatim as `<name>_initial.md`.
4. **Your critique** (`<host>_critique.md`): where it is right, where it may be wrong, hidden assumptions on both sides, the real disagreements, and the test or evidence that would settle each. Check its claims about the repo against the files and say which you checked.
5. **Their rebuttal** (`<name>_rebuttal.md`), a new run with `context.md`, both initial answers, and your critique: rebut, correct itself where the critique is right, keep real disagreements, and end with `<NAME> VERDICT:` one of `<host> more convincing` / `<name> more convincing` / `neither adequately supported` / `conditional (on what)`. Never ask for consensus. Update progress bar if used (`--done 1`, then `progress done debate-<slug>`).
6. **Integrity check.** Verify `sha256sum -c sealed.sha256` passes and every brief and answer file exists verbatim.
7. **`final.md`** (plus a short version to the user): QUESTION · OPTIONS · <HOST> POSITION · <NAME> POSITION · AGREED · REAL DISAGREEMENTS · WHAT CHANGED IN CROSS-EXAMINATION · VERDICTS · TEST THAT WOULD SETTLE IT · RECOMMENDED ACTION · CONFIDENCE · DECISION: pending the user.
8. **The user decides.** End your turn with one question (the decision). When they answer, record their decision in `final.md`.

## Integrity rules
No manufactured compromise; keep real disagreements. Distinguish verified code/data claims from reasoning. Do not change the code under debate while it runs. Cancel (`task_cancel`) any run you no longer need.
