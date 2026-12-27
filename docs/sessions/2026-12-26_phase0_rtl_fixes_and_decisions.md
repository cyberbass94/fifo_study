---
date: 2026-12-26
tags:
  - digital-design
  - kr260
  - vhd
  - phase0
module: phase0 (blink bring-up)
status: in-progress
---

# Session: Phase 0 — RTL fixes verified, decisions D1–D6 recorded, TODO moved to phase0/

## 🎯 Goal & Module Scope
Reference: [[kr260_custom_soc_roadmap]] (rev2, repo root) — M0.1 board bring-up.
Continuation of the 2026-12-06 review thread. The user writes all RTL themselves; Hermes verifies and records decisions.

## 🛠️ What happened this session
1. **Re-verified the user's updated `phase0/phase0.vhd`** (edited 2026-12-26) with GHDL 5.0.1 `--std=08`:
   - Dec 8 state FAILED analysis: 28-bit literal `x"17D783F"` into a 25-bit vector (:56); `resetn_sync2` undeclared in Behavioral (sync signals lived only in the separate Sync architecture); two architectures, no configuration.
   - Dec 26 state (user's fix): single `Behavioral` architecture containing the 2FF reset sync; constant AND `clk_div_counter1` both widened to 28 bits (`27 downto 0`) so the literal fits; ports unchanged (`clk`, `leds(1 downto 0)`, `pmod_out(3 downto 0)`, `resetn`).
   - **Result: GHDL analyze clean (exit 0, no errors/warnings).** All three Group-A compile blockers fixed.
   - Remaining nits (user's file, user's call): stale "32-bit" comments at :42–45 (vectors are 28/28/2/8 bits); comment at :59 says "LOWER 4 bits" but slices `(7 downto 4)`.
2. **agy explanation pass** — Scout tier (`gemini-4-hydrogen-medium`), interactive TUI in a tmux split pane beside the hermes window (user directive: visible, parallel; Hermes drives permission prompts; pane killed when done). Full machine-level explanation of the 15-item problem list relayed to the user; preserved verbatim in Appendix A (scratch copy is pruned after 24 h).
3. **User decisions on the remaining problem-list items** — recorded as D1–D6 in `phase0/TODO_phase0.md` rev 2.1 (see below).
4. **`TODO_phase0.md` moved by the user** from `phase1/` → `phase0/` (phase1/ now empty); updated in place to rev 2.1: decisions section added, step 7 marked DONE (GHDL-clean), notes appended to steps 6/9/10, XDC example re-pointed to `{leds[1]}` per D1, stale "stays empty" line corrected, ILA proof line updated.
5. Skill `fifo-study-workflow`: store-of-record path updated to `phase0/TODO_phase0.md`; toolchain status corrected (make/GHDL/GTKWave installed; agy 1.5.30).

## 🔍 Decisions (user, 2026-12-26)
- **D1:** keep RTL port naming (`clk`/`leds`/`pmod_out`/`resetn`) — "naming matches Vitis better"; `clk`/`srst`/`uf1` spec superseded. ≈1 Hz blink for UF1/F8 = `leds(1)`; `leds(0)` = 2 Hz.
- **D2:** reset comes from the PS — basic MPSoC setup takes clock and reset from the processor PLLs; `pl_resetn0` → RTL 2FF sync (done). Processor System Reset + Clock Wizard later in the BD.
- **D3:** user will add Clock Wizard and reset wizard in the block design; wrapper `desing_1.vhd` to be renamed/regenerated (`design_1_wrapper.vhd`) when the BD is final.
- **D4:** ILA lives in the BD; probe/pin connections set there; tap the blink net (`leds(1)`), not `pmod_out`.
- **D5:** XDC will come later, created in Vivado; F8 + LVCMOS18 facts stand.
- **D6:** block design in progress in Vivado on Windows (TODO steps 5–10).
- **Git:** push deferred — user commits when "all good". No commits made.

## ▶️ Next session: resume here (updated at session end, 2026-12-26 ~21:40)

Current state: Phase 0 design reviewed clean through 4 rounds (Hermes direct ×2 + agy Sentinel ×2 — rounds 3/4 at gemini-4-hydrogen-high). `phase0.vhd`: 86 lines, if/end-if balanced (4/4), GHDL-clean at the ~21:25 end-if fix; the user's 21:32 else-branch restructure verified by reading + mechanical count (GHDL not re-run per standing rule — optional 1-second proof if ever wanted). BD (`design_1.vhd` 21:19): reset tree fixed (inverter deleted, `clk_wiz.reset` ← GND xlconstant); wrapper unchanged since 20:42 (user's Vivado "user can edit" setting protects it — accepted per user).

