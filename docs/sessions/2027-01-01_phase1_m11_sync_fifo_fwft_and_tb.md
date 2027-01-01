---
date: 2027-01-01
tags:
  - digital-design
  - kr260
  - vhd
  - fifo
  - fwft
  - testbench
  - phase1
module: sync_fifo (M1.1)
status: completed
---

# Session: M1.1 `sync_fifo` — 2-Stage FWFT, Self-Checking TB & Book-Chapter Docs

Reference: [[kr260_custom_soc_roadmap]] | [[TODO_phase1]] (Chapter 1 — M1.1) | Companions: [[phase1_fwft]], [[phase1_circular_buffer]], [[phase1_bram_inference]], [[phase1_testbench_guide]]

## Goal & Module Scope

Finish Chapter 1 (M1.1 `sync_fifo`):
- Understand 1-FF vs. 2-FF FWFT over synchronous BRAM from first principles (naming, same-edge read/write safety, `Fmax` data-path pipelining, valid-bit priority, `rd_ptr` placement, `count`, and `empty`).
- Implement the 2-stage FWFT pipeline in `phase1/sync_fifo.vhd` and verify with a self-checking GHDL testbench (`phase1/tb_sync_fifo.vhd`).
- Upgrade Phase 1 explanation docs to a reusable **book-chapter style** and enforce mandatory same-turn Obsidian vault syncing in `.agents/skills/fifo-study-workflow/SKILL.md`.

## Decisions & Architecture

- **Read mode (P1-D1):** **2-stage FWFT** (`mem → ram_q → s1_q → rd_data`) with `ram_valid` and `out_valid`.
  - `s1_rd_en  <= ram_valid       and ((not out_valid) or rd_en);`
  - `ram_rd_en <= (not empty_ram) and ((not ram_valid) or s1_rd_en);`
  - `empty     <= not out_valid;` (stays `'1'` for 2 cycles on wakeup from empty — standard FWFT behavior).
  - `count     <= (wr_ptr - rd_ptr) + ram_valid + out_valid;`
- **Pointer/flag scheme (P1-D2):** Extra-MSB (`ADDR_BITS + 1`) pointers (`wr_ptr`, `rd_ptr`); combinational `empty_ram` and `full_ram` (no misleading `_reg` suffix).
- **BRAM inference rules:** `mem`, `ram_q`, and `s1_q` are **not** reset on `srst` (only pointers and valid bits reset).
- **1-FF vs. 2-FF note:** Documented clearly that 1-FF FWFT (`ram_q` + `ram_valid` + `ram_rd_en`) has **zero bubbles** for a 1-cycle BRAM; Stage 2 (`s1_q`) is a data-path pipeline stage for BRAM $T_{\text{cko}}$ isolation / `DOB_REG=1` support.

## Review Bugs Caught & Fixed During Session

| Issue in `sync_fifo.vhd` | Fix Applied |
|---|---|
| `rd_data_reg` / `empty_reg` / `full_reg` naming | Renamed to `ram_q`, `empty_ram`, `full_ram` (no `_reg` on combinational signals). |
| Undeclared typo `ram_rn_en` | Fixed to `ram_rd_en`. |
| `ram_valid` cleared when `ram_rd_en='0' and s1_rd_en='0'` (dropped data on stall) | Fixed to `elsif (ram_rd_en = '0' and s1_rd_en = '1')`. |
| Extra 3rd data register (`ram_q`, `s1_q`, `s2_q`) with only 2 valid bits | Collapsed to 2 data registers (`ram_q`, `s1_q`) matching `ram_valid`, `out_valid`. |
| `empty <= empty_ram` | Updated to `empty <= not out_valid`. |
| `rd_ptr <= rd_ptr + 1` placed under `s1_rd_en` (would read `mem(0)` twice) | Moved back inside `if (ram_rd_en = '1')`. |
| `count` omitted Stage 1 & Stage 2 words | Added `process_count` summing `(wr_ptr - rd_ptr) + ram_valid + out_valid`. |

*(Optional tiny cleanup left: unused `out_data` signal declaration in `sync_fifo.vhd`.)*

## Implementation & Verification Notes

- **Files created/modified:**
  - `phase1/sync_fifo.vhd` — 2-stage FWFT implemented, reviewed, and commented.
  - `phase1/tb_sync_fifo.vhd` — Basic self-checking VHDL-2008 TB (`TEST 1` reset, `TEST 2` FWFT wakeup, `TEST 3` stall hold, `TEST 4` zero-bubble pop, `TEST 5` read-while-empty guard, `TEST 6` fill/full-guard/drain with `exp_q`).
  - `docs/phase1_fwft.md` — Rewritten with naming cheat sheet, 1-FF & 2-FF SVG diagrams, cycle-by-cycle tables, VHDL snippets, and Q&A.
  - `docs/phase1_testbench_guide.md` (new) — Book-chapter guide to VHDL testbenches, golden rules, `tick`, `exp_q`, GHDL commands, and SVG waveform diagram.
  - `docs/phase1_bram_inference.md` & `docs/phase1_circular_buffer.md` — Upgraded to the same book-chapter style.
  - `.agents/skills/fifo-study-workflow/SKILL.md` — Made same-turn Obsidian vault sync mandatory and codified the book-chapter doc standard.
- **Simulation result:** User ran `ghdl -a/-e/-r --std=08` on `sync_fifo.vhd` + `tb_sync_fifo.vhd` and inspected `tb_sync_fifo.ghw` in GTKWave.
- **No HW proof for M1.1** (per [[TODO_phase1]] — fabric IP, re-proven inside Chapter 2 `async_fifo`).

## Obsidian Vault Sync

- All updated `docs/*.md` mirrored to `/mnt/c/Users/kylie/Desktop/personal_project1/personal_project1/fifo_study/`.
- This session note mirrored to `.../fifo_study/sessions/2027-01-01_phase1_m11_sync_fifo_fwft_and_tb.md`.

## Next Session: Resume Here

- Optional polish on `tb_sync_fifo.vhd` (simultaneous read+write, mid-traffic reset, `DEPTH=16`/`DATA_WIDTH=32`, and a `Makefile` `make sim` target per **P1-D4**).
- Then start **Chapter 2 (M1.2) — `async_fifo`** per [[TODO_phase1]] §2.2 (Gray-code pointers, 2FF `ASYNC_REG` synchronizers, `ram_style = "block"`, `SCOPED_TO_REF` XDC constraints, clock-matrix TB).
- Note: stale `sync_fifo.o` / `work-obj08.cf` housekeeping at repo root (from 2026-12-30) still open whenever user wants to clean up.
