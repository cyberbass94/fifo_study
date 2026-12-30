---
date: 2026-12-30
tags:
  - digital-design
  - kr260
  - vhd
  - phase1
  - documentation
module: phase1 (workbook + tooling docs)
status: completed
---

# Session: Phase 1 Workbook rev 1.7, AGENTS.md Generalization & Phase-1 Learning Notes

Reference: [[kr260_custom_soc_roadmap]] | [[TODO_phase1]]

## Goal & Module Scope

Capture a day of documentation/tooling work done with Antigravity CLI assistance, and record the state of the Phase 1 workbook and the first RTL file (`sync_fifo`). No RTL verification was run this session (review-mode discipline: code reading only).

## What Changed Today (verified via git status + file mtimes)

| Item | State |
|---|---|
| `AGENTS.md` | Rewritten: agent-agnostic "Agent Guidelines". Review via `invoke_subagent` (native Antigravity subagents replace the tmux + `agy` CLI loop); project skills discovered in `.agents/skills/`; user-implements-code and review-mode (no GHDL unless asked) rules formalized; vault-sync section kept; options template de-emojified. |
| `.agents/skills/` (new, untracked) | Workspace skill copies for Antigravity: `fifo-study-workflow` (adapted: native subagent review, `phase0/TODO_phase0.md` path fix) + `plan-review-implement`. |
| `docs/helper_tools.md` | Tool status table corrected: make 4.4.1 / GHDL 5.0.1 / GTKWave 3.3.126 now "installed & verified" in WSL (stale "install now" section removed); `.agents/skills` row added; yosys + vsg listed as optional. |
| `phase1/TODO_phase1.md` | **rev 1.7**: retitled "Phase 1 Workbook"; restructured book-style — Prologue (system map), Chapters 1–5 each with Lesson → Schematic → End-of-Chapter Project → Review; milestone IDs (M1.x) renamed to chapter references (Ch1–Ch5) throughout. Content matches vault copy. |
| `docs/phase1_circular_buffer.md` (new) | Learning note: circular buffer, wrap-around ambiguity, extra-MSB ("lap bit") fix, exact VHDL pointer/flag expressions, `wr_ptr - rd_ptr` across wrap, power-of-2 DEPTH rationale. |
| `docs/phase1_fwft.md` (new) | Learning note: why BRAM's 1-cycle read latency forces a 2-stage FWFT prefetch pipeline (Option A), the two control signals, cycle-by-cycle walkthrough. |
| `docs/phase1_bram_inference.md` (new) | Learning note: BRAM vs LUTRAM vs FF inference decision tree (inline SVG); 4 rules for clean SDP BRAM inference; why resetting `mem` kills BRAM inference (no bulk-clear hardware → forced FDRE fallback); `ram_style="block"` for small depths. |
| `phase1/sync_fifo.vhd` (new, WIP) | User's first Phase-1 RTL: `DATA_WIDTH`/`DEPTH` generics, extra-MSB pointers (`ADDR_BITS+1`), combinational empty/full, `count` port, `process_write`, `process_read` (registered read into `rd_data_reg`), and an **empty `process_fwft_out` stub** — FWFT output stage not yet implemented. |

## Vault Sync Result (bidirectional check, 2026-12-30)

- Pulled back from vault: **nothing** — vault `TODO_phase1.md` content is identical to repo rev 1.7 (vault copy additionally carries Obsidian frontmatter); all session notes identical.
- Pushed to vault (`.../personal_project1/fifo_study/`): this session note → `sessions/`, updated `helper_tools.md`, new `phase1_bram_inference.md`. (`phase1_fwft.md` + `phase1_circular_buffer.md` were synced earlier in the day and verified identical.)
- Not mirrored (convention: notes only): `sync_fifo.vhd`, `.agents/`, `AGENTS.md`.

## Open Items / Housekeeping

- [ ] Stale GHDL artifacts at repo root: `sync_fifo.o` + `work-obj08.cf` (analyzed 19:27, before the 19:43 edit of `sync_fifo.vhd`). Remove or move into `phase1/` and/or add to `.gitignore` — user decision.
- [ ] Hermes-side skill `fifo-study-workflow` (~/.hermes/skills) has diverged from the repo's `.agents/skills/fifo-study-workflow` copy (agy/tmux review loop vs `invoke_subagent`). Decide whether to reconcile — user decision.
- [ ] `AGENTS.md` + `.agents/` are uncommitted; commit at user's order only.

## Next Session: Resume Here

- Implement the FWFT output stage in `phase1/sync_fifo.vhd` (`process_fwft_out` is an empty stub) per the 2-stage prefetch design in [[phase1_fwft]]; keep BRAM-inference rules from [[phase1_bram_inference]] (never reset `mem`).
- Then: self-checking `tb_sync_fifo.vhd` per [[TODO_phase1]] Chapter 1 end-of-chapter project.