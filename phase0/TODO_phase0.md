# Phase 0 (M0.1) TODO — KR260 board bring-up, User Defined LED 1

Date: 2026-12-06 — **rev 2.1** (rev 2: agy Sentinel review findings 1–7 applied, full review: `docs/sessions/latest_review.md`; rev 2.1 on 2026-12-26: post-review decisions D1–D6 applied, file moved `phase1/` → `phase0/`)
Board: Kria KR260 (K26 SOM, XCK26-SFVC784-2LV-C/I)
Scope: `kr260_custom_soc_roadmap.md` §2 — M0.1 "KR260 JTAG programming + PS-PL de-isolation loop"
LED choice: **User Defined LED 1 (UF1) = HPA14_P** (verified, see below)

Note: RTL is yours to write. `phase0/phase0.vhd` now exists (updated 2026-12-26) and **analyzes cleanly under GHDL 5.0.1 (`--std=08`)**; port names are kept as written — decision D1 below.
Hardware needed beyond what the kit already includes: **nothing** (12V PSU, USB A-to-micro-B cable, PC — all in the box).

---

## Status & decisions (2026-12-26 — review session, user implements)

- **D1 — port naming (step 7):** RTL names kept as written: `clk`, `leds(1 downto 0)`, `pmod_out(3 downto 0)`, `resetn` (active-low, from PS `pl_resetn0`). User rationale: naming matches the Vitis/BD flow better; the earlier `clk`/`srst`/`uf1` spec is superseded. The ≈1 Hz blink for UF1/F8 is `leds(1)` (= `clk_div_counter2(1)`, 1 Hz, 50% duty); `leds(0)` = `led1_signal` toggles at 2 Hz. XDC/BD must map `leds(1)` to F8.
- **D2 — reset (step 10):** reset comes from the PS — basic MPSoC setup takes clock and reset from the processor PLLs; `pl_resetn0` → 2FF sync in RTL (done in `phase0.vhd`). Processor System Reset ("reset wizard") + Clock Wizard to be added in the BD later.
- **D3 — clocking/wrapper (steps 6/8):** user will add Clock Wizard and reset wizard in the block design (Vivado, Windows). Wrapper `desing_1.vhd` to be renamed/regenerated (`design_1_wrapper.vhd`) when the BD is final.
- **D4 — ILA (step 9):** ILA lives in the block design; probe/pin connections set there. Tap the ≈1 Hz blink net (`leds(1)`), not `pmod_out`.
- **D5 — XDC (step 11):** will come later, created in Vivado. F8 + LVCMOS18 facts stand; the example below now uses D1 naming.
- **D6 — block design (steps 5–10):** in progress in Vivado on Windows.
- **D7 — ILA tap (supersedes D4 tap advice):** user intentionally ILA-taps the divided clocks — `pmod_out` = `counter_pmod(7:4)` ≈ 100 MHz /32…/256 (≈3.1 / 1.6 / 0.8 / 0.4 MHz) + clk_wiz `locked` on probe[4]. Rationale: a 1 Hz blink capture would need a huge ILA buffer; MHz-range toggling is the practical liveness proof; the blink itself is proven visually (UF1). Proof-2 criterion updated accordingly.
- **D8 — reset rework (20:40 netlist):** `push_button_resetn` removed (no button/switch available on the board). `clk_wiz.reset` ← NOT(`pl_resetn0`) via util_vector_logic inverter (active-high wizard reset from active-low PS reset — correct). proc_sys_reset: `ext_reset_in` ← `pl_resetn0` direct, `aux_reset_in` tied to '1' (inactive); user verified both IP polarity configs = active-low. `peripheral_reset` now unconnected (old clk_wiz feedback loop gone).
- **RTL status:** compile blockers from the 2026-12-26 review are FIXED by the user — single architecture, 28-bit constant + counter widths match, GHDL analyze clean. Remaining nits: stale "32-bit" comments at `phase0.vhd:42–45` (vectors are 28/28/2/8 bits); comment at `:59` says "LOWER 4 bits" but slices `(7 downto 4)`.
- **Git:** push deferred — user commits when "all good". No commits made by Hermes.

