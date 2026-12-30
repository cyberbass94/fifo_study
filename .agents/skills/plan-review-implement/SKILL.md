---
name: plan-review-implement
description: "Use for feature work: plan, review, implement, test, log."
---

# Plan -> Review -> Implement (Antigravity)

Default pipeline for any feature, module, or testbench task. Aligns with `AGENTS.md`; where they conflict on hardware work, `AGENTS.md` wins.

## Step 1 — Draft the Plan

- Read the task spec and every file it will touch (`read_file`, `run_command` search) before writing anything.
- Draft a concise technical plan: interfaces (generics/ports/parameters), internal state (registers, counters, FSMs), corner cases (e.g. full/empty, simultaneous read+write, reset behavior), and the test approach.
- Present the full plan in chat. Do NOT edit code yet.

## Step 2 — Interactive Review Cycle

Ask for the review mode with `ask_question` when choosing between review paths:
- **Self-critique:** Critique the current plan against the spec and corner cases, apply fixes, and present the revised plan.
- **Subagent review:** Invoke `invoke_subagent` (`TypeName="research"` or `"self"`, `Model="pro"` for CDC/clocking/KR260 hardware-consequence decisions, `Model="inherit"` for routine checks) with the Reviewer Rubric from `AGENTS.md`. Report the critique and present options.
- **Manual review:** Stop calling tools and wait for the user's edits or explicit approval.

Iterate until the user explicitly approves.

## Step 3 — Implement (Only When Approved / Requested)

- Note: In `fifo_study`, the user implements project RTL, testbenches, and block designs themselves unless they explicitly ask the agent to write code.
- When authorized to edit, execute only the approved plan: no drive-by refactors, renames, or reformatting.

## Step 4 — Test & Verify

- When asked to run simulation/tests, run GHDL (`--std=08` analyze + elaborate + run) via `run_command`.
- Report exact observed output; never fabricate or extrapolate test results.

## Step 5 — Log Session

- Write or update the Obsidian session note under `docs/sessions/YYYY-MM-DD_<title>.md` per `AGENTS.md` §5.

## Guardrails

- No `git commit` / `git push` unless the user explicitly orders it.
- Never fabricate test results; report blocked runs as blocked.
