---
date: 2026-12-06
tags:
  - digital-design
  - kr260
  - vhd
  - project-kickoff
module: project-plan
status: in-progress
---

# Session: Project Kickoff — Phase 1 Entry & Journal Discipline

## 🎯 Goal & Module Scope
Reference: [[kr260_custom_soc_roadmap]] (rev2, working master plan).
User directive (2026-12-06): officially start the FPGA project; keep an
ongoing journal of where we are and what was done (this file is the running
log for today; one note per working session per AGENTS.md §5).

## 📐 Where We Were (state carried in from 2026-12-05)
- Roadmap rev2 accepted as master plan; kickoff coding spec = section 6
  (M1.2 `async_fifo`). Phase 0 (JTAG board bring-up) is the hardware gate.
- No RTL written yet; nothing committed (working tree: modified
  ROADMAP_FIFO_TO_DOOM.md + untracked AGENTS.md, docs/, both roadmaps,
  phase1_plan.md).
- `phase1_plan.md` (2026-11-22, pre-rev2) already specs M1.1 `sync_fifo`
  as "Step 1" — predates rev2, needs reconciliation with the rev2 ordering.

## 🛠️ What Was Done Today
- Toolchain re-verified live: make 4.4.1, GHDL 5.0.1 (Ubuntu, GNAT 14.2),
  GTKWave 3.3.126 all INSTALLED in WSL — the 2026-12-05 audit list
  ([[helper_tools]]) is stale on section 2; update pending user approval.
- Git state checked: branch main, 3 commits, no code yet.
- Journal discipline established: progress logged here and updated at each
  milestone.
- User directive (2026-12-06): Obsidian vault lives at
  `C:\Users\kylie\Desktop\personal_project1\personal_project1`; every new
  md/note must be synced there. Vault layout used: `fifo_study/sessions/`
  mirrors `docs/sessions/`, `fifo_study/helper_tools.md` mirrors
  `docs/helper_tools.md`. Backfilled: 2026-12-05 intake note +
  helper_tools.md (user had already placed the roadmap at vault root).

## 🔍 Open Decision (awaiting user)
First coding target, options presented to user:
- A: M1.1 sync_fifo first (existing phase1_plan.md spec) — warm-up,
  then M1.2. (Recommended)
- B: Jump straight to M1.2 async_fifo per rev2 "start coding here".
- C: Phase 0 board bring-up first — requires KR260 connected via JTAG
  to the Windows host (asked user about board availability).

## 🔀 Decision & User Selection
- (pending)

## 🛠️ Implementation & Verification Notes
- No files modified today besides this journal note. No git commits.