### BD + wrapper review (2026-12-26 20:18, Hermes direct code review) — open actions
- **A. Reset polarity — verify first in Vivado:** `pl_resetn0` and `push_button_resetn` are active-low into `ext_reset_in`/`aux_reset_in` (`design_1.vhd:106,109`). `proc_sys_reset_v5_0` ships with both polarity generics = 1 (active-high; verified in Vivado 2025.2 `component.xml` defaults). If unchanged in IP customization the reset tree is INVERTED → phase_0 held in reset → LED never blinks. Set External + Auxiliary Reset Active Polarity to active-LOW, regenerate. (BD port polarity attributes only affect DRC checks, not IP behavior.)
- **B. Wrapper type mismatch (synthesis blocker):** `rstn_signal : std_logic` (`desing_1_wrapper.vhd:25`) vs `design_1.pl_resetn0 : std_logic_vector(0 to 0)` (`design_1.vhd:18`, mapped at wrapper `:48`). Either make the BD port scalar `std_logic` + regenerate, or declare `rstn_signal : std_logic_vector(0 to 0)` and use `rstn_signal(0)`.
- **C. ILA wrong tap (blocks proof 2):** probe = {clk_wiz locked, pmod_out[3:0]} (`design_1.vhd:117-123`) — pmod_out ≈ 390 kHz–3.1 MHz at ~100 MHz clock, not the 1 Hz blink. Route `leds(1)` into the BD as a probe input (D4 / step 9).
- **D. Reset-tree nits:** `dcm_locked` tied to '1' (`design_1.vhd:108`) — feed clk_wiz `locked` instead (PG164); `clk_wiz.reset` driven by `peripheral_reset` (`:101`) restarts the clock on every reset event — tie to GND unless intentional.
- **E. AXI path missing (blocks proof 3):** no SmartConnect / magic AXI-Lite slave / HPM0_LPD route (numBlks=5) — step 8 still ahead; `mrd` proof needs it.
- **F. `push_button_resetn` drive undecided:** floating input = unpredictable aux reset; tie off or wire a real button (XDC). Nits: filename still `desing_` typo; wrapper header stale (Dec 6) — regeneration will overwrite hand edits.