Resume order (agy round-4 must-do list):
1. **Blocker 2 — Vivado GUI check (10 s):** double-click the GND xlconstant in `design_1.bd` → "Const Val" MUST read 0 (IP default is 1; the exported netlist cannot prove the value). If it's 1 → MMCM held in reset forever → silently dead PL.
2. **Step 8 — AXI path in the BD:** enable M_AXI_HPM0_LPD (`maxihpm0_lpd_aclk` ← clk_out1, one clock domain), AXI SmartConnect (`aresetn` ← `interconnect_aresetn`), 2-entity magic AXI-Lite slave `0x600DF00D` (`s_axi_aresetn` ← `peripheral_aresetn`), Address Editor under the 0x8000_0000 aperture; while in the BD also wire `clk_wiz locked` → `dcm_locked` (round-4 Minor 1). Recipes: `docs/sessions/2026-12-26_phase0_sentinel_review.md` (round 3, Blocker 1) + `..._r4.md`.
3. **Step 11 — XDC:** F8+`leds[1]`, E8+`leds[0]`, both LVCMOS18 — both MANDATORY (UCIO-1/NSTD-1 fail `write_bitstream`); example in the TODO.
4. **Steps 12–21 — hardware loop:** bitstream, .xsa export (psu_init.tcl), JTAG on CC J4, program PL, de-isolation sequence (halt PS → psu_init → isolation removal → reset config), three proofs: UF1 ≈1 Hz blink, ILA divided-clock capture (trigger `probe0[0]` rising / Immediate — never `locked`), `mrd` magic value.
5. **Optional cleanups (all recorded, none blocking):** `phase0.vhd` sensitivity list (:60 `resetn_sync2`), stale "32-bit"/UPPER-LOWER comments, counter1 25-bit resize, `desing_` filename typo, wrapper stale header, BD port renames.
6. **Git:** untouched per the user's standing rule — user commits/pushes when "all good". Working tree at session end: `ROADMAP_FIFO_TO_DOOM.md` modified; `docs/`, `phase0/`, `AGENTS.md`, `board_resources/`, `kr260_custom_soc_roadmap.md`, `phase1_plan.md`, `.hermes/`, `.vscode/` untracked.

Standing workflow reminders: review mode = direct AI reading, GHDL only when asked; agy = tmux SPLIT PANE beside hermes (`tmux split-window -h -t hermes:0`), Hermes drives permissions and closes the pane when done; tiers cost-first (Scout default, Sentinel on request); user writes all RTL (Hermes edits only with explicit approval — one precedent tonight: the `end if;` fix); every new md synced to the Obsidian vault.

