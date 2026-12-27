---
date: 2026-12-06
tags:
  - digital-design
  - kr260
  - vhd
  - phase0
module: phase0 (blink bring-up) / phase1 sync_fifo fragment
status: in-progress
---

# Session: Phase 0 code review + formatter setup (progress snapshot)

## 🎯 Goal & Module Scope
Reference: [[kr260_custom_soc_roadmap]] (rev2, repo root) — M0.1 board bring-up.
User asked for a review of `phase0/phase0.vhd`, `phase1/desing_1.vhd`, `phase1/sync_fifo.vhd`.
Key fact from user: **the design clock (pl_clk0 from the PS block design) is 100 MHz.**

## 🛠️ Done this session
1. **VS Code VHDL formatting set up** (Option B chosen by user):
   - Created `/home/kylie/repos/fifo_study/.vscode/settings.json` (untracked, not committed):
     `[vhdl]` → defaultFormatter `teros-technology.teroshdl`, `editor.formatOnSave: true`,
     `*.vhd`/`*.vhdl` → vhdl association.
   - TerosHDL 7.0.3 (installed WSL-side via Remote-WSL) uses its built-in standalone
     formatter backend by default — no extra installs. Upgrade path: VSG (`pip install vsg`).
   - clang-format does NOT support VHDL (user's original question).
2. **agy Sentinel review of phase0/phase1 code** — ran in tmux window `agy-review`,
   model `gemini-4-hydrogen-high`, full transcript in `docs/sessions/latest_review.md`.
   NOTE: `latest_review.md` was overwritten by this review (docs/ is untracked; the older
   TODO-rev2 review content is lost — only its last lines remain in tmux scrollback).
   Dated archive of findings below so they survive future overwrites.

## 🔍 Review findings (agy Sentinel, cross-checked by Hermes)

**Verdict: NOT synthesizable/programmable today.**

### Blockers
- **B1 Multi-driven outputs** — `phase0/phase0.vhd:49-50` drive `leds(1)`/`pmod_out`
  concurrently, while the process drives `leds<="00"`/`pmod_out<="0000"` at `:58-59`
  (reset branch). Vivado Synth 8-6859; sim resolves to 'X' after reset.
  Fix: delete lines 58-59 (counters already reset to 0).
- **B2 No XDC in `phase0/`** + top port is `leds(1 downto 0)` instead of spec'd single
  `uf1` (TODO step 7). Unconstrained ports → bitstream DRC fail (NSTD-1/UCIO-1).
  `leds(0)` never driven in normal operation.
  Fix: XDC with `PACKAGE_PIN F8` + `IOSTANDARD LVCMOS18` (bank 66 VCCO_HPA 1.0–1.8 V,
  NEVER LVCMOS33); reduce output to `uf1`.
- **B3 `phase1/sync_fifo.vhd` does not compile** — `downbto` typos (lines 4, 7), no
  library/entity/architecture, no generics, interface misses `wr_en`/`rd_en`/`count` and
  misnames ports vs roadmap M1.1 spec (`clk, srst, wr_en, wr_data, full, rd_en, rd_data,
  empty, count`; generics `DATA_WIDTH`, `DEPTH`).

### Major
- **M4 Raw `pl_resetn0` used as async reset** (`desing_1.vhd:46,56` → `phase0.vhd:51-53`).
  TODO step 10 requires Processor System Reset → synchronous active-high `srst`.
  Also: until the psu_init/isolation-removal sequence (TODO step C16) runs, `pl_resetn0`
  stays asserted — design will NOT blink at first programming (expected).
- **M5 ILA `probe0` taps `pmod_out`** (fast counter nibble, ~390 kHz–6 MHz) instead of the
  blink net — wrong signal for proof item 2 (TODO step 19). Wrapper misnamed/misplaced
  (`phase1/desing_1.vhd`; should be `phase0/design_1_wrapper.vhd`). Magic AXI-Lite slave
  (steps 8–9) not visible at wrapper boundary — must exist inside `design_1`.

### Minor / Nit
- **m6** Off-by-one divider: counts 0..25,000,000 → 25,000,001-cycle ticks (harmless on
  LED; matters for M1.3 UART baud).
- **m7** Dead `led1_signal` (toggles, never read); undriven `leds(0)`.
- **m8** 32-bit `clk_div_counter1` where 25 bits suffice; copy-paste comments ("32-bit"
  on 2-bit/8-bit counters); `pmod_out` comment says "lower 4 bits" but slices (7 downto 4).

### Clock math (verified, 100 MHz)
- `x"017D7840"` = 25,000,000 exactly → `clk_div_counter2` ticks at 4 Hz.
- `leds(1)` = `counter2(1)` = bit 1 of a 4 Hz counter → **1 Hz, 50% duty square wave**.
  Coincidentally meets the TODO's ~1 Hz blink spec, but only by accident of the 2-bit
  counter; the intended signal (`led1_signal`, 2 Hz) is dead code.

## 🔀 Decision & User Selection
**PENDING — user closed the session without choosing.** Options presented:
- **Option A (Recommended):** fix phase0 to spec — single-driver outputs, ports
  `clk`/`srst`/`uf1` with synchronous reset, delete dead code, counter sizing, add
  `phase0/phase0.xdc` (F8, LVCMOS18), rework wrapper as `phase0/design_1_wrapper.vhd`
  with `probe0` tapping `uf1`. proc_sys_reset + ILA + magic slave are block-design (GUI)
  items — Hermes gives exact steps, does not edit the .bd. sync_fifo untouched until M1.1.
- **Option B:** minimal unblock — delete lines 58-59, add XDC, blink today; defer renames.
- **Option C:** Option A + full M1.1 sync_fifo (entity + self-checking GHDL TB) now.

## ▶️ Next session: resume here
1. Ask user which option (A/B/C) — see above.
2. Implement chosen option; run GHDL syntax check if feasible (ghdl not yet installed —
   apt candidates pending per `docs/helper_tools.md`).
3. User does BD work in Vivado on Windows (proc_sys_reset, ILA probe retap, magic slave),
   then continues TODO_phase0.md steps C14+ hardware loop.
4. Log outcome in a new dated session note; sync to vault.

## Files touched this session
- Created: `.vscode/settings.json` (repo, untracked)
- Overwritten: `docs/sessions/latest_review.md` (agy review transcript — current content
  is the phase0/phase1 review)
- Created: this note + vault copy
