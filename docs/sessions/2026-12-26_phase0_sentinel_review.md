# Phase 0 Independent Senior Review (2026-12-26)

**Scope reviewed:** `phase0/phase0.vhd`, `phase0/design_1.vhd` (generated 20:40, `numBlks=6`), `phase0/desing_1_wrapper.vhd`, and `phase0/TODO_phase0.md` (rev 2.1), with `docs/sessions/2026-12-26_phase0_rtl_fixes_and_decisions.md` as historical context.  
**User-locked facts & decisions accepted as given:** KR260 / K26 (`XCK26`), `pl_clk0` = 100 MHz (`99.999 MHz` at Clock Wizard), `UF1` = `F8` (`LVCMOS18`), `UF2` = `E8`, decisions `D1`–`D8` (including `proc_sys_reset` active-low external/aux polarity verified in the IP dialog, and `D7` ILA tap on divided clocks + `locked`).

---

## Executive Summary

Your RTL (`phase0/phase0.vhd`), clock math, and single-clock-domain wiring in the Block Design (BD) are in good shape for a first bring-up: the blink divider math is exact, all active PL logic runs in one clock domain (`clk_wiz.clk_out1`), and the `std_logic_vector` length mismatch from Round 1 is fixed.

However, **this review caught four substantive issues that Rounds 1–2 missed**, including a **wrong sign-off on the reset tree** and a **hidden bitstream-failure trap in the XDC instructions**:
1. **Reset tree bug (`Major 1`):** Feeding `NOT(pl_resetn0)` into `clk_wiz.reset` kills `proc_sys_reset`'s own clock while reset is asserted, and hardwiring `dcm_locked => '1'` lets `proc_sys_reset` release reset on unstable, pre-lock clock edges. This is risky for `AXI SmartConnect` in Step 8.
2. **XDC `leds[0]` DRC trap (`Blocker 2`):** Because `leds` is a 2-bit top-level port (`leds(1 downto 0)`), constraining `leds[0]` is **mandatory** for bitstream generation—not "optional" as `TODO_phase0.md` currently states.
3. **`phase0.vhd` reset pattern (`Major 2`):** The internal `sync` + `clk_div` code is *synchronous-assert / async-clear* (backwards from async-assert / sync-release).
4. **Wrapper ownership collision (`Major 3`):** Hand-editing `phase_0` into `desing_1_wrapper.vhd` will collide with or be wiped out when Vivado regenerates `design_1_wrapper.vhd` in Step 8.

---

## Findings (Ranked by Severity)

### Blockers

#### Blocker 1 — Step 8 AXI4-Lite path is completely absent (blocks Proof 3 and `.xsa` handoff)
- **Evidence:** `phase0/design_1.vhd:22` (`numBlks=6`), `:28-33`, `:134-139`.
- **What is happening at the silicon/tool level:** `zynq_ultra_ps_e_0` only exposes `pl_clk0` and `pl_resetn0`. The `M_AXI_HPM0_LPD` PS-to-PL AXI4 master interface (the hard ARM-to-fabric bus bridge in the Zynq UltraScale+ Low-Power Domain) is disabled, and there is no `AXI SmartConnect` (the protocol/width converter from full AXI4 bursts down to single-beat AXI4-Lite), no read-only magic register slave, and no entry in the Vivado Address Editor. Without these, `psu_init.tcl` (generated inside the `.xsa`) leaves the HPM0_LPD bridge unconfigured and unmapped; issuing `mrd` in `xsdb` will either hang the AXI bus waiting for `ARREADY`/`RVALID` or return a bus error.
- **Concrete fix:** After fixing **Major 1** and **Major 3** below, execute `TODO_phase0.md` Step 8:
  1. Enable `M_AXI_HPM0_LPD` on `zynq_ultra_ps_e_0`.
  2. Wire `maxihpm0_lpd_aclk` to `pl_clk_gen/clk_out1` (same clock net as `phase_0` and `ila_0`—keeping Step 6's single clock domain intact).
  3. Insert an `AXI SmartConnect` between `M_AXI_HPM0_LPD` and a tiny read-only magic AXI4-Lite slave (`0x600DF00D`, e.g., either a minimal 2-entity VHDL AXI4-Lite slave or an `AXI GPIO` configured all-inputs tied to an `xlconstant`).
  4. Wire `SmartConnect.aresetn` to `proc_sys_reset_0.interconnect_aresetn` (currently `UNCONNECTED` at `design_1.vhd:120`) and the slave's `s_axi_aresetn` to `proc_sys_reset_0.peripheral_aresetn`.
  5. Assign the slave in Vivado's **Address Editor** (under `M_AXI_HPM0_LPD`'s `0x8000_0000` aperture) and record the exact base address for `mrd`.