## Files touched (end of session)
- Edited: `phase0/phase0.vhd` — Hermes: one `end if;` line (user-approved, GHDL-verified); user: 21:03 rising-edge-reset restructure + 21:32 else-branch restructure (behavior identical).
- Updated: `phase0/TODO_phase0.md` (rev 2.1 + review-round 1–4 blocks + step 7/10/11/19 corrections + D7/D8).
- User/Vivado-side: `phase0/design_1.vhd` (21:19 regen), `phase0/desing_1_wrapper.vhd` (20:42, protected by user's Vivado setting).
- Created: this note + `2026-12-26_phase0_sentinel_review.md` (round 3) + `2026-12-26_phase0_sentinel_review_r4.md` (round 4) + vault copies — all four md5-verified IN-SYNC with the vault at ~21:40.

## 🔍 BD + wrapper review (2026-12-26 20:18 — Hermes direct code review)

New files since the 19:56 check: `phase0/design_1.vhd` (Vivado 2025.2 BD netlist, generated 20:05; 5 blocks: Zynq UltraScale+ PS, Clock Wizard, Processor System Reset, xlconcat, ILA) and `phase0/desing_1_wrapper.vhd` (hand-edited wrapper, 20:12). `phase0/phase0.vhd` unchanged since 19:52 (diff-identical; still GHDL-clean from that run — no re-run per user instruction: "forget ghdl if i dont tell it, just check the code as ai").

### Findings (severity order)

1. **CRITICAL — verify first: reset polarity inversion risk.** `ext_reset_in` ← PS `pl_resetn0` (active-low; `design_1.vhd:109`), `aux_reset_in` ← `push_button_resetn` (active-low, BD port attribute POLARITY ACTIVE_LOW `:84`; `:106`). `proc_sys_reset_v5_0` polarity generics default to ACTIVE-HIGH — verified against the Vivado 2025.2 install: `data/ip/xilinx/proc_sys_reset_v5_0/component.xml` PARAM_VALUE.C_EXT_RESET_HIGH=1, C_AUX_RESET_HIGH=1 (PG164 confirms the generics select polarity; ZC702 TRD precedent explicitly sets 0 for an active-low PS reset). If left at defaults: normal operation (inputs '1') = reset permanently requested → `peripheral_aresetn`='0' → phase_0 held in reset → LED never blinks ("mysterious no-blink" at bring-up). Fix: re-customize the IP → both polarities active-LOW → regenerate. Note: BD port polarity attributes only affect DRC checks, not IP generics — easy to miss.
2. **BLOCKER — wrapper port type mismatch.** `rstn_signal : std_logic` (`desing_1_wrapper.vhd:25`) connected to formal `design_1.pl_resetn0 : std_logic_vector(0 to 0)` (`design_1.vhd:18`, wrapper component decl `:32`, port map `:48`). VHDL type mismatch — Vivado elaboration/synthesis will reject. Fix A (cleaner): make the BD external port `pl_resetn0` scalar `std_logic`, regenerate netlist+wrapper. Fix B: `signal rstn_signal : std_logic_vector(0 to 0);` + `resetn => rstn_signal(0)`.
3. **BLOCKER (proof 2) — ILA taps the wrong net.** xlconcat: In0=`probe0(3:0)` (= wrapper `pmod_out`), In1=clk_wiz `locked` → ILA 5-bit probe (`design_1.vhd:117-123`, ILA `:89-94`). `pmod_out` = `clk_div_counter_pmod(7 downto 4)` (`phase0.vhd:58`); counter_pmod increments every clk (~100 MHz; BD FREQ_HZ 99999000 `design_1.vhd:82`) → probes show ~390 kHz–3.1 MHz square waves, never the 1 Hz blink. D4/step 9 requires blink capture. Fix: add a BD input port for the blink; in the wrapper tap `leds(1)` via an internal signal (`leds_w : std_logic_vector(1 downto 0); leds <= leds_w; blink_in <= leds_w(1)`); extend the ILA probe.
4. **MODERATE — `dcm_locked` tied to '1'** (`design_1.vhd:108`); clk_wiz `locked` (`:100`) goes to the ILA only. PG164: `dcm_locked` should reflect clock stability. Feed `pl_clk_gen_locked` → `dcm_locked` (the net can fan out to the ILA too). Without it, reset de-assertion does not wait for clock lock.
5. **MODERATE/question — `clk_wiz.reset` ← `peripheral_reset`** (`:101`): every reset event pulses the wizard reset → clock restarts → locked drops; with (4) unfixed, phase_0 can leave reset while `clk_out1` is restarting. Unusual loop — tie clk_wiz reset to GND unless intentional (clock re-lock on button press).
6. **BLOCKER (proof 3) — AXI path missing.** numBlks=5 (`:23`): PS, clk_wiz, proc_sys_reset, xlconcat, ILA. No AXI SmartConnect, no magic AXI-Lite slave, PS M_AXI_HPM0_LPD not enabled/routed (PS component `:29-34` exposes only pl_clk0/pl_resetn0). TODO step 8 still ahead; `mrd` proof + .xsa need it.
7. **OPEN — `push_button_resetn` drive source.** Top-level input (wrapper `:18`); could not verify a push button on PL-capable IO from the repo (schematic PDF not text-extractable here; no pdftotext). If undriven: floating CMOS input → unpredictable aux-reset behavior. Tie off (constant/XDC) or wire a real button; a mechanical button has no debounce in this path (acceptable for debug, good to know).

### Nits (non-blocking)
- Filename `desing_1_wrapper.vhd` — "desing" typo persists (entity `design_1_wrapper` is correct). Cosmetic.
- Wrapper header `:5` still "Date : Sun Dec 6 21:31:07 2026" — stale header on a hand-edited file; the next BD wrapper regeneration will overwrite hand edits. Keep edits minimal or plan to re-apply.
- BD output port named `pl_resetn0` (`:18`) is actually proc_sys_reset `peripheral_aresetn` (synchronized), not the PS raw reset — consider renaming (e.g. `pl_resetn_s`) to avoid XDC/wrapper confusion.
- `phase0.vhd`: stale "32-bit" comments `:42-45` (vectors are 28/28/2/8 bits); contradictory comments `:58` "UPPER 4 bits" vs `:59` "LOWER 4 bits" (stray duplicate). User's file — their call.
- `phase_0` internal 2FF sync (`phase0.vhd:49-55`) is now redundant (BD proc_sys_reset already synchronizes in the same clock domain) — harmless, keep as defense in depth.

### Verified good
- Single clock domain end-to-end: clk_wiz output (~100 MHz) → proc_sys_reset `slowest_sync_clk` (`:115`), ILA `clk` (`:92`), wrapper → `phase_0.clk`. No CDC exposure in the proof path.
- Async inputs (pl_resetn0, button) enter proc_sys_reset for synchronization — architecturally correct pattern (polarity aside, finding 1).
- Output-side reset polarity consistent: `peripheral_aresetn` (active-low) → BD port → `phase_0.resetn` (resets on '0', `phase0.vhd:62`).
- `phase0.vhd` divider math sound: 24,999,999 → 4 Hz tick → `leds(1)`=`counter2(1)`=1 Hz 50% duty, `leds(0)`=`led1_signal`=2 Hz; async-assert reset branch correct.
- xlconcat/ILA wiring internally consistent (probe[4]=locked, probe[3:0]=pmod_out).

### TODO mapping
Step 5 ✓ (PS-IP present; HPM0_LPD not routed — finding 6) · 6 ✓ (Clock Wizard) · 7 ✓ (phase0.vhd) · 8 ✗ (AXI path; wrapper exists but finding 2) · 9 ~ (ILA placed, wrong tap) · 10 ~ (reset placed, polarity verify) · 11 pending (XDC, D5).

### User actions in Vivado (priority)
1. proc_sys_reset polarity check (finding 1) — 30-second check, potential whole-session blocker.
2. rstn type fix (finding 2).
3. ILA re-tap to the blink net (finding 3).
4. locked→dcm_locked + clk_wiz reset decision (findings 4–5).
5. Build the AXI path (finding 6 / step 8).
6. push_button_resetn drive decision (finding 7).

Method: direct AI review per user instruction; IP generic defaults verified against the Vivado 2025.2 install source (`data/ip/xilinx/proc_sys_reset_v5_0/component.xml` + `hdl/proc_sys_reset_v5_0_vh_rfs.vhd`); PG164 polarity facts web-verified (docs.amd.com PG164 v5.0 + ZC702 TRD precedent).

## 🔍 Review round 2 (2026-12-26 20:45 — re-check after user fixes)

Files re-read (regenerated/edited 20:31–20:42): `design_1.vhd` (20:40, numBlks=6 — added util_vector_logic inverter), `desing_1_wrapper.vhd` (20:42, 1769 B), `phase0.vhd` (20:31 re-save, content byte-identical). Direct AI review per standing instruction (no GHDL runs).

User dispositions on round-1 findings:
- **#1 polarity:** checked the IP configs — both active-low (user verification; a netlist cannot show IP generics — if a no-blink ever happens at bring-up, re-check the IP customization dialog first; BD port polarity attributes are DRC metadata only).
- **#2 rstn type:** FIXED wrapper-side (round-1 Fix B): `rstn_signal : std_logic_vector(0 downto 0)` + `resetn => rstn_signal(0)`. Optional cosmetic: netlist port range is `(0 to 0)` — lengths match, Vivado should accept; align direction only if synthesis complains.
- **#3 ILA:** intentional decision, recorded as **D7** — tap the divided clocks (`pmod_out` = `counter_pmod(7:4)` → ≈3.1 / 1.6 / 0.8 / 0.4 MHz at ~100 MHz, i.e. user's "/32, /64, /128 pins") + `locked` on probe[4]. Rationale: capturing a 1 Hz blink would need a huge ILA buffer; MHz-range toggling is the practical liveness proof; the blink is proven visually via UF1. Sound tradeoff — proof-2 wording in the TODO updated.
- **#7 button:** removed (no button/switch available on the board). Reset reworked, recorded as **D8**: `clk_wiz.reset` ← NOT(`pl_resetn0`) via inverter; `ext_reset_in` ← `pl_resetn0` direct; `aux_reset_in` tied '1'; `peripheral_reset` unconnected (old feedback loop gone).

Reset-sequence analysis (verified coherent):
- PS in reset (`pl_resetn0`='0'): inverter → '1' → clk_wiz held in reset (clock output restarting); `ext_reset_in`='0' with active-low config → reset requested → `peripheral_aresetn`='0' → phase_0 held in reset. Consistent.
- PS released ('1'): wizard restarts/re-locks; proc_sys_reset de-assertion synchronizes on `slowest_sync_clk` = the wizard output — with no edges during the restart, de-assertion self-stalls until the clock resumes; `dcm_locked`='1' means no explicit lock wait (optional improvement: `locked`→`dcm_locked`; minor impact here). After lock: aresetn='1' → phase_0 releases → 1 Hz blink on UF1.
- `aux_reset_in`='1' tied = correct inactive idle given the active-low polarity config.
- clk_wiz reset polarity: active-high input driven through an inverter from the active-low PS reset — textbook-correct.

Still open: step 8 AXI path (SmartConnect + magic AXI-Lite slave + HPM0_LPD + address map) — needed for proof 3 (`mrd`) and .xsa export; step 11 XDC (top level is now `leds(1 downto 0)` only: F8→`leds(1)`, optional E8→`leds(0)`, LVCMOS18 — no button pin). Optional/cosmetic: `dcm_locked`←`locked`, rstn range-direction alignment, `desing_` filename typo, stale wrapper header, `phase0.vhd` comment nits.

Verdict: phase 0 BD + wrapper are now internally coherent and polarity-correct end-to-end. Next: AXI path (step 8), then XDC (step 11), then the hardware loop (steps 13–21).

## 🔍 Review round 3 (2026-12-26 ~20:55 — independent Sentinel pass via agy)

User: "use a better model to review too" → Sentinel tier (`gemini-4-hydrogen-high`), interactive TUI in the split pane, Hermes supervising (approved 2 in-scope prompts: `ls`, review.md creation), pane killed when done. Brief: `$TMPDIR/phase0_review3/brief.md`; full review (18.9 KB): `docs/sessions/2026-12-26_phase0_sentinel_review.md` — agy modified no repo files.

Verdict: **NO — three prerequisites before steps 8/11.** Four substantive findings rounds 1–2 missed:

1. **Major 1 — reset tree (supersedes round-2 verdict; agy's single most important item).** Mechanism verified against the IP source before relaying: proc_sys_reset's `ext_reset_in` goes through synchronizers + an LPF clocked by `slowest_sync_clk` (`EXT_LPF_DFF : process (Slowest_Sync_Clk)` — proc_sys_reset_v5_0_vh_rfs.vhd:1037). The inverter into `clk_wiz.reset` stops `clk_out1` (= `slowest_sync_clk`) the instant `pl_resetn0` drops → the LPF can never register the assertion → **warm resets silently dropped**. Round 2's "self-stall" claim was wrong: UltraScale+ MMCME4 starts toggling CLKOUT immediately on RST de-assert (unlocked, slewing), so with `dcm_locked='1'` the de-assertion counter runs on **pre-lock edges** → `peripheral_aresetn` releases before lock. Benign for the blink; can wedge AXI SmartConnect in step 8 (needs ≥16 clean cycles on a stable clock). Fix: delete the inverter, `clk_wiz.reset` ← GND, `clk_wiz.locked` → `dcm_locked` (locked may still feed the ILA probe). **User decision pending: Option A (agy fix — recommended) vs Option B (keep inverter + locked→dcm_locked — partial; warm-reset miss remains).**
2. **Major 2 — phase0.vhd reset pattern is synchronous-assert / async-clear** (the `sync` process has no async branch → assertion waits for clock edges; `clk_div`'s sensitivity-list `resetn_sync2` drives async CLR on 40 FFs → recovery/removal checks, and no reset while the clock is stopped — interacts with Major 1). Agy's note: benign today as a pipeline stage since `peripheral_aresetn` is already same-domain; recommended at the next RTL edit: move the reset check inside `rising_edge(clk)` (or true async-assert + ASYNC_REG if an unsynchronized resetn must ever be handled). User's file — user's call.
3. **Major 3 — wrapper ownership:** hand-added `phase_0_inst` inside `desing_1_wrapper.vhd` will be overwritten or cause a duplicate `entity design_1_wrapper` when the wrapper regenerates in step 8. Option A: Add Module `phase0.vhd` onto the BD canvas (Vivado owns the wrapper) — agy's cleanest. Option B: Vivado-owned wrapper + tiny hand-written `top.vhd` instantiating `design_1_wrapper` + `phase_0`. **User decision pending.**
4. **Blocker 2 — XDC `leds[0]` is MANDATORY (corrects round-2 "optional"):** both `leds` bits are driven top-level outputs → OBUF each; missing PACKAGE_PIN/IOSTANDARD fails `write_bitstream` (UCIO-1/NSTD-1). TODO XDC example + round-2 F line corrected (E8/LVCMOS18 added). Alternative: narrow `leds` to 1 bit.

Minors: ILA trigger tip → step 19 (trigger `probe0[0]` rising / Immediate — `locked` is static '1' when the ILA arms, so a locked-edge trigger waits forever); step-10 wording corrected (`peripheral_reset` is an OUTPUT, not an input; SmartConnect/slave take active-low `aresetn`, not `srst`); `clk_div_counter1` bits 27:25 constant '0' → trimmed (optional 25-bit resize). Nits: range direction, port naming, stale comments, 99.999 MHz → 0.99999 Hz blink (10 ppm, negligible — math verified).

Known Blocker 1 (step 8 AXI absent) — agy's concrete recipe in the review file: enable HPM0_LPD; `maxihpm0_lpd_aclk` ← clk_out1 (keep one clock domain); SmartConnect `aresetn` ← `interconnect_aresetn` (currently UNCONNECTED); slave `s_axi_aresetn` ← `peripheral_aresetn`; Address Editor under the 0x8000_0000 aperture; magic slave per spec of record = 2-entity VHDL (AXI GPIO + xlconstant = pragmatic fallback deviating from the TODO).

Verified clean by agy: single clock domain / no CDC in the proof path; divider math exact; vector lengths consistent.

Record updates: TODO — round-3 block, round-2 verdict erratum, steps 10/11(XDC)/19 corrections. Vault synced. Next: user decisions on Major 1 + Major 3 (+ Major 2 timing), then step 8 (AXI path).

## 🔍 Review round 4 (2026-12-26 ~21:30 — agy Sentinel verification pass)

User applied the round-3 fixes and asked for a re-check + another agy pass ("trust me" on the wrapper). Sentinel (`gemini-4-hydrogen-high`) ran again in the split pane (Hermes approved 4 in-scope prompts: 2 scratch file reads, a `find`, the review.md creation); pane killed when done. Full review: `docs/sessions/2026-12-26_phase0_sentinel_review_r4.md` (14.5 KB). Hermes' own direct pass preceded it; the syntax error below was caught by agy AND independently confirmed by Hermes' if/end-if line count (4 ifs vs 3 end ifs file-wide).

Verdict: **YES — safe to proceed to step 8 after two checks.**

1. **Blocker 1 (new) — phase0.vhd does not compile:** the 21:03 rising-edge-reset edit dropped one `end if;`. `clk_div` has three open ifs (:62 rising_edge, :63 resetn_sync2, :74 counter-compare) but only two closes (:78, :79) — :80 hits `end process;` with the rising_edge if unclosed. GHDL/xvhdl/synth_design all abort. User fix: add `end if;` before :80. Nit 1: `resetn_sync2` left in the :60 sensitivity list — agy verified simulation-safe (NBA updates land one delta after the clk edge, so the extra wakeup sees `rising_edge(clk)`=false) and synthesis-ignored; cosmetic cleanup to `process (clk)`. Step 7 re-opened in the TODO.
2. **Blocker 2 (conditional) — GND xlconstant value unprovable from the repo:** IP default `CONST_VAL = 1` (component.xml:168/:261; vl wrapper `parameter CONST_VAL = 1`; .bd carries `CONFIG.CONST_VAL`). agy's rigorous answer to Hermes' question (i): Vivado's VHDL netlist omits IP parameters from ALL BD component declarations regardless of value (none of the 6 components here carry generics) → `design_1.vhd` is value-ambiguous; the truth is in design_1.bd on Windows. User check: double-click the GND block → "Const Val" must read 0. If left at 1: `pl_clk_gen.reset` stuck '1' → MMCM (MMCME4_ADV.RST active-high) held in continuous reset → clk_out1 never toggles, locked never rises → proc_sys_reset/ILA/phase_0 all clockless: no blink, "No debug cores detected", `mrd` hangs — a silent 100%-dead PL.
3. **Round-3 fixes confirmed:** Major 1 hazard (a) fixed (inverter gone; MMCM runs whenever pl_clk0 is alive → LPF always has edges → warm reset registered; contingent on check 2). Major 2 semantically correct (sync reset → FDRE with dedicated SR pins, no recovery/removal checks) once Blocker 1 is fixed; power-up initializers (`:= '0'` → bitstream INIT=0) verified deterministic. Major 3 accepted per the user's Vivado user-editable-wrapper setting — agy's repo-side note: step 8 keeps all AXI signals internal to design_1, so its external ports (pl_clk0/pl_resetn0/probe0) don't change and the hand wrapper stays compatible.
4. **Minor 1 — dcm_locked='1' (:116):** mitigated in the manual xsdb flow (pl_resetn0 released long after MMCM lock), but a real defect in: PL re-program over a running PS (DONE rises with pl_resetn0 already '1' → ~16 pre-lock cycles ≈160 ns → release before lock → SmartConnect wedge), automated FSBL/BOOT.BIN flows, and BD simulation. Wire locked→dcm_locked when opening the BD for step 8 (fan out to xlconcat too).
5. 21:19 netlist sweep: clean — port/wrapper/phase_0 consistency exact, ILA wiring intact (In0=pmod_out, In1=locked), single clock domain, no regressions; unconnected interconnect_aresetn/bus_struct_reset/peripheral_reset/mb_reset expected until step 8.

Must-do order (agy): 1) `end if;` + sensitivity cleanup → GHDL re-verify; 2) BD: GND Const Val = 0; 3) step 8: locked→dcm_locked + AXI recipe; 4) step 11 XDC: F8/leds[1] + E8/leds[0], LVCMOS18.

