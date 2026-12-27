---
date: 2026-12-06
tags:
  - digital-design
  - kr260
  - phase0
module: phase0 (M0.1 board bring-up)
status: in-progress
---

# Session: Phase 0 kickoff — User LED 1 pin verification + bring-up TODO

## 🎯 Goal & Module Scope
Reference: [[kr260_custom_soc_roadmap]] §2 (M0.1 — KR260 JTAG programming + PS-PL de-isolation loop).
User starts Phase 0 with User Defined LED 1; asked for a step-by-step TODO (steps executed by the user, not Hermes).

## 📐 Verified pin chain (UF1)
- UF1 = net `HPA14_P` → FPGA package pin **F8** (bank 66, `IO_L17P_T2U_N8_AD10P_66`) → SOM240_1 connector **D13**.
- Sources cross-checked: `board_resources/kr260_schematic.pdf` sheet 8 ("08 - WD, LEDs"), `board_resources/Kria_K26_SOM_Rev1.xdc` lines 125–126, K26 SOM Data Sheet DS987.
- Carrier: low-side NMOS switch with gate pull-down; UF1 drives LED DS7; sheet note "Default: OFF / High: ON / Low: OFF" → drive **HIGH** to light.
- Spare: UF2 = `HPA14_N` → E8 → D14 → DS8.

## 🔍 Key findings
- Bank 66 (`VCCO_HPA`) is rated **1.0–1.8 V** (DS987) → I/O standard must be **LVCMOS18**, not LVCMOS33. The roadmap's LVCMOS33 note applies to PMOD/HDIO banks 43–45 (1.2–3.3 V), not to UF1.
- JTAG: on-board FTDI USB2.0 JTAG+UART at **CC J4** (micro-B, cable in kit); CC J3 is direct PC4 JTAG. No extra hardware needed.
- KR260 Vivado board files: available from 2022.1 (Vivado 2025.2 OK) via board store or GitHub/`kria-vitis-platforms` + `set_param board.repoPaths`.
- Roadmap §9.6: after power-cycle the SOM boot chain reloads its own image → re-program PL after boot.

## 🔍 Senior Review Feedback (`agy`)
Reviewed `TODO_phase0.md` rev 1 with **Sentinel** (gemini-4-hydrogen-high) on 2026-12-06; full transcript in `docs/sessions/latest_review.md`. Verdict: "Not safe to execute cold as-is" — pinout/scope accurate, but 2 BLOCKERs + 3 MAJORs:
1. **BLOCKER:** `.xsa` export missing (no `psu_init.tcl` existed at the xsdb step); psu_init alone leaves PS-PL isolated (`psu_ps_pl_isolation_removal` + `psu_ps_pl_reset_config` needed); stock QSPI OS may be live at power-up → halt PS first; `rst -system` after programming wipes the PL.
2. **BLOCKER:** `M_AXI_HPM0_LPD` is full AXI4 — needs AXI SmartConnect bridge, one shared clock net for SmartConnect/slave/ILA, and an Address Editor assignment (mrd must use the assigned address, not a guess).
3. **MAJOR:** ILA/`dbg_hub` clock-stop trap — at Program Device time `pl_clk0` may be stopped; refresh the hw target after psu_init. Added a failure-triage step.
4. **MAJOR:** port naming unified to `uf1`; reset tree wired (`pl_resetn0` + `peripheral_reset` + clk_wiz `locked` → Processor System Reset → `srst`); no manual `create_clock` over auto-derived PS clocks (use `report_clocks`); VCCO_HPA check moved BEFORE the XDC step.
5. **MAJOR:** roadmap V2/V3 PS-IP checks added to the PS-IP step; exit gate now includes WNS/WHS ≥ 0 + reset-tree documentation.
6. **MINOR:** QSPI-flashing risk warning added to V4 fallback (A/B recovery docs; `xmutil load-bit` = safer).
7. **MINOR:** JTAG driver check — confirm the K26 chain appears under `hw_server`, not just Windows COM enumeration.

## 🔀 Decision & User Selection
- LED: **User Defined LED 1 (UF1 / HPA14_P / F8)** — user's choice, pin reading confirmed correct.
- M0.1 proof scope kept per roadmap: blink + ILA + magic RO AXI-Lite register + `xsdb mrd` after `psu_init`.
- Review disposition: **Option A** (user, 2026-12-06) — apply all 7 findings. `TODO_phase0.md` revised to **rev 2, 22 steps** (A1–4 setup incl. VCCO check, B5–13 design incl. SmartConnect/.xsa export, C14–21 hardware loop incl. halt-PS + triage, D22 exit gate).

## 🛠️ Implementation & Verification Notes
- TODO checklist: `phase1/TODO_phase0.md` **rev 2** (22 steps, A–D; agy findings 1–7 applied) + vault sync.
- `phase0/phase0.vhd` intentionally left empty — RTL is the user's task.
- Next: user executes steps 1–4 (board files, project, V5 facts, VCCO_HPA check), then design steps 5–13.