#### Blocker 2 — Step 11 XDC is missing, and `TODO_phase0.md` hides a guaranteed `write_bitstream` DRC failure on `leds[0]` *(New finding)*
- **Evidence:** `phase0/desing_1_wrapper.vhd:18` (`leds : out std_logic_vector (1 downto 0)`), `phase0/phase0.vhd:57` (`leds <= clk_div_counter2(1) & led1_signal`), `phase0/TODO_phase0.md:40` (`"(optionally E8->leds(0))"`), and `:86-89` (XDC snippet constrains only `{leds[1]}`).
- **What is happening at the silicon/tool level:** In `phase0.vhd:57`, both `leds(1)` and `leds(0)` are actively driven, and both exit the top-level entity `design_1_wrapper` (`desing_1_wrapper.vhd:18`). Vivado places a physical `OBUF` (output I/O buffer) on **every** top-level output bit. During `write_bitstream`, Vivado runs mandatory **DRC** (*Design Rule Check*) rules `UCIO-1` (unconstrained pin location: missing `PACKAGE_PIN`) and `NSTD-1` (unspecified electrical voltage standard: missing `IOSTANDARD`). Leaving `leds[0]` unconstrained is **not optional**—Vivado will refuse to generate a `.bit` file if `leds[0]` has no pin and `IOSTANDARD`. (Also note: `TODO_phase0.md:90`'s board-part auto-constraint check won't populate `leds` because `leds` is a custom wrapper port, not a BD board interface.)
- **Concrete fix:** When writing your XDC in Step 11, constrain **both** bits on bank 66 (`VCCO_HPA` = 1.8 V):
  ```tcl
  set_property PACKAGE_PIN F8 [get_ports {leds[1]}]       ;# UF1 -> DS7 (~1 Hz)
  set_property IOSTANDARD LVCMOS18 [get_ports {leds[1]}]
  set_property PACKAGE_PIN E8 [get_ports {leds[0]}]       ;# UF2 -> DS8 (~2 Hz)
  set_property IOSTANDARD LVCMOS18 [get_ports {leds[0]}]
  ```
  *(Alternatively, if you only want to drive `F8`, narrow `leds` to 1 bit at the top level.)*  
  *(Note: `pmod_out` does **not** need XDC pin constraints because it stays internal to `design_1_wrapper` -> `probe0` -> `ila_0`.)*

---

### Majors