**Post-round-4 fix (2026-12-26 ~21:45, user-approved):** Hermes applied the Blocker 1 minimal fix to `phase0/phase0.vhd` — added `end if;` before `end process;` (sensitivity-list Nit 1 deliberately left untouched) — and verified with `ghdl -a --std=08` (exit=0, clean). This is the only RTL edit Hermes has made in this project, under the user's explicit "fix the blocker for me" instruction; the standing rule remains user-writes-RTL. Blocker 2 (GND Const Val = 0 in the BD) still requires the user's Vivado GUI check — not fixable from the repo.

**Post-round-4 edit #2 (2026-12-26 21:32, user):** user restructured the `clk_div` else branch — moved `clk_div_counter1 <= +1` into a new explicit `else` of the 2 Hz compare, with self-assignments (`led1_signal <= led1_signal`, `clk_div_counter2 <= clk_div_counter2`) "to remove unwanted latches." Hermes check (direct AI reading per standing rule + mechanical if/end-if count): syntax balanced (4 `if…then` at :51/:62/:63/:73 vs 4 `end if` at :54/:81/:82/:83), behavior identical to pre-edit (last-assignment-wins made the old top-level increment equivalent on both paths). No latches ever existed here — `clk_div` is a clocked process; an unassigned path infers FF-with-enable, never a latch (latches are a COMBINATIONAL-process hazard). The self-assignments synthesize to identical hardware (Vivado absorbs them); the "explicit else avoids latches" instinct is correct only for combinational processes. Misconception corrected in chat. File now 86 lines, `end process` at :84; sensitivity-list nit (:60) still open/optional.