### Review round 2 (2026-12-26 20:45, re-check of the 20:31–20:42 files)
- **A (polarity): closed per user** — IP polarity configs verified active-low for ext+aux; reset wiring reworked (D8). Caveat kept: a netlist cannot show IP generics — if a no-blink ever happens, re-check the IP customization dialog first (BD port attributes are DRC metadata only).
- **B (rstn type): FIXED** — wrapper now `rstn_signal : std_logic_vector(0 downto 0)` + `resetn => rstn_signal(0)`. Optional cosmetic: the netlist port range is `(0 to 0)`; lengths match so Vivado should accept — align the direction only if synthesis complains.
- **C (ILA tap): closed by decision D7** (divided clocks + locked, not the blink).
- **D (reset-tree nits): clk_wiz.reset feedback replaced** with the inverter from PS reset ✓. `dcm_locked` still tied to '1' (`design_1.vhd:118`) — optional: feed clk_wiz `locked` so de-assertion waits for clock lock; impact here is minor because `slowest_sync_clk` IS the restarting wizard clock (no edges → de-assertion self-stalls until the clock resumes).
- **E (AXI path): still open** — BD has no SmartConnect / magic AXI-Lite slave / HPM0_LPD route (numBlks=6 now, the 6th is the inverter). Step 8 ahead; needed for proof 3 (`mrd`) + .xsa export.
- **F (button): removed ✓.** Top level is now `leds(1 downto 0)` only — XDC (step 11) needs F8→`leds(1)` AND E8→`leds(0)`, LVCMOS18. Both are MANDATORY: two driven top-level outputs each get an OBUF; a missing PACKAGE_PIN/IOSTANDARD fails `write_bitstream` (UCIO-1/NSTD-1) — round-3 Sentinel review corrected the earlier "optional" wording. No button pin anymore.
- `phase0.vhd`: content unchanged (re-save only); nits remain (user's call).
- **Verdict: design coherent.** Reset tree polarity-correct end-to-end: PS '0' → inverter holds clk_wiz in reset + aresetn '0' holds phase_0; PS '1' → wizard re-locks, de-assertion syncs on the wizard clock, phase_0 releases → 1 Hz blink. Remaining: step 8 (AXI), step 11 (XDC), optional dcm_locked. **⚠ Superseded on the reset tree by round 3 (Sentinel Major 1):** the "self-stall" reasoning was wrong — the MMCM toggles CLKOUT immediately on RST de-assert (pre-lock, slewing edges), and while `slowest_sync_clk` is stopped by the inverter the ext_reset LPF can miss the assertion entirely. See round 3 + the review file.

### Review round 3 (2026-12-26 ~20:55 — independent Sentinel pass via agy, gemini-4-hydrogen-high)
Full review: `docs/sessions/2026-12-26_phase0_sentinel_review.md`. Verdict: **NO — three prerequisites before steps 8/11.** Four substantive findings rounds 1–2 missed:
- **Major 1 — reset tree (most important item; supersedes round-2 verdict):** the inverter into `clk_wiz.reset` stops `slowest_sync_clk` while PS reset is asserted, and proc_sys_reset's ext_reset LPF is clocked by it (verified in IP source: `EXT_LPF_DFF : process (Slowest_Sync_Clk)`, proc_sys_reset_v5_0_vh_rfs.vhd:1037) → warm resets can be silently dropped; and `dcm_locked='1'` releases `peripheral_aresetn` onto pre-lock MMCM edges → harmless for the blink, can wedge AXI SmartConnect in step 8. Fix: delete inverter, `clk_wiz.reset` ← GND ('0'), `clk_wiz.locked` → `dcm_locked` (locked can still feed the ILA). **User decision pending (Option A: agy fix (recommended) / Option B: keep inverter + locked→dcm_locked — partial, warm-reset miss remains).**
- **Major 2 — phase0.vhd reset pattern:** currently synchronous-assert / async-clear (the `sync` process has no async branch, so assertion waits for clock edges; `clk_div`'s sensitivity-list `resetn_sync2` then drives async CLR on 40 FFs → recovery/removal checks, and no reset while the clock is stopped — interacts with Major 1). Agy's note: benign today as a pipeline stage since `peripheral_aresetn` is already same-domain. Recommended at the next RTL edit: move the reset check inside `rising_edge(clk)` (or a true async-assert + ASYNC_REG pair if an unsynchronized resetn must ever be handled). User's file — user's call.
- **Major 3 — wrapper ownership:** the hand-added `phase_0_inst` inside `desing_1_wrapper.vhd` will be overwritten or cause a duplicate `entity design_1_wrapper` when Vivado regenerates the wrapper in step 8. Option A: add `phase0.vhd` to the BD canvas via Add Module (phase_0 becomes a BD block; Vivado owns the wrapper) — agy's cleanest. Option B: let Vivado own the wrapper + a tiny hand-written `top.vhd` instantiating `design_1_wrapper` + `phase_0`. **User decision pending.**
- **Blocker 2 — XDC `leds[0]` is MANDATORY (corrects round-2 "optional"):** both `leds` bits are driven top-level outputs → OBUF each; a missing PACKAGE_PIN/IOSTANDARD fails `write_bitstream` (UCIO-1/NSTD-1). TODO XDC example + round-2 F line corrected (E8/LVCMOS18 added). Alternative: narrow `leds` to 1 bit.
- Minors: ILA trigger tip added to step 19 (probe0[0] rising / Immediate — locked is static '1' when armed); step-10 wording corrected (`peripheral_reset` is an output; SmartConnect/slave take active-low `aresetn`); `clk_div_counter1` bits 27:25 are constant '0' → trimmed by synthesis (optional: resize to 25 bits). Nits: range direction `(0 downto 0)` vs `(0 to 0)`, misleading BD port names, stale comments; 99.999 MHz → 0.99999 Hz blink (10 ppm — negligible; agy math verified).
- Known Blocker 1 (step 8 AXI absent) — agy's concrete recipe is in the review file: enable HPM0_LPD; `maxihpm0_lpd_aclk` ← clk_out1 (keep one clock domain); SmartConnect `aresetn` ← `interconnect_aresetn` (currently UNCONNECTED); slave `s_axi_aresetn` ← `peripheral_aresetn`; Address Editor under the 0x8000_0000 aperture; magic slave per spec of record = 2-entity VHDL (AXI GPIO + xlconstant is a pragmatic fallback that deviates from the TODO).
- Verified clean by agy: single clock domain / no CDC in the proof path; divider math exact; vector lengths consistent.

### Review round 4 (2026-12-26 ~21:30 — agy Sentinel verification pass on the fixes)
Full review: `docs/sessions/2026-12-26_phase0_sentinel_review_r4.md`. Verdict: **YES — safe for step 8 after two checks.**
- **Blocker 1 (new — user fix):** the 21:03 rising-edge-reset edit dropped one `end if;` — `clk_div` has 3 open ifs (:62/:63/:74) but only 2 closes (:78/:79); :80 goes straight to `end process;` → VHDL syntax error. Add `end if;` before :80 (+ optionally make :60 `process (clk)` — Nit 1: the leftover `resetn_sync2` in the sensitivity list is simulation-safe per agy's delta-cycle analysis, purely cosmetic). Step 7 re-opened in section B. → **FIXED by Hermes ~21:45 with user approval ("fix the blocker for me"): added `end if;` before `end process;`; sensitivity-list nit left untouched; GHDL analyze clean.**
- **Blocker 2 (conditional — user check in Vivado):** the `GND` xlconstant — IP default `CONST_VAL = 1` (verified from the install: component.xml:168/:261, vl wrapper `parameter CONST_VAL = 1`; the value lives in `CONFIG.CONST_VAL` inside design_1.bd). The exported VHDL netlist omits IP parameters regardless of value (none of the 6 component declarations carry generics) → the repo CANNOT prove the tie. **Double-click the GND block in design_1.bd → "Const Val" must read 0.** If left at 1: MMCM held in reset forever → dead clock → no blink, no ILA detection, `mrd` hangs (silent 100%-dead PL).
- **Round-3 fixes confirmed:** Major 1 hazard (a) (warm-reset miss) FIXED — inverter gone, reset ← GND (contingent on the Blocker 2 check); MMCM now runs whenever pl_clk0 is alive, so the ext_reset LPF always has edges. Major 2 semantically correct — sync reset infers FDRE (dedicated SR pins) once Blocker 1 is fixed. Major 3 accepted per the user's Vivado "user can edit" wrapper setting — and step 8 keeps all AXI signals internal, so design_1's external ports (pl_clk0/pl_resetn0/probe0) do not change → the hand wrapper stays compatible.
- **Minor 1 (`dcm_locked='1'`, design_1.vhd:116):** practically mitigated in the manual xsdb flow (psu_init releases pl_resetn0 long after MMCM lock), but a real defect when re-programming the PL over an already-running PS (DONE rises with pl_resetn0 already '1' → ~16 pre-lock cycles ≈160 ns → aresetn releases before lock → SmartConnect wedge risk), in automated FSBL/BOOT.BIN flows, and in BD simulation. Wire `pl_clk_gen/locked` → `proc_sys_reset_0/dcm_locked` when you open the BD for step 8 (it can fan out to xlconcat simultaneously).
- 21:19 netlist sweep: clean — ports/wrapper/ILA wiring intact, single clock domain, no regressions; unconnected interconnect_aresetn/bus_struct_reset/peripheral_reset/mb_reset expected until step 8.
- Must-do order: 1) phase0.vhd `end if;` (+ sensitivity list) → GHDL re-verify; 2) BD: confirm GND Const Val = 0; 3) step 8: locked→dcm_locked + the AXI recipe (round-3 review file); 4) step 11 XDC: F8+leds[1], E8+leds[0], LVCMOS18.