#### Major 1 — Reset-tree flaw: `clk_wiz.reset` kills `proc_sys_reset`'s own clock, and `dcm_locked => '1'` releases reset onto an unlocked clock *(New finding — corrects Round 2)*
- **Evidence:** `phase0/design_1.vhd:99-112` (`not_gate` drives `pl_clk_gen.reset` from `NOT(zynq_ultra_ps_e_0_pl_resetn0)`), `:118` (`dcm_locked => '1'`), `:125` (`slowest_sync_clk => \^pl_clk0\`, which is `pl_clk_gen.clk_out1`). Compare `phase0/TODO_phase0.md:38` and `docs/sessions/2026-12-26_phase0_rtl_fixes_and_decisions.md:101`.
- **What is happening at the silicon/tool level:** This wiring creates **two hardware hazards**:
  1. **Warm-reset deadlock (missed reset assertion):** `proc_sys_reset` does **not** sample `ext_reset_in` (`pl_resetn0`) asynchronously; it clocks `ext_reset_in` through a multi-stage synchronizer/filter clocked by `slowest_sync_clk` (`clk_out1`). Meanwhile, `pl_clk_gen.reset` connects to the **asynchronous** `RST` pin of the UltraScale+ `MMCME4_ADV` (*Mixed-Mode Clock Manager*). The instant `pl_resetn0` drops to `'0'`, `not_gate` asserts `RST = '1'` and **immediately stops `clk_out1`**. With no clock edges, `proc_sys_reset_0` freezes and **never** sees `ext_reset_in = '0'`. When `pl_resetn0` later returns to `'1'`, `ext_reset_in` is already `'1'` before `clk_out1` produces edges—so `peripheral_aresetn` stays `'1'` the whole time and your PL logic never resets on a PS-initiated warm reset (e.g., `psu_ps_pl_reset_config` or software resets).
  2. **Premature release before clock lock (Round 2's assumption was incorrect):** Round 2 claimed `proc_sys_reset` self-stalls with "no edges" while `clk_wiz` restarts. That is false for an UltraScale+ `MMCME4_ADV`: once `RST` de-asserts (`'1' -> '0'`), `CLKOUT0` (`clk_out1`) begins toggling **immediately** with unstable, slewing frequency/phase while the VCO spends tens of microseconds acquiring lock. Because `dcm_locked` is hardwired to `'1'`, `proc_sys_reset_0` counts ~16 of those pre-lock edges and releases `peripheral_aresetn` to `'1'` **before `pl_clk_gen_locked` rises**. A simple blink counter usually survives that, **but in Step 8 `AXI SmartConnect` requires >=16 clean clock cycles of `aresetn` on a stable clock**—releasing `SmartConnect` onto an unlocked clock (or missing a warm reset) can wedge the AXI bridge and hang `mrd`.
- **Concrete fix:**
  1. Remove `not_gate` (`util_vector_logic_0`) from the BD.
  2. Tie `pl_clk_gen.reset` (`clk_wiz`) to constant `'0'` (GND) so the MMCM runs and locks automatically whenever `pl_clk0` is active, even while `pl_resetn0 = '0'`.
  3. Wire `pl_clk_gen.locked` (`pl_clk_gen_locked`) into `proc_sys_reset_0.dcm_locked` (replacing `'1'`). Note that `pl_clk_gen_locked` can still fan out to `xlconcat_0.In1` for the ILA at the same time.  
  *Bonus benefit:* `dbg_hub`/`ila_0` will now have a running clock as soon as `psu_init` starts `pl_clk0`, even before `pl_resetn0` is released.

#### Major 2 — `phase0.vhd` reset circuit is synchronous-assert / async-clear, not async-assert / sync-release *(New finding)*
- **Evidence:** `phase0/phase0.vhd:41` (`resetn_sync1`, `resetn_sync2`), `:49-55` (`sync : process (clk)`), `:60-67` (`clk_div : process (clk, resetn_sync2)`).
- **What is happening at the silicon/tool level:**
  - An **async-assert / sync-release** synchronizer forces its two flip-flops into reset *immediately* via their async clear pin when `resetn = '0'` (even with no clock), and releases synchronously on `rising_edge(clk)`.
  - Your `sync` process (`:49-55`) has **no** `if resetn = '0'` async branch—so `resetn_sync2` only asserts **synchronously** after 2 rising clock edges. It then feeds the **asynchronous clear (`CLR`)** pin of all 40 flip-flops in `clk_div` (`:62`).
  - This has two consequences: (1) if `clk` is stopped while `resetn = '0'` (which happens today due to Major 1!), `phase_0` cannot reset at all; (2) driving high-fanout `CLR` pins from a flip-flop (`resetn_sync2`) forces Vivado to route a dedicated `CLR` net and run recovery/removal timing checks instead of packing cleanly into synchronous `SR` pins (UG901/UG949 recommend synchronous reset for fabric counters).
  - *Note:* In the current BD, `proc_sys_reset_0.peripheral_aresetn` is **already** synchronized to `clk_out1`, so `sync` in `phase0.vhd` is acting as a harmless 2-cycle pipeline stage rather than a true CDC synchronizer (hence no `ASYNC_REG` warning).
- **Concrete fix (choose one when you next edit `phase0.vhd`):**
  - **Recommended (simplest for fabric counters):** Keep `phase_0` synchronous to `proc_sys_reset_0`: move `if resetn_sync2 = '0'` (or `if resetn = '0'` directly) **inside** `if rising_edge(clk) then` in `clk_div`, and drop `resetn_sync2` from `clk_div`'s sensitivity list.
  - **Alternative (if `phase_0` must handle an unsynchronized `resetn`):** Add `if resetn = '0' then resetn_sync1 <= '0'; resetn_sync2 <= '0';` inside `sync : process (clk, resetn)` and add `attribute ASYNC_REG` on `resetn_sync1, resetn_sync2`.

#### Major 3 — Hand-edited `desing_1_wrapper.vhd` will be overwritten or cause a duplicate-entity error in Step 8 *(New operational risk)*
- **Evidence:** `phase0/desing_1_wrapper.vhd:4-7` (stale Vivado-generated header), `:16-20` (`entity design_1_wrapper`), `:51-58` (hand-added `phase_0_inst`).
- **What is happening at the tool level:** Because `phase_0_inst` lives inside `design_1_wrapper` (`desing_1_wrapper.vhd`), when you add `M_AXI_HPM0_LPD` + `SmartConnect` + the magic slave in Step 8 and regenerate the HDL wrapper in Vivado, Vivado will either (a) generate a new `design_1_wrapper.vhd` **without `phase_0_inst` or `leds`**, colliding with `desing_1_wrapper.vhd` on duplicate `entity design_1_wrapper`, or (b) overwrite your hand edits if auto-manage is enabled.
- **Concrete fix (before Step 8):** Pick one clean ownership boundary:
  - **Option A (cleanest for BD flow):** Add `phase0/phase0.vhd` directly onto the BD canvas via **Add Module** (`phase_0` becomes a block inside `design_1`, exporting `leds` directly as a BD external port). Then remove `desing_1_wrapper.vhd` and let Vivado auto-generate and manage `design_1_wrapper.vhd`.
  - **Option B (cleanest if you want `phase_0` outside the BD):** Remove `phase_0_inst` from the BD wrapper, let Vivado own `design_1_wrapper.vhd`, and create a tiny hand-written `phase0/top.vhd` as your synthesis top that instantiates both `design_1_wrapper` and `phase_0`.

---

### Minors

#### Minor 1 — ILA trigger & liveness-proof pitfalls under D7 (`phase0/design_1.vhd:93-98, 127-133`; `phase0/phase0.vhd:57-58, 69-77`)
- **Sample rate & buffer math (verified sound):** `ila_0` runs at `99.999 MHz` (`10 ns`/sample). `pmod_out(3:0)` = `clk_div_counter_pmod(7:4)` toggles at `~3.125 MHz`, `1.563 MHz`, `781.25 kHz`, and `390.63 kHz` (`32`, `64`, `128`, and `256` samples/cycle). At Vivado's default `1024`-sample ILA depth (`10.24 µs` window), you capture `32` down to `4` full square-wave cycles—ample resolution.
- **Three pitfalls to avoid at bring-up:**
  1. **Triggering pitfall:** Do **not** set the ILA trigger to rising edge on `probe0[4]` (`locked`). By the time `psu_init` + `psu_ps_pl_reset_config` + "Refresh Device" completes so Vivado can arm `ila_0`, `locked` is already static `'1'`, so the trigger will wait forever. Trigger on `probe0[0] == R` (rising edge) or use **Trigger Immediate**.
  2. **Async probe bit:** `MMCME4_ADV.LOCKED` (`probe0[4]`) is asynchronous to `clk_out1`. Once locked it is static `'1'` and harmless, though Vivado may note an untimed path into the ILA probe if `LOCKED` isn't treated as false-path/async.
  3. **Decoupled counters:** `clk_div_counter_pmod` (`phase0.vhd:70`) and `clk_div_counter1`/`clk_div_counter2` (`:69, 73-77`) are independent counters. The ILA proves `pl_clk0 -> clk_wiz -> proc_sys_reset -> phase_0` is alive at ~100 MHz; visual observation of `UF1` is what proves `clk_div_counter1`/`2` (`leds(1)`).
- **Concrete fix:** Add a note to `TODO_phase0.md` step 19 reminding yourself to trigger on `probe0[0]` rising edge or Trigger Immediate, not `locked`.

#### Minor 2 — `TODO_phase0.md` Step 10 contains a stale/impossible reset-loop instruction *(New finding)*
- **Evidence:** `phase0/TODO_phase0.md:84` (*"feed PS `pl_resetn0` (active-low) and `peripheral_reset` (active-high) plus Clock Wizard `locked` into a Processor System Reset block... its output drives the slave's `srst`"*).
- **Why it matters:** `peripheral_reset` is an **output** of `proc_sys_reset`, not an input—and this wording previously contributed to wiring `peripheral_reset` back into `clk_wiz.reset`. Also, AXI SmartConnect and standard AXI-Lite slaves use **active-low** `aresetn` (`interconnect_aresetn` / `peripheral_aresetn`), not active-high `srst`.
- **Concrete fix:** Update Step 10's text in `TODO_phase0.md` to match the intended wiring (`ext_reset_in <= pl_resetn0`, `aux_reset_in <= '1'`, `dcm_locked <= clk_wiz.locked`, `interconnect_aresetn` -> SmartConnect, `peripheral_aresetn` -> AXI-Lite slave + `phase_0.resetn`).

#### Minor 3 — Top 3 bits of `clk_div_counter1` are permanently `'0'` and trimmed by synthesis (`phase0/phase0.vhd:42-43, 69, 73-75`) *(New finding)*
- **Evidence:** `clk_div_2Hz` (`:42`) = `x"17D783F"` = `24,999,999`, declared as `28 bits` (`27 downto 0`) along with `clk_div_counter1` (`:43`).
- **Why it matters:** `24,999,999 < 2^25` (`33,554,432`). Because `clk_div_counter1` resets to `0` upon hitting `24,999,999`, bits `(27 downto 25)` can never be `'1'`. Vivado synthesis optimizes away those 3 flip-flops as constant `'0'` (no functional bug, just extra synth/opt info warnings).
- **Concrete fix:** Optional—size `clk_div_2Hz` and `clk_div_counter1` to `25 bits` (`24 downto 0`) using `std_logic_vector(to_unsigned(24999999, 25))` (or `'1' & x"7D783F"`).

---

### Nits

1. **Vector range direction mismatch (`phase0/design_1.vhd:18` vs `phase0/desing_1_wrapper.vhd:25, 31, 47`):** `design_1.pl_resetn0` is `std_logic_vector(0 to 0)` while `rstn_signal` is `std_logic_vector(0 downto 0)`. Legal in VHDL (both are 1-element arrays), but declaring `rstn_signal` as `(0 to 0)` removes the direction mismatch.
2. **Misleading BD port names (`phase0/design_1.vhd:17-18, 92, 123`):** `design_1`'s external ports are named `pl_clk0` and `pl_resetn0`, even though they actually carry `clk_wiz.clk_out1` (synchronized/MMCM clock) and `proc_sys_reset_0.peripheral_aresetn` (synchronized PL reset), not the raw PS pins. Renaming them (e.g., `clk_100m`, `peripheral_aresetn`) reduces confusion during Step 8/11.
3. **Stale comments & cast style in `phase0/phase0.vhd` (`:42-45, 58-59`):** Comments on `:42-45` still say `"32-bit"` for 28/28/2/8-bit vectors; `:59` says `"LOWER 4 bits"` directly beneath `:58` (`"UPPER 4 bits"` on `(7 downto 4)`). Using `unsigned` signals for counters avoids repeated `std_logic_vector(unsigned(...) + 1)` casts.
4. **Actual clock frequency `99.999 MHz` (`phase0/design_1.vhd:88`):** `FREQ_HZ 99999000` makes `leds(1)` blink at `0.99999 Hz` (`10 ppm` off `1.00000 Hz`, ~0.86 s drift/day)—completely negligible for bring-up.

---

## Verification Summary Against Review Scope

- **Single clock domain & CDC:** Verified clean. Raw `zynq_ultra_ps_e_0.pl_clk0` drives only `pl_clk_gen.clk_in1`. Every synchronous PL element (`proc_sys_reset_0`, `ila_0`, and `phase_0`) is clocked by `pl_clk_gen.clk_out1`. There are no fabric CDC paths in the proof path.
- **Divider math (`phase0/phase0.vhd:42, 57-58, 69-77`):** Verified exact. Counting `0` through `24,999,999` (`x"17D783F"`) equals `25,000,000` cycles = `4.00 Hz` tick (`3.99996 Hz` at `99.999 MHz`), driving `led1_signal` (`leds(0)`) at `2.00 Hz` (50% duty) and `clk_div_counter2(1)` (`leds(1)`) at `1.00 Hz` (50% duty). `clk_div_counter_pmod(7 downto 4)` divides by `32/64/128/256`.

---

## Closing Verdict

### (a) Is the current BD + wrapper + RTL internally coherent and safe to proceed to Step 8 (AXI path) and Step 11 (XDC)?
**No — not safely as-is.** While the current RTL divider math, single-clock wiring, and port bit-widths are coherent, **three prerequisites must be addressed as you move into Steps 8 and 11**:
1. Fix the **reset tree (`Major 1`)** before relying on it for `AXI SmartConnect` in Step 8 (otherwise warm resets are dropped and `SmartConnect` can be released before MMCM lock).
2. Fix **wrapper ownership (`Major 3`)** before regenerating the BD in Step 8 (otherwise your `phase_0` instantiation will be overwritten or clash on `entity design_1_wrapper`).
3. Constrain **both `leds[1]` and `leds[0]`** in the Step 11 XDC (`Blocker 2`), since `TODO_phase0.md` currently omits `leds[0]`, which will cause `write_bitstream` to fail.

### (b) Single most important item
**Rework the reset tree in `design_1` (`Major 1`):** delete `not_gate`, tie `clk_wiz.reset` to `'0'`, and connect `clk_wiz.locked` to `proc_sys_reset_0.dcm_locked`. Unlike missing Step 8/11 items (which Vivado catches loudly with unmapped ports or DRC errors), this is a **silent hardware bug** that Round 2 incorrectly approved—it freezes `proc_sys_reset`'s clock during reset and releases reset onto an unlocked MMCM clock, risking subtle `AXI SmartConnect` hangs during your Step 19 `mrd` proof.
