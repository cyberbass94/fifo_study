## Design Review: `phase0/phase0.vhd`, `phase1/desing_1.vhd`, and `phase1/sync_fifo.vhd`

---

### Blockers

1. **Multi-driven output nets `leds(1)` and `pmod_out(3 downto 0)`**
   - **Location:** [phase0/phase0.vhd](file:///home/kylie/repos/fifo_study/phase0/phase0.vhd#L49-L50), [phase0/phase0.vhd](file:///home/kylie/repos/fifo_study/phase0/phase0.vhd#L58-L59)
   - **What is wrong:** `leds(1)` is driven concurrently at line 49 (`leds(1) <= clk_div_counter2(1);`) AND inside `process (clk, resetn)` at line 58 (`leds <= "00";`). Likewise, `pmod_out` is driven concurrently at line 50 (`pmod_out <= clk_div_counter_pmod(7 downto 4);`) AND inside the process at line 59 (`pmod_out <= "0000";`). Meanwhile `leds(0)` is only assigned at line 58 (under `if resetn = '0'`) and never updated on `rising_edge(clk)`.
   - **Why it matters on THIS hardware:** Vivado synthesis rejects multi-driven nets (`[Synth 8-6859]`) and cannot elaborate a valid netlist for the K26 PL. In simulation, once the counters become non-zero while the process still holds its reset-branch driver at `'0'`, both `leds(1)` and `pmod_out` resolve to `'X'`, poisoning both the LED output and the ILA `probe0` input.
   - **Suggested fix:** Remove lines 58–59 from the process. Because `clk_div_counter2` and `clk_div_counter_pmod` already reset to `(others => '0')` (lines 55–56), the concurrent assignments (or replacing `leds`/`pmod_out` with a single `uf1` output) will hold the ports low during reset with a single driver.

2. **Missing XDC constraints file and top-level port mismatch for KR260 LED UF1**
   - **Location:** `phase0/` (no `.xdc` file present) and [phase1/desing_1.vhd](file:///home/kylie/repos/fifo_study/phase1/desing_1.vhd#L15-L19)
   - **What is wrong:** There is no `.xdc` file in `phase0/`. In addition, `design_1_wrapper` exposes `leds : out std_logic_vector (1 downto 0)` (lines 16–18) instead of the 1-bit `uf1` port mandated by [phase1/TODO_phase0.md](file:///home/kylie/repos/fifo_study/phase1/TODO_phase0.md#L45) and [phase1/TODO_phase0.md](file:///home/kylie/repos/fifo_study/phase1/TODO_phase0.md#L53-L56).
   - **Why it matters on THIS hardware:** Vivado `write_bitstream` fails hard DRC (`[DRC NSTD-1]` / `[DRC UCIO-1]`) if any top-level port lacks a `PACKAGE_PIN` and `IOSTANDARD`. On KR260, UF1 is package pin **F8** in bank 66 (`VCCO_HPA` = 1.0–1.8 V), so leaving `leds(1 downto 0)` unconstrained blocks bitstream generation, and defaulting bank 66 to `LVCMOS33` fails bank voltage DRC. Furthermore, `leds(0)` is stuck at `'0'` in `phase_0`, so exporting 2 bits forces you to either constrain an unused pin (e.g., `E8` for UF2) or fail DRC.
   - **Suggested fix:** Change the top-level wrapper and `phase_0` output from `leds(1 downto 0)` to `uf1 : out std_logic`, and add `phase0/phase0.xdc` containing:
     ```tcl
     set_property PACKAGE_PIN F8 [get_ports uf1]
     set_property IOSTANDARD LVCMOS18 [get_ports uf1]
     ```
     (Check first whether the KR260 board preset already constrains `som240_1_d13` / `F8` to avoid duplicate constraints; do not add a manual `create_clock` for `pl_clk0`.)

3. **`phase1/sync_fifo.vhd` does not compile and misses most of the M1.1 interface**
   - **Location:** [phase1/sync_fifo.vhd](file:///home/kylie/repos/fifo_study/phase1/sync_fifo.vhd#L1-L9)
   - **What is wrong:**
     - Missing `library IEEE; use IEEE.STD_LOGIC_1164.all;`, missing `entity sync_fifo is ... end entity sync_fifo;`, and missing `architecture`.
     - Syntax typo `downbto` instead of `downto` on line 4 and line 7.
     - Missing `generic (DATA_WIDTH : positive := 8; DEPTH : positive := 16)` required by [kr260_custom_soc_roadmap.md](file:///home/kylie/repos/fifo_study/kr260_custom_soc_roadmap.md#L43) (widths are hardcoded to 8 bits).
     - Missing mandatory ports `wr_en`, `rd_en`, and `count`, and mismatched port names `data_in` (spec: `wr_data`), `data_out` (spec: `rd_data`), and `reset` (spec: `srst`).
   - **Why it matters on THIS hardware:** This file cannot pass GHDL or Vivado analysis, has no way to accept or pop data without `wr_en`/`rd_en`, and cannot be instantiated by M1.2 `async_fifo` or an M1.1 self-checking testbench without breaking the roadmap contract.
   - **Suggested fix:** Replace the fragment with a complete `entity sync_fifo` matching M1.1: generics `DATA_WIDTH : positive` and `DEPTH : positive`, ports `clk`, `srst`, `wr_en`, `wr_data`, `full`, `rd_en`, `rd_data`, `empty`, `count`, and implement the synchronous BRAM-inferable memory + read/write pointers + corner protections (`wr_en` ignored when `full='1'`, `rd_en` ignored when `empty='1'`).

---

### Major

4. **Raw `pl_resetn0` wired directly as an async reset (violates Phase 0 reset spec & pre-`psu_init` sequencing)**
   - **Location:** [phase1/desing_1.vhd](file:///home/kylie/repos/fifo_study/phase1/desing_1.vhd#L46), [phase1/desing_1.vhd](file:///home/kylie/repos/fifo_study/phase1/desing_1.vhd#L56), [phase0/phase0.vhd](file:///home/kylie/repos/fifo_study/phase0/phase0.vhd#L37), [phase0/phase0.vhd](file:///home/kylie/repos/fifo_study/phase0/phase0.vhd#L51-L53)
   - **What is wrong:** `design_1` exports raw `pl_resetn0` directly to `phase_0.resetn`, and `phase_0` uses active-low asynchronous reset (`if resetn = '0'`), deviating from [phase1/TODO_phase0.md](file:///home/kylie/repos/fifo_study/phase1/TODO_phase0.md#L45) and [phase1/TODO_phase0.md](file:///home/kylie/repos/fifo_study/phase1/TODO_phase0.md#L51), which require a **Processor System Reset** (`proc_sys_reset`) driving an active-high synchronous `srst`.
   - **Why it matters on THIS hardware:** On K26, `pl_clk0` may be stopped and `pl_resetn0` is held `'0'` after JTAG `Program Device` until `psu_init.tcl`, `psu_ps_pl_isolation_removal`, and `psu_ps_pl_reset_config` run. Feeding raw `pl_resetn0` directly as an asynchronous reset across multi-bit fabric counters means reset de-assertion occurs asynchronously to `pl_clk0`, risking recovery/removal violations and staggered counter release. Using `proc_sys_reset` inside `design_1` (fed by `pl_clk0` / Clock Wizard `locked` and `pl_resetn0`) holds `peripheral_reset` (`srst`) asserted cleanly until both clock lock and `psu_ps_pl_reset_config` release `pl_resetn0`, and releases `srst` synchronously to `clk` (while VHDL `:= (others => '0')` GSR initializers keep FFs zeroed even before `pl_clk0` starts).
   - **Suggested fix:** Add a `proc_sys_reset` block (and Clock Wizard if keeping the step 6 template, gating `dcm_locked`) inside `design_1`, export its active-high `peripheral_reset` (`srst`) to `phase_0`, rename `resetn` to `srst` in `phase_0`, and change lines 51–60 of `phase0.vhd` to:
     ```vhdl
     process (clk)
     begin
       if rising_edge(clk) then
         if srst = '1' then
           ...
         else
           ...
         end if;
       end if;
     end process;
     ```

5. **ILA `probe0` is tapped on `pmod_out` instead of the `uf1` LED / blink counter, and Phase 0 wrapper lives in `phase1/desing_1.vhd`**
   - **Location:** [phase1/desing_1.vhd](file:///home/kylie/repos/fifo_study/phase1/desing_1.vhd#L22), [phase1/desing_1.vhd](file:///home/kylie/repos/fifo_study/phase1/desing_1.vhd#L30), [phase1/desing_1.vhd](file:///home/kylie/repos/fifo_study/phase1/desing_1.vhd#L47), [phase1/desing_1.vhd](file:///home/kylie/repos/fifo_study/phase1/desing_1.vhd#L55)
   - **What is wrong:** `probe0` (4 bits) is connected only to `pmod_out` (`clk_div_counter_pmod(7 downto 4)`), so the ILA never captures `leds`/`uf1` or `clk_div_counter1`/`clk_div_counter2` as required by [phase1/TODO_phase0.md](file:///home/kylie/repos/fifo_study/phase1/TODO_phase0.md#L50) and [phase1/TODO_phase0.md](file:///home/kylie/repos/fifo_study/phase1/TODO_phase0.md#L80). In addition, the file is misnamed `desing_1.vhd` and placed in `phase1/` instead of `phase0/design_1_wrapper.vhd` (and note: the magic AXI-Lite slave on `M_AXI_HPM0_LPD` from step 8–9 is not observable at this wrapper boundary—ensure it exists inside `design_1`).
   - **Why it matters on THIS hardware:** Even after fixing the multi-driver bug, capturing only `pmod_out` proves a 3.125 MHz / 390.625 kHz free-running counter rather than the ~1 Hz `uf1` blink path (`leds(1)`), failing Phase 0 proof item 2 (`TODO_phase0.md` step 19). Also, Vivado BD wrapper generation expects `design_1_wrapper.vhd`, not `phase1/desing_1.vhd`.
   - **Suggested fix:** Move and rename the wrapper to `phase0/design_1_wrapper.vhd` (or regenerate it from Vivado after updating `design_1`), and wire `probe0` to include `uf1` along with the counter bits (e.g., expose `uf1` and `pmod_out(2 downto 0)` or `clk_div_counter1` MSBs on a 4-bit probe bus, or probe `uf1` directly on a 1-bit/multi-probe ILA inside the BD). Confirm `M_AXI_HPM0_LPD -> AXI SmartConnect -> magic AXI-Lite slave` is present and mapped in `design_1`.

---

### Minor

6. **Off-by-one divider count at 100 MHz (`25,000,001` cycles instead of `25,000,000`)**
   - **Location:** [phase0/phase0.vhd](file:///home/kylie/repos/fifo_study/phase0/phase0.vhd#L42), [phase0/phase0.vhd](file:///home/kylie/repos/fifo_study/phase0/phase0.vhd#L62), [phase0/phase0.vhd](file:///home/kylie/repos/fifo_study/phase0/phase0.vhd#L66-L68)
   - **What is wrong:** `clk_div_4Hz` is `x"017D7840"` (`25,000,000`). Because `clk_div_counter1` counts from `0` up to `25,000,000` before resetting to `0`, each tick of `clk_div_counter2` takes `25,000,001` cycles (0.25000001 s at 100 MHz). Note that `leds(1) <= clk_div_counter2(1)` actually divides by another 4, giving a **~1 Hz blink (1.00000004 s period, 50% duty cycle)**, whereas `led1_signal` (dead code) toggles at 4 Hz (2 Hz blink).
   - **Why it matters on THIS hardware:** Visually indistinguishable on an LED, so low risk for Phase 0, but off-by-one divider math will break protocol timing later (e.g., M1.3 UART baud generator).
   - **Suggested fix:** Use `25_000_000 - 1` (`x"017D783F"`) or `to_unsigned(24_999_999, 25)` so the period is exact, and use a clear constant name (e.g., `DIV_4HZ_MAX`).

7. **Dead signal `led1_signal` and undriven `leds(0)`**
   - **Location:** [phase0/phase0.vhd](file:///home/kylie/repos/fifo_study/phase0/phase0.vhd#L46), [phase0/phase0.vhd](file:///home/kylie/repos/fifo_study/phase0/phase0.vhd#L57), [phase0/phase0.vhd](file:///home/kylie/repos/fifo_study/phase0/phase0.vhd#L69)
   - **What is wrong:** `led1_signal` toggles every `clk_div_4Hz` tick (line 69) and is never read; `leds(0)` is only assigned on reset (line 58) and never driven during normal operation.
   - **Why it matters on THIS hardware:** Vivado trims `led1_signal` completely, and `leds(0)` becomes a constant `'0'` (causing wasted pin/constraint overhead if exported).
   - **Suggested fix:** Remove `led1_signal` (or drive `uf1` directly from it with a `50_000_000 - 1` half-second counter for a clean 1 Hz blink) and remove `leds(0)` by using `uf1 : out std_logic`.

8. **Oversized `clk_div_counter1` (32 bits vs 25 bits needed)**
   - **Location:** [phase0/phase0.vhd](file:///home/kylie/repos/fifo_study/phase0/phase0.vhd#L42-L43)
   - **What is wrong:** `clk_div_counter1` is 32 bits wide, even though `25,000,000` fits in 25 bits (`2^25 = 33,554,432`).
   - **Why it matters on THIS hardware:** Minor area/comparator overhead (7 extra LUT/FF bits if not trimmed).
   - **Suggested fix:** Size `clk_div_counter1` as `unsigned(24 downto 0)` (or derive width from `integer` constant `50_000_000 - 1`).

---

### Nit

9. **Misleading comments and `std_logic_vector` counter style in `phase0/phase0.vhd`**
   - **Location:** [phase0/phase0.vhd](file:///home/kylie/repos/fifo_study/phase0/phase0.vhd#L44-L45), [phase0/phase0.vhd](file:///home/kylie/repos/fifo_study/phase0/phase0.vhd#L50), [phase0/phase0.vhd](file:///home/kylie/repos/fifo_study/phase0/phase0.vhd#L62-L67)
   - **What is wrong:** Lines 44–45 comment `clk_div_counter2` (2-bit) and `clk_div_counter_pmod` (8-bit) as `-- 32-bit clock divider counter`. Line 50 comments `-- Connect the PMOD output to the lower 4 bits of the counter` while slicing `(7 downto 4)` (the **upper** 4 bits). Counters are declared as `std_logic_vector` and cast back and forth with `unsigned(...)`.
   - **Why it matters on THIS hardware:** No functional hardware impact, but misleading comments invite mistakes when tapping signals into the ILA.
   - **Suggested fix:** Declare counters directly as `unsigned`, fix the comments, and make the entity name (`phase0` vs `phase_0`) consistent with the filename if desired.

---

### Verdict

**No — this design cannot be synthesized or programmed onto the KR260 today.** Vivado synthesis will immediately abort on the multi-driven nets (`leds(1)` and `pmod_out`) in `phase0/phase0.vhd`, `write_bitstream` will fail DRC without an `.xdc` constraining the top-level LED pin (`F8`, `LVCMOS18`) and removing the unconstrained/dead `leds(0)` bit, and `phase1/sync_fifo.vhd` does not compile at all. **The single most important thing to fix first** is the Phase 0 RTL + constraint boundary: remove the duplicate drivers (lines 58–59) in [phase0/phase0.vhd](file:///home/kylie/repos/fifo_study/phase0/phase0.vhd#L58-L59), switch its ports to the spec's `clk` / synchronous `srst` / `uf1`, route `pl_resetn0` through a `proc_sys_reset` in `design_1`, move the corrected wrapper to `phase0/design_1_wrapper.vhd` with `probe0` tapping `uf1`, and add `phase0/phase0.xdc` pinning `uf1` to `F8` (`LVCMOS18`).
