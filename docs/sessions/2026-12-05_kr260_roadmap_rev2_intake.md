---
date: 2026-12-05
tags:
  - digital-design
  - kr260
  - vhd
  - roadmap
module: project-plan
status: completed
---

# Session: KR260 Custom-SoC Roadmap (rev2) — Intake & Tooling Setup

## 🎯 Goal & Module Scope
Reference: [[ROADMAP_FIFO_TO_DOOM]] — now superseded as the working plan by
[[kr260_custom_soc_roadmap]] (rev2, frontier-model plan; review corrections
F1–F5, r2F2, r2F3, r2F5 already folded in).

## 📐 Plan Snapshot (what rev2 locks in)
- 6 phases, grand total **375–528 h** with labeled integration buffer;
  schedule math done for 8 / 10–11 h per week over 48 weeks.
- **Phase 0 (new, gate):** KR260 JTAG bring-up — `psu_init` → de-isolate →
  PL0 clock → `pl_resetn0`, blink + ILA + magic AXI-Lite register via `xsdb`.
  Every hardware proof in the plan depends on this loop (V4).
- **Kickoff coding spec:** section 6 — M1.2 `async_fifo` (entity/generics,
  gray-pointer invariants, `set_max_delay -datapath_only` + `set_bus_skew`
  XDC recipe, clock-ratio matrix TB contract). No `set_clock_groups` combo.
- **Key architecture decisions (§9 rev2):** no PetaLinux (R5#0 bare-metal
  stub does psu_init/DP link-train/loader/mailbox); video via PL →
  `dp_live_video_in_*` native PS DP TX (DPDMA = documented fallback);
  PL→DDR via `S_AXI_HP0_FPD` non-coherent; PS→PL regs via
  `M_AXI_HPM0_LPD` @ `0x8000_0000`.
- **Decision D1 (recommended option a):** minimal Zicsr + trap subset
  (mhartid/mstatus/mtvec/mepc/mcause, mret, ecall) so stock `riscv-tests`
  run unchanged; compile with `rv32i_zicsr` ISA string.
- **Week-1 verification items V1–V7** (§10): DP video-in contract, PS port
  list + DDR carve proof, SMMU/clock state, JTAG loop, K26 device facts,
  toolchain/D1 (spike harness proof), GHDL `--std=08` vs Vivado synth subset.
- Framebuffer default: 320x200 CMAP256 (64 KB/page) — 640x480 RGB565 does
  NOT fit double-buffered in K26 BRAM (math in M2.3).

## 🔍 Review Feedback
Already incorporated in the rev2 document itself (corrections annotated
per-item: F1 video re-architecture, F2 FB sizing, F3 CDC constraints,
F4 scope/D1/FILE-layer, F5 naming/phase-0, r2F2/r2F3/r2F5). No new review
run this session.

## 🔀 Decision & User Selection
- User directive (2026-12-05): this roadmap is the current main focus.
  Save the plan, create a helper skill, produce a helper-tools/extensions list.
- Selected Option: **save + skill + list** (all explicitly requested).

## 🛠️ Implementation & Verification Notes
- Files touched: [[kr260_custom_soc_roadmap]] (unchanged, root),
  [[helper_tools]] (new, docs/), session note (this file).
- Helper skill created: `fifo-study-workflow`.
- Environment audit (2026-12-05): agy CLI 1.5.24 ✓, tmux ✓, git ✓,
  Vivado 2025.2 + Vitis on Windows at `/mnt/c/AMDDesignTools/2025.2/` ✓;
  WSL2 Ubuntu 26.04 (12 cores / 15 GB) is MISSING make, ghdl, gtkwave,
  yosys, RISC-V toolchain, spike → install list in [[helper_tools]].
- No RTL or simulation run this session; nothing committed to git.