## 📎 Appendix A — full agy explanation (Scout, gemini-4-hydrogen-medium, 2026-12-26)

Big Picture

On the AMD Kria KR260 board, Phase 0 is your first hardware proof-of-life over JTAG (the hardware debug cable interface): you want to load a circuit into the PL (Programmable Logic, the blank FPGA fabric of wires, lookup tables, and flip-flops) and prove three things work together. Those three proofs are blinking the UF1 LED at roughly 1 Hz, capturing that blink signal on an ILA (Integrated Logic Analyzer, an on-chip logic oscilloscope), and reading a fixed magic number from a tiny read-only register over AXI-Lite (a simple single-read/single-write on-chip register bus) using the xsdb debugger's mrd command. Right now, your VHDL file phase0/phase0.vhd does not even pass the first compiler check, and the surrounding block design, constraints, and wrapper still diverge from the phase1/TODO_phase0.md plan.

(Group A/B/C items below reflect the state at explanation time; compile blockers A1–A3 were fixed by the user the same day and items 4–10 are dispositioned by D1–D6 above. Kept verbatim for the record.)

Group A: Compile Blockers (Nothing Else Matters Until the File Analyzes)

Before a simulator like GHDL or a synthesizer like Vivado can build hardware, it runs an analyze step (the compiler's first pass that checks syntax, names, and bit widths on a single file). Because phase0.vhd fails analysis today, no circuit can be built or simulated from it at all.

1. Literal width mismatch on phase0.vhd line 56

The code currently says:
  constant clk_div_2Hz : std_logic_vector (24 downto 0) := x"17D783F";

In VHDL, a std_logic_vector is a fixed-width bundle of digital wires, and a literal (a constant value written directly in code) like x"17D783F" has its own fixed wire width. Each hex digit expands to exactly 4 binary wires, so 7 hex digits produce a 28-bit bundle (0001_0111_1101_0111_1000_0011_1111). On the left side of the assignment, you declared a 25-bit bundle (wires 24 down to 0). Unlike software languages that quietly chop off or pad integers, VHDL treats a 28-wire bundle plugged into a 25-wire socket as a physical wiring mismatch and refuses to compile, which is why GHDL reports "string length does not match that of anonymous integer subtype".

The numeric value itself, 24,999,999, is exact: at 100 MHz, counting 0 through 24,999,999 takes 25,000,000 clock ticks (a 4.00 Hz tick), which you already fixed since the December 6 review. Only the literal's width is wrong. In hardware terms, the constant only needs 25 wires, not 28. You can fix it by expressing the constant as an unsigned or 25-bit vector using to_unsigned(24999999, 25), or by concatenating a 1-bit prefix onto a 6-hex-digit (24-bit) literal:
  constant clk_div_2Hz : std_logic_vector (24 downto 0) := '1' & x"7D783F";

(Hermes note: to_unsigned alone returns an unsigned type — wrap it as std_logic_vector(to_unsigned(24999999, 25)). The '1' & x"7D783F" form is exact: 24,999,999 = 0x17D783F, low 24 bits = 0x7D783F. The user instead widened the vector + counter to 28 bits — equally valid, widths now match.)

2. Undeclared resetn_sync2 on phase0.vhd lines 65 and 67

The Behavioral block's process says:
  process (clk, resetn_sync2)
  ...
  if resetn_sync2 = '0' then

In VHDL, an entity (the external chip boundary listing input and output pins) can have one or more architectures (internal circuit descriptions wired inside that entity). Any signal declared inside one architecture is a private internal wire inside that box; another architecture cannot see it. In phase0.vhd, resetn_sync1 and resetn_sync2 are declared on line 41 inside architecture Sync, while lines 65 and 67 live inside architecture Behavioral. When the compiler analyzes Behavioral, it looks up resetn_sync2 in Behavioral's local wires and in the entity's pins, finds nothing, and aborts.

3. One entity, two architectures (lines 40-52 and 54-86)

Right now phase0.vhd defines architecture Sync (lines 40-52) containing a 2-FF synchronizer (two flip-flops wired in series on the destination clock so an unsynchronized signal settles before downstream logic reads it) that drives nothing on the entity's output pins, followed by architecture Behavioral (lines 54-86) containing the blink counters. There is no configuration declaration (a VHDL rule that explicitly tells tools which architecture to plug into an entity when multiple exist).

During elaboration (the stage where the tool stitches entities and architectures into one complete circuit), a simulator or synthesizer picks only one architecture per entity. Without a configuration declaration, which one gets chosen depends on the tool (often whichever appeared last in the file). That means either Sync is chosen—building two flip-flops connected to nothing and leaving the LEDs dark—or Behavioral is chosen, dropping the reset synchronizer completely. In hardware, you want one unified circuit inside a single architecture where the reset logic and the counters live together (or where the block design handles reset synchronization externally, as described in item 6). Merging the two architectures into one eliminates the ambiguity and lets the counter process see the reset signal directly.

Group B: Spec Deviations vs phase1/TODO_phase0.md

Once phase0.vhd compiles, the next set of issues is that the circuit and surrounding files do not yet match the Phase 0 specification in phase1/TODO_phase0.md.

4. Entity ports do not match TODO step 7

Your entity at lines 32-38 exposes clk, leds (2 bits), pmod_out (4 bits), and resetn (active-low). TODO step 7 specifies exactly three ports: clk, srst (an active-high synchronous reset), and a single 1-bit output named uf1.

In hardware, every port on the top-level entity becomes a physical wire leaving your RTL block. Having leds(1 downto 0) and pmod_out forces the wrapper and constraints file to route extra pins that the spec does not ask for, and naming the reset resetn signals an active-low convention when the rest of the Phase 0 path expects active-high srst. Changing the entity port list to clk, srst, and uf1 aligns your RTL socket with the block design, wrapper, and constraints.

(Disposition: D1 — user keeps the RTL naming; "matches Vitis better".)

5. Missing phase0/phase0.xdc constraints file (TODO step 11)

There is no phase0/phase0.xdc file yet. An XDC (Xilinx Design Constraints) file tells Vivado which physical silicon ball on the FPGA package each VHDL port connects to, and what voltage standard that pin's I/O bank uses. Without it, Vivado either picks random pins or refuses to generate a bitstream (the binary file that configures the PL) with DRC errors (NSTD-1 and UCIO-1).

On the KR260, UF1 connects to package pin F8 in I/O bank 66. Bank 66 is powered by the VCCO_HPA rail, which the K26 datasheet limits to 1.0-1.8 V. That means you must set the IOSTANDARD (the electrical signaling standard for the pin) to LVCMOS18 (1.8 V CMOS logic). Using LVCMOS33 (3.3 V) on a 1.8 V bank is electrically invalid—Vivado will reject it, and on hardware it mismatches the bank voltage. In the XDC, you also should not write a manual create_clock for pl_clk0 or Clock Wizard outputs: Vivado auto-derives those clocks from the PS (Processing System, the hard ARM CPU block) IP, and adding a duplicate create_clock can confuse timing analysis. After building, run report_clocks in Vivado to confirm the auto-derived clocks appear.

(Disposition: D5 — XDC will come later, created in Vivado.)

6. Reset strategy and why the board will not blink immediately (TODO steps 10 and C16)

Currently, phase0/desing_1.vhd wires raw pl_resetn0 from the PS directly into phase_0's resetn port. In your Sync architecture, that reset is only sampled on rising_edge(clk), meaning if the clock is stopped, the flip-flops never reset. In your Behavioral architecture, it is used asynchronously inside if resetn_sync2 = '0' then, which wires resetn_sync2 into the async-clear pin of every counter flip-flop (a 1-bit memory element that captures its input on a clock edge).

TODO step 10 calls for a Processor System Reset IP block inside the Vivado block design instead of hand-rolling reset logic in phase0.vhd. That IP takes pl_resetn0 (active-low from the PS), peripheral_reset, and the Clock Wizard's locked signal (which stays 0 until the clock is stable), and outputs an active-high synchronous reset (srst) built with an async-assert / sync-release circuit (it forces flip-flops into reset immediately when reset asserts, even without a clock, then releases reset cleanly on a rising clock edge so flip-flops do not wake up on different cycles or suffer metastability, where a flip-flop gets stuck between 0 and 1). Your phase_0 module then simply checks if srst = '1' then inside if rising_edge(clk) then.

Also keep in mind a hardware reality from TODO step C16: when you first program the PL over JTAG, the PS-PL isolation gates are still closed and pl_resetn0 stays asserted low. Until you run psu_init.tcl and the isolation-removal commands in xsdb, the clock and reset keep your counter frozen, so seeing no blink right after programming is normal, not a hardware bug.

(Disposition: D2 — reset from the PS via the basic MPSoC setup; reset wizard + clock wizard to be added in the BD later, D3.)

7. ILA probe0 taps pmod_out instead of uf1 (TODO step 9)

In phase0/desing_1.vhd line 55, probe0 on the block design is wired to pmod_out, which carries bits 7 down to 4 of clk_div_counter_pmod—a free-running counter toggling at hundreds of kilohertz to megahertz. When the ILA captures probe0, it will record fast counter noise rather than the ~1 Hz uf1 blink signal required for Phase 0 proof item 2. Once phase_0 exposes uf1, wire probe0 (configured as 1 bit, or alongside the counter if you want both) directly to the uf1 net.

(Disposition: D4 — ILA in the BD, pins connected there; tap leds(1), the ≈1 Hz blink.)

8. Wrapper file typo and stale wiring (phase0/desing_1.vhd)

Your hand-written wrapper is named phase0/desing_1.vhd instead of design_1_wrapper.vhd. More importantly, it still maps leds(1 downto 0), routes raw pl_resetn0 directly to phase_0, and does not reflect the Clock Wizard or Processor System Reset block. When you finish the Vivado block design, Vivado can auto-generate design_1_wrapper.vhd (or you can update it cleanly) so the top-level port is uf1 and the internal clock/reset wires match the block design outputs.

(Disposition: D3 — "you win": wizards to be added, wrapper renamed/regenerated when the BD is final.)

9. Clocking bypasses the Clock Wizard (TODO step 6)

Right now, pl_clk0 (100 MHz from the PS) feeds phase_0 directly. TODO step 6 specifies routing pl_clk0 through a Clock Wizard so the whole bring-up path (AXI SmartConnect, magic register, ILA, and blink counter) shares one clean, locked clock net. Using pl_clk0 directly at 100 MHz works if you document it as an intentional deviation, but adding the Clock Wizard gives you the locked signal needed by the Processor System Reset block.

(Disposition: D3 — Clock Wizard will be added.)

10. Block design pieces do not exist yet (TODO steps 5-10)

All of the Vivado GUI block-design pieces remain to be built on Windows: the Zynq UltraScale+ MPSoC IP with PL0 clock and M_AXI_HPM0_LPD enabled; an AXI SmartConnect (a bridge that translates full AXI4 burst transactions from M_AXI_HPM0_LPD down to simple AXI-Lite single-word transactions); the tiny read-only magic AXI-Lite register slave; the ILA; the Processor System Reset IP; and assigning the slave's base address in the Vivado Address Editor. Without SmartConnect and an assigned address, you cannot wire an AXI-Lite slave to HPM0_LPD or read it with mrd.

(Disposition: D6 — BD in progress in Vivado.)

11. Hardware loop untouched (TODO steps 13-21)

The physical board workflow has not started yet: exporting the .xsa (Xilinx Support Archive containing the bitstream and psu_init.tcl), connecting USB JTAG to CC J4 (the on-board FTDI chip), programming the PL, halting the PS, running psu_init.tcl plus psu_ps_pl_isolation_removal and psu_ps_pl_reset_config in xsdb, refreshing the hardware target so the ILA sees a running clock, and collecting the three proofs.

Group C: Nits

12. Stale comments on lines 56-59 say "32-bit" for clk_div_2Hz (25 bits), clk_div_counter1 (25 bits), clk_div_counter2 (2 bits), and clk_div_counter_pmod (8 bits). Update those comments when you edit the file so future readers are not misled. (Still open — user's file.)

13. In architecture Sync (line 44), the sensitivity list (the signals that wake up a simulator process) says process (clk, resetn), even though the body only checks rising_edge(clk). That means a resetn change wakes the simulator for no reason; harmless in hardware, and it disappears once you remove the Sync architecture or drop resetn from the list. (Resolved by the user's merge — sync process is now process (clk).)

14. When collapsing leds(1 downto 0) down to the single uf1 port, keep clk_div_counter2(1) as the driver for uf1. Because clk_div_counter1 ticks at 4 Hz and clk_div_counter2 counts those ticks, bit 0 toggles at 2 Hz and bit 1 toggles at 1 Hz (a clean 50% duty square wave), whereas led1_signal toggles at 2 Hz. (Adapted by D1: leds(1) is the ≈1 Hz blink for F8.)

15. Git hygiene: phase0/, phase1/, docs/, and AGENTS.md are all currently untracked in your repository, and the last commit is docs-only. Keep track of what you want committed when you are ready (you manage git yourself). (User: push deferred until "all good".)

The Single Most Important Next Step

Fix the two compile errors in phase0/phase0.vhd—collapse the two architectures into one, fix the 25-bit literal width on line 56, and update the entity ports to clk, srst, and uf1—then re-run GHDL to confirm the file analyzes cleanly. Until GHDL can analyze phase0.vhd without errors, neither simulation nor Vivado synthesis can build any hardware from your code.

(Hermes addendum: compile errors were fixed the same day — GHDL analyze clean. Ports were kept per D1, so the port-rename part of this step is superseded.)