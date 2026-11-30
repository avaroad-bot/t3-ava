---
name: xreview
description: Cross-model code review. A model from another provider reviews a diff in its own checkout; you verify every finding against the code, fix small confirmed issues, and bring the rest to the user. Use when the user types /xreview [target] or asks another model to review a diff before merging.
---

# /xreview [target] [--with codex|opus|gemini|grok|both]

Purpose: a reviewer from another model family that does not share your blind spots. Its findings are evidence, not fact: verify each one before acting on it or passing it on.

## Before you start
- **Target.** Default: uncommitted changes plus commits not yet on the main branch. Also accepts a branch (`<branch>` vs main), commit range (`a..b`), or PR number. One review per coherent change.
- **Reviewer.** Pick a top model from a different provider than the current session (check `orchestrator_capabilities` for exact provider and model IDs). Option `both` runs two independent reviewers in parallel. If a run fails, stop and tell the user; never switch models silently.
- **What they may see.** The reviewer can read files inside its worktree checkout. Never put secrets in a brief. For sensitive projects, ask the user before sending code to a new provider.
- **How it runs.** In T3 Ava, use `delegate_task` with `role: "review"`, `isolation: "worktree"`, and `mode: "async"`. Follow its `next`; don't poll.

## Steps
1. **Package the change.** In a temporary scratch folder (`xreview-<slug>/`), write `change.patch` (`git diff <base>` for uncommitted work; `git diff <base>...<head>` for a branch or range), `base.txt`, and `intent.md` (what the change does, why, how it was tested, and any open doubts; no secrets).
2. **Brief** (save verbatim as `brief.md`):
   > You are reviewing a code change in the project at `<worktree/project root>` (base commit `<sha>`). The patch is at `<abs path>/change.patch`; the author's intent is below. You may `git apply` the patch inside your own checkout to run tests, but never commit, push, or touch files outside it. Find correctness bugs first: wrong results, crashes, data loss, races, security holes, broken edge cases, behaviour that contradicts intent, and missing tests for risky paths. Then briefly note real simplifications. Skip style nits. For each finding give: file:line · one-sentence defect · concrete failure scenario · severity (high/medium/low) · confidence (high/medium/low) · how you checked it (ran it / read code / reasoning). If you find nothing serious, say so plainly. Reply in Markdown.
   > <intent.md>

   Optional progress bar (if `progress` is installed): `progress set xreview-<slug> --done 0 --total 1 --name "Review: <short>" --step "<reviewer> reviewing"`.
3. **Verify every finding yourself** against the code. Mark each `CONFIRMED`, `PLAUSIBLE`, or `REJECTED` (with file:line proof). Save the reviewer's reply verbatim as `<name>_review.md` and your verdicts as `verdicts.md`. Close the progress bar if used (`progress done xreview-<slug>`).
4. **Act.** Fix small `CONFIRMED` findings yourself (do not spawn another delegate for small fixes). Bring bigger changes, design questions, and `PLAUSIBLE` items to the user. For substantial fixes, run at most one re-check via a NEW `delegate_task` (never `t3_thread_send` into the old review thread).
5. **Report** to the user with a short table (finding · severity · verdict · action taken), what you checked, and the models/runs used. Cancel (`task_cancel`) any leftover tasks.