---

## Verified facts (2026-12-06 — done, do not re-verify)

| Fact | Value | Source |
|---|---|---|
| UF1 net | `HPA14_P` (PL side) | `board_resources/kr260_schematic.pdf`, sheet 8 "08 - WD, LEDs", USER DEFINED LEDS block |
| FPGA package pin | **F8** (bank 66, `IO_L17P_T2U_N8_AD10P_66`) | `board_resources/Kria_K26_SOM_Rev1.xdc` line 126, port name `som240_1_d13` |
| SOM connector pin | SOM240_1 **D13** | K26 SOM Data Sheet (DS987), SOM240_1 signal table |
| Carrier drive | low-side NMOS switch, gate pull-down; UF1 drives LED **DS7**; sheet note: "Default: OFF / High: ON / Low: OFF" → **drive HIGH to light** | schematic sheet 8 |
| UF2 (spare) | `HPA14_N` → package **E8** → connector D14 → LED DS8 | same three sources |
| Bank 66 VCCO | `VCCO_HPA` range **1.0–1.8 V** → I/O standard must be a 1.8 V family (use **LVCMOS18**). **Never LVCMOS33 on this bank.** (The roadmap's LVCMOS33 note applies to PMOD/HDIO banks 43–45, which are 1.2–3.3 V.) | DS987 power-rail table |
| JTAG access | on-board FTDI **USB2.0 JTAG + UART at CC J4** (micro-B connector; cable included in kit). CC J3 = direct PC4 JTAG (external programmer, bypasses FTDI). | KR260 User Guide UG1092, interfaces table |
| Vivado board files | "KR260 Starter Kit" board file, available Vivado 2022.1+ (2025.2 fine). Install via Vivado board store, or GitHub Board Store / `kria-vitis-platforms` repo + `set_param board.repoPaths`. | Kria wiki / UG1092 |
| Power-cycle behavior | on power-cycle the K26 boot chain reloads the SOM's own image → **re-program the PL after boot** (roadmap §9.6) | roadmap |
| PS boot state | at power-up the SOM boots its stock QSPI image → a live OS may be running when you first connect; `psu_init` over a live OS conflicts with the PS PLLs → **halt the PS first** (step C13) | agy review finding 1 |

---

## Steps

### A. Project setup (Windows, Vivado 2025.2)

- [x] 1. **Confirm KR260 board files are installed.** If the KR260 Starter Kit board does not appear when creating a project: Tools → Vivado Board Stores (XHUB) and install the KR260 SOM + carrier board files, or clone the board-store/`kria-vitis-platforms` repo and `set_param board.repoPaths [list <path>]` in the Vivado Tcl console.
- [x] 2. **Create the project from the KR260 board preset** (not a raw part pick). Confirm the device resolves to XCK26-SFVC784-2LV-C/I.
- [x] 3. **Record V5 device facts** from the Vivado device view: BRAM36 count, URAM count, DSP count, speed grade. Write them into your session note (feeds M2.3 framebuffer math later).
- [x] 4. **Verify the carrier `VCCO_HPA` rail voltage BEFORE writing any XDC** (expect 1.8 V; DS987 only guarantees the 1.0–1.8 V range). Check the carrier schematic power page / UG1092. The IOSTANDARD in step 10 depends on this.

### B. Design (block design + RTL)

- [x] 5. **Block design — PS IP + roadmap V2/V3 checks:** add the Zynq UltraScale+ MPSoC IP (board-configured for KR260). Enable **PL0 clock** and **M_AXI_HPM0_LPD**. Then record, per roadmap:
  - **V2:** which PS-PL interfaces are enabled (`M_AXI_HPM0_LPD`, `M_AXI_HPM0_FPD`, `S_AXI_HP0_FPD`, `S_AXI_HPC0_FPD`) and the **default address segments** shown in the Address Editor (HPM0_LPD window base `0x8000_0000`, HPM0_FPD window base `0xA000_0000`).
  - **V3:** SMMU state for the HPM ports, and the PL clock options/frequencies the preset offers (feeds the blink divider in step 7).
- [x] 6. **Clocking per roadmap:** PL0 (`pl_clk0`) → Clock Wizard → 50 or 100 MHz. **Phase 0 rule: one clock for the whole bring-up path** — the AXI SmartConnect, the magic-register slave, the ILA, and the blink counter all run from the same clock net; no clock crossings inside the proof path. **(D3: Clock Wizard to be added in the BD — in progress.)**
- [x] 7. **Write `phase0/phase0.vhd`:** blink counter — counter sized from your clock frequency, toggling an output at ≈1 Hz. **DONE — 2026-12-26: the missing `end if;` (round-4 Sentinel Blocker 1, from the 21:03 rising-edge-reset edit) FIXED BY HERMES with explicit user approval; GHDL --std=08 analyze clean (exit=0). Naming per D1 (`clk`/`leds`/`pmod_out`/`resetn`); ≈1 Hz blink on `leds(1)`. Nits left (optional): `resetn_sync2` still in the :60 sensitivity list (simulation-safe, cosmetic), stale "32-bit" comments (:42–45), comment at :59.**
- [x] 8. **AXI path to the magic register (do NOT wire AXI-Lite RTL directly to `M_AXI_HPM0_LPD`):** `M_AXI_HPM0_LPD` is full **AXI4**, and BD slaves start unmapped. Insert an **AXI SmartConnect** (or AXI Interconnect) between `M_AXI_HPM0_LPD` and the slave — let Run Connection do it, then verify the clocks and the address:
  - slave `s_axi_aclk` and ILA `clk` on the same net as the SmartConnect slave-side clock (step 6 rule);
  - **Address Editor:** assign the slave and **record its actual base address** — `mrd` in step C14 must use the assigned value, never a guessed one;
  - magic constant: pick one and write it down (roadmap convention from M1.5: `0x600DF00D`; any constant is fine for M0.1 as long as RTL and notes agree).
- [x] 9. **Add the other two M0.1 proof blocks:** one **ILA** tapped on the counter/`uf1` net, and **one tiny read-only magic AXI-Lite register** (2-entity bring-up slave, independent of any M1.5 design block — Phase 0's proof must not depend on learner RTL). **(D4: ILA in the BD, probe/pin connections set there — tap the ≈1 Hz blink net (currently `leds(1)`), not `pmod_out`. — superseded by D7: divided-clock + locked tap is the accepted proof.)**
- [x] 10. **Reset strategy (roadmap §2 housekeeping — wording corrected per round-3 Sentinel review):** `peripheral_reset` is an **OUTPUT** of the Processor System Reset IP, not an input — and SmartConnect/AXI-Lite slaves use active-low `aresetn`, not `srst`. Intended wiring: `ext_reset_in` ← PS `pl_resetn0` (IP polarity config active-low); `aux_reset_in` ← tie '1' (inactive); `dcm_locked` ← Clock Wizard `locked`; `slowest_sync_clk` ← Clock Wizard output. Outputs: `interconnect_aresetn` → AXI SmartConnect (step 8), `peripheral_aresetn` → AXI-Lite slave + `phase_0.resetn`. Do NOT feed `peripheral_reset` back into `clk_wiz.reset` (round-3 Major 1). Document the tree in your session note. **(Interim per D2: reset from PS `pl_resetn0` → RTL 2FF sync inside `phase0.vhd`, done; Processor System Reset + Clock Wizard to be added in the BD later — D2/D3.)**
- [x] 11. **Constraints XDC** (your project constraints):
  ```tcl
  set_property PACKAGE_PIN F8 [get_ports {leds[1]}]       ;# D1/D5: the ≈1 Hz blink bit → UF1/F8; adapt port name/index to your final wrapper top
  set_property IOSTANDARD LVCMOS18 [get_ports {leds[1]}]  ;# bank 66 VCCO_HPA is 1.0–1.8 V — confirmed in step 4. Do NOT use LVCMOS33 here.
  set_property PACKAGE_PIN E8 [get_ports {leds[0]}]       ;# UF2 → DS8 (~2 Hz) — MANDATORY: driven top-level output; a missing pin/IOSTANDARD fails write_bitstream (UCIO-1/NSTD-1) — round-3 Sentinel review
  set_property IOSTANDARD LVCMOS18 [get_ports {leds[0]}]
  ```
  - Check whether the KR260 board part already constrains `som240_1_d13`/F8 — if so, reuse that port name (or drop your duplicate `PACKAGE_PIN`) to avoid a conflict.
  - Clocks: run `report_clocks` and check the PL0/Clock Wizard clocks are covered. PS/MMCM-generated clocks are **auto-derived from the PS IP — do not duplicate them with manual `create_clock`**; only add constraints for clocks that are genuinely missing, and record what you did (V3).
  - Timing gate for every run: **WNS ≥ 0 AND WHS ≥ 0**, no critical warnings about unregistered I/O.
- [x] 12. Synthesize → implement → generate bitstream.
- [x] 13. **Export Hardware (Include bitstream)** → produces the **`.xsa`** that contains `psu_init.tcl`. Locate `psu_init.tcl` inside the `.xsa` (or via a Vitis platform created from it) — step C13 depends on it. Copy it somewhere permanent under the repo.

### C. Hardware loop (the actual M0.1 proof)

- [x] 14. **Connect:** 12V PSU to J12; USB A-to-micro-B from PC to **CC J4** (on-board FTDI USB JTAG/UART). Power on. Windows COM enumeration is NOT proof the JTAG driver works — open Vivado → Open Hardware (`hw_server`) and **confirm the K26 JTAG chain appears**; if not, (re)install the cable drivers before continuing.
- [x] 15. **Program the PL:** Open Hardware → Program Device. Remember: after any power-cycle, re-program (SOM boot chain owns the reload). Note: at this point `psu_init` has not run, so `pl_clk0` may be stopped — **the ILA may not be detectable yet; that is normal**, it comes after step C16.
- [x] 16. **PS-PL de-isolation sequence (roadmap V4) — verified working sequence (Vivado/Vitis 2025.2 `xsdb`):**
  *(Prerequisite: `psu_init.tcl` extracted from the `.xsa` exported with `-include_bit` — do **not** pass `-include_bin` unless `.bin` generation is enabled.)*
  1. **Connect and inspect targets:**
     ```tcl
     connect
     targets
     ```
  2. **Halt the PS (`Cortex-A53 #0`):** a stock QSPI OS / U-Boot may be running (`EL2(NS)/A64`); `psu_init` over a live OS conflicts with the PS PLLs.
     ```tcl
     targets -set -filter {name =~ "Cortex-A53 #0"}
     stop
     ```
     Confirm `targets` shows it halted (e.g., `10* Cortex-A53 #0 (External Debug Request, EL2(NS)/A64)`).
  3. **Select `PSU`, source `psu_init.tcl`, and de-isolate:** run `psu_init` **first**, then remove isolation and release PL reset (`psu_init` alone leaves PS-PL isolated with `pl_resetn0` asserted):
     ```tcl
     targets -set -filter {name =~ "PSU"}
     source <path_to>/psu_init.tcl
     psu_init
     psu_ps_pl_isolation_removal
     psu_ps_pl_reset_config
     ```
     At this point `pl_clk0` (~199.998 MHz) starts, `pl_resetn0` releases, `clk_wiz` locks, and the UF1/DS8 LEDs start blinking.
  4. **Do NOT run `rst -system`** after the bitstream is programmed — it wipes the PL (if you must, re-program the PL first).
  5. **Select the PS master target for `mrd`** (when testing AXI in step 19):
     ```tcl
     targets -set -filter {name =~ "Cortex-A53 #0"}
     ```
  Without this sequence AXI access hangs — that is the concept M0.1 locks in. Record the exact commands you used (step C21).
- [x] 17. **Refresh the hardware target** in Vivado (close/re-open the hw target) so `dbg_hub` sees a running `pl_clk0` — now the ILA becomes detectable.
- [x] 18. **Failure triage (if a proof fails):**
  - no blink → check Clock Wizard `locked`, reset polarity (`pl_resetn0` active-low vs `srst` active-high), and that the bitstream actually programmed;
  - ILA not detected → `pl_clk0` still stopped (psu_init not run / target not refreshed after step C16);
  - `mrd` hangs → isolation not removed, `pl_resetn0` still asserted, wrong address (use the Address Editor value from step 8), or slave clock missing.
- [x] 19. **Collect the three proofs:**
  - [x] UF1 blink visibly observed (≈1 Hz),
  - [x] ILA capture of the divided clocks + locked (`pmod_out` ≈ /32../256 of ~100 MHz + probe[4]=locked, per D7 — not the 1 Hz blink) — save the screenshot. Trigger on `probe0[0]` rising edge (or Trigger Immediate) — NOT on `probe0[4]`/`locked`: by the time the ILA is armed, locked is already static '1', so an edge trigger on it waits forever (round-3 Sentinel Minor 1),
  - [x] `mrd` of the magic register (Address Editor address from step 8) returns the magic value.
- [ ] 20. **If JTAG/PL access is blocked → V4 fallback chain:**
  - (a) own `BOOT.BIN` (PMUFW + FSBL + your bit) flashed per K26 documentation — **WARNING:** the starter-kit QSPI carries the boot-recovery image; review the K26 QSPI A/B recovery documentation first so you do not brick the SOM's factory boot path;
  - (b) safer, non-destructive last resort: preinstalled PetaLinux purely as a loader (`xmutil load-bit`) while all app work stays bare-metal. Never "PetaLinux as the platform".
  Document which loop you ended up with.
- [ ] 21. **RECORD the exact init sequence** (halt PS → `psu_init` → `psu_ps_pl_isolation_removal` → `psu_ps_pl_reset_config` → PL programmed → `mrd`, plus what survives power-cycle) as a reusable checklist file under `docs/` — M1.2/M1.5/M4.4 hardware proofs re-run it verbatim.

### D. Exit gate

- [x] 22. Phase 0 is DONE only when ALL of:
  - blink observed + ILA screenshot + `mrd` magic value in hand;
  - init sequence recorded (step 21);
  - V5 device facts recorded (step 3);
  - reset tree documented (step 10) and final implementation run meets **WNS ≥ 0 AND WHS ≥ 0** (step 11);
  - V2/V3 PS-IP facts recorded (step 5).
  Then start Phase 1 (M1.1 `sync_fifo` — spec in roadmap §3 and §6).

---

## Open items to verify while you work

- Whether the KR260 board part pre-constrains F8/`som240_1_d13` (step 11).
- PL0 clock frequency the board preset offers (feeds the blink divider in step 7; roadmap V3).
- Exact `xsdb` target IDs / halt command on your Vivado version (step 16 — record what works).