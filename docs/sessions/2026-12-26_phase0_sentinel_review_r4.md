# Phase 0 Round-4 Verification Review — Sentinel Pass 2 (2026-12-26)

**Scope verified:** `phase0/phase0.vhd` (updated 21:03), `phase0/design_1.vhd` (regenerated `Sat Dec 26 21:19:20 2026`, `numBlks=6`), `phase0/desing_1_wrapper.vhd` (unchanged since 20:42), and `phase0/TODO_phase0.md` (rev 2.1), against Round-3 review (`phase0_review3/review.md`) and Round-4 directives.  
**Accepted as given (not re-litigated):** Step 11 XDC comes later (`TODO_phase0.md:96-100` now marks both `leds[1]`/`F8` and `leds[0]`/`E8` mandatory); `desing_1_wrapper.vhd` is configured in Vivado as an external user-editable wrapper so Vivado will not overwrite it; `proc_sys_reset_0` external/aux reset polarities are active-low in the IP dialog.

---

## Verification Summary (Tasks A–D)

| Task | Check | Result |
|---|---|---|
| **A. Major 1 fix** (`design_1.vhd:92-110`) | Inverter deleted; `pl_clk_gen.reset` fed by `GND_dout(0)` | **Hazard (a) (warm-reset miss) FIXED** (contingent on `GND` = `0`); **Hazard (b) (`dcm_locked => '1'`) mitigated in manual `xsdb` flow, still Minor defect for live-PS re-program / Step 8** |
| **B. `xlconstant` ambiguity** (`design_1.vhd:69-74, 92-96, 109`) | Can `design_1.vhd` confirm `GND` outputs `'0'` instead of IP default `'1'`? | **NO — `design_1.vhd` is value-ambiguous** (Vivado omits IP parameters from all BD component declarations). **Must verify `Const Val = 0` in `design_1.bd`** |
| **C. Major 2 fix** (`phase0/phase0.vhd:41-80`) | Synchronous reset moved inside `rising_edge(clk)` | **NEW BLOCKER:** missing `end if;` before `end process;` (`:80`) — fails VHDL compilation. Once fixed, synchronous `FDRE` reset is inferred cleanly; leftover `resetn_sync2` in `:60` sensitivity list is simulation-safe (cosmetic **Nit**) |
| **D. 21:19 regeneration sweep** (`design_1.vhd`, `desing_1_wrapper.vhd`) | Port maps, single clock domain, ILA probe wiring | **Clean** — no regressions; `interconnect_aresetn` unconnected (`:118`) is expected until Step 8 |

---

## Findings (Ranked by Severity)

### Blockers

#### Blocker 1 — `phase0/phase0.vhd` has a syntax error (`missing end if;`) introduced by the Major 2 edit
- **Evidence:** `phase0/phase0.vhd:60-80`:
  ```vhdl
  60:   clk_div : process (clk, resetn_sync2)
  61:   begin
  62:     if rising_edge(clk) then
  63:       if resetn_sync2 = '0' then
  ...
  74:         if (clk_div_counter1 = clk_div_2Hz) then
  ...
  78:         end if;
  79:       end if;
  80:     end process;
  ```
- **What happens at the tool level:** There are three open `if` statements (`:62`, `:63`, `:74`) and only two `end if;` statements (`:78` closes `:74`; `:79` closes `:63`). The outer `if rising_edge(clk) then` (`:62`) is never closed before `end process;` (`:80`). Both GHDL (`ghdl -a --std=08`) and Vivado synthesis (`xvhdl` / `synth_design`) will abort with a VHDL syntax error at line 80.
- **Concrete fix:** Add `end if;` between `:79` and `:80` to close `if rising_edge(clk) then` (and remove `resetn_sync2` from `:60` — see **Nit 1**), then re-run `ghdl -a --std=08 phase0/phase0.vhd` to confirm clean compilation.

#### Blocker 2 (Conditional — Unverified in Repo) — `GND` (`xlconstant`) `Const Val` defaults to `1`, not `0`, and `design_1.vhd` cannot show which value is set
- **Evidence:** `phase0/design_1.vhd:69-73` (`component design_1_xlconstant_0_0` has only `port ( dout : out std_logic_vector (0 to 0) );`, no generic), `:92-96` (`GND` instance), `:109` (`reset => GND_dout(0)`). Per `xlconstant` IP metadata (`component.xml:168, :261` verified from Vivado install), its default `CONST_VAL` is **`1`**, not `0`.
- **Rigorous answers to Task B:**
  1. **(i) Does the missing generic in `design_1.vhd` mean `CONST_VAL` is still the default `1`, or does Vivado omit generics regardless?**  
     **Vivado's BD VHDL netlist (`design_1.vhd`) omits IP parameters/generics regardless of whether they are default or non-default.** Notice that *none* of the 6 components in `design_1.vhd:28-73` (`zynq_ultra_ps_e_0_0`, `ila_0_0`, `clk_wiz_0_0`, `xlconcat_0_0`, `proc_sys_reset_0_0`, `xlconstant_0_0`) declare any `generic` clause. In Vivado IP Integrator, each IP instance gets its own per-instance wrapper component (`design_1_xlconstant_0_0`), and its configured `CONST_VAL` is baked inside that sub-IP's generated `.xci` / Verilog wrapper (`xlconstant_v1_1_vl_rfs.v`) inside the Vivado project on Windows. Therefore, the absent generic in `design_1.vhd:69-73` is **not** evidence of `1` or `0` — `design_1.vhd` is **completely value-ambiguous** (identical in text whether `Const Val = 0` or `1`).
  2. **(ii) What breaks at the silicon level if `Const Val` was left at the default `1`?**  
     `GND_dout(0)` stays permanently `'1'`, driving `pl_clk_gen.reset` (`MMCME4_ADV.RST`, active-high) HIGH forever. On UltraScale+ silicon, holding `RST = '1'` forces the MMCM (`Mixed-Mode Clock Manager`, the PLL/clock generator inside `clk_wiz`) into continuous reset:
     - `pl_clk_gen.clk_out1` (`\^pl_clk0\`) **never toggles** (dead clock), and `pl_clk_gen_locked` stays `'0'` forever.
     - Because `\^pl_clk0\` clocks `proc_sys_reset_0`, `ila_0` (and its `dbg_hub`), `phase_0`, and the future Step 8 `AXI SmartConnect` + magic slave: `leds` never blink, Vivado Hardware Manager reports **"No debug cores detected"** (even after `psu_init`), `proc_sys_reset_0` receives no clock edges, and `mrd` in Step 8 hangs the `M_AXI_HPM0_LPD` bus. It is a silent 100%-dead PL failure.
  3. **(iii) Exact check in Vivado:**  
     In Vivado's Block Design (`design_1.bd`), **double-click the `GND` (`xlconstant`) block → verify the `"Const Val"` field reads `0`** (with `Const Width` = `1`), **not** the default `1`. If it reads `1`, change it to `0`, click OK, and re-run *Validate Design* + *Generate Output Products*.

---

### Majors

*None remaining* (once **Blocker 1** and **Blocker 2** are cleared):
- **Round-3 Major 1 (Inverter / Reset-tree warm-reset deadlock — `design_1.vhd:92-124`):** The `not_gate` inverter is gone (`numBlks=6` now has `GND` instead of `util_vector_logic_0`). Assuming `GND` `Const Val = 0`, `pl_clk_gen.clk_out1` stays running whenever `zynq_ultra_ps_e_0.pl_clk0` is alive. When PS asserts a warm reset (`pl_resetn0 = '0'`), `proc_sys_reset_0` keeps receiving rising edges on `slowest_sync_clk` (`\^pl_clk0\`), its `EXT_LPF_DFF` filter samples `ext_reset_in = '0'` and asserts `peripheral_aresetn` / `interconnect_aresetn`, and de-assertion runs synchronously on a stable, locked clock. **Warm-reset hazard (a) is resolved.**
- **Round-3 Major 2 (`phase0.vhd` reset architecture):** Moving `if resetn_sync2 = '0'` inside `if rising_edge(clk)` converts all 40 flip-flops in `clk_div` from async-clear (`FDCE`) to **synchronous reset (`FDRE`)** using dedicated UltraScale+ `SR` inputs—eliminating recovery/removal timing checks and high-fanout `CLR` net routing once **Blocker 1**'s missing `end if;` is fixed.
- **Round-3 Major 3 (Wrapper ownership):** Resolved per user's Vivado-side "user can edit" external wrapper setting (accepted as given). *Repo-side note:* because Step 8 (`M_AXI_HPM0_LPD` → `AXI SmartConnect` → magic AXI-Lite slave) keeps all new AXI signals internal to `design_1`, `design_1`'s external ports (`pl_clk0`, `pl_resetn0`, `probe0`) do not need to change and `desing_1_wrapper.vhd` will stay compatible as-is.

---

### Minors

#### Minor 1 — `proc_sys_reset_0.dcm_locked` is still hardwired to `'1'` (`phase0/design_1.vhd:116`)
- **Evidence:** `phase0/design_1.vhd:116` (`dcm_locked => '1'`), while `pl_clk_gen.locked` (`pl_clk_gen_locked`, `:108`) goes only to `xlconcat_0.In1(0)` (`:129`).
- **Assessment of Task A(b) & User Input 5 (Mitigated in manual `xsdb`, still a real defect in other flows):**
  - **In your Step 16 manual `xsdb` flow (`TODO_phase0.md:113-116`), `'1'` is practically mitigated:** `psu_init` starts `pl_clk0` while `pl_resetn0` is held `'0'`, and `pl_resetn0` is not released until `psu_ps_pl_reset_config` runs milliseconds/seconds later—long after the `MMCME4_ADV` finishes locking (tens of microseconds). Because `pl_clk_gen.reset` is now tied to `'0'`, subsequent warm resets never unlock the MMCM either.
  - **However, `dcm_locked => '1'` remains a real hardware/tool defect in three situations:**
    1. **Re-programming the PL over an already-running PS** (iterating bitstreams after a prior `psu_ps_pl_reset_config`, or loading via `xmutil load-bit` / PetaLinux): when configuration completes (`DONE` rises) while `pl_clk0` is already running and `pl_resetn0` is already `'1'`, `proc_sys_reset_0` sees `ext_reset_in = '1'` and `dcm_locked = '1'`, counts just 16 pre-lock cycles (~160 ns at 100 MHz), and releases `interconnect_aresetn` / `peripheral_aresetn` **while the MMCM is still slewing/locking** (tens of µs). That can wedge `AXI SmartConnect` in Step 8.
    2. **Automated `FSBL` / `BOOT.BIN` or Tcl scripts** if `pl_resetn0` is released within microseconds of `pl_clk0` starting.
    3. **RTL/BD simulation** (Phase 1+), where `pl_resetn0` often de-asserts before the behavioral MMCM locks.
- **Concrete fix:** When you open `design_1.bd` for Step 8, wire `pl_clk_gen/locked` directly to `proc_sys_reset_0/dcm_locked` (it can fan out to both `xlconcat_0/In1` and `dcm_locked` simultaneously).

---

### Nits

#### Nit 1 — Leftover `resetn_sync2` in `clk_div` sensitivity list (`phase0/phase0.vhd:60`)
- **Evidence:** `phase0/phase0.vhd:60` (`clk_div : process (clk, resetn_sync2)`), while `:62-63` now checks `resetn_sync2 = '0'` strictly inside `if rising_edge(clk) then`.
- **Machine/simulation-level verification (Task C):**
  - **Simulation (IEEE 1076 VHDL):** No double-execution or double-counting occurs. On a `clk` `0 -> 1` edge, `sync` (`:49-55`) schedules the new `resetn_sync2` value to update **one delta cycle later**. In the `clk` edge delta cycle, `clk_div` executes using the pre-edge `resetn_sync2`. If `resetn_sync2` changes one delta cycle later, `clk_div` wakes up a second time due to `:60`, **but `clk` did not change in that delta cycle**, so `rising_edge(clk)` evaluates to `false` and `clk_div` exits immediately with zero side effects.
  - **Synthesis (Vivado):** Ignored; Vivado infers identical synchronous `FDRE` flip-flops, though linters/simulators may flag an unnecessary signal in a clocked process sensitivity list and it misleads readers into thinking reset is asynchronous.
  - **Power-up (`:= '0'` initializers at `:41-46`):** Clean on K26. Explicit VHDL signal initializers map to bitstream `INIT=0` attributes on the flip-flops. At configuration completion, `resetn_sync1`, `resetn_sync2`, all counters, and `led1_signal` power up at `0` (`leds = "00"`, DS7/DS8 off). Because `resetn` comes from `proc_sys_reset_0.peripheral_aresetn` (already synchronous to `clk_out1`), `sync` acts as a benign 2-cycle pipeline stage keeping `clk_div` held at `0` for 2 extra cycles after `peripheral_aresetn` rises, then starting deterministically from `0`.
- **Concrete fix:** Change `phase0/phase0.vhd:60` to `clk_div : process (clk)`.

#### Nit 2 — Remaining cosmetic items from Round 3 (no functional impact)
- `phase0/phase0.vhd:42-45` (comments still say `"32-bit"` on 28/28/2/8-bit vectors), `:59` (stale `"LOWER 4 bits"` comment beneath `(7 downto 4)`), and `:42-43` (top 3 bits `27 downto 25` of `clk_div_counter1` are permanently `'0'` and trimmed by synthesis).
- `phase0/desing_1_wrapper.vhd:25` (`rstn_signal` is `(0 downto 0)` vs `design_1.pl_resetn0` `(0 to 0)` at `design_1.vhd:18` — legal in VHDL, 1-bit length matches) and stale header date (`Dec 6` at `:5`) / `desing_` filename typo.

---

## 21:19 `design_1.vhd` Sweep (Task D)

- **Port & wrapper consistency:** Verified exact match across `design_1` (`design_1.vhd:15-20`), `desing_1_wrapper` (`desing_1_wrapper.vhd:27-58`), and `phase_0` (`phase0.vhd:32-38`).
- **Single clock domain:** Verified intact. Raw `zynq_ultra_ps_e_0_pl_clk0` drives only `pl_clk_gen.clk_in1` (`:106`). Output `\^pl_clk0\` (`99.999 MHz` per `:87`) drives `proc_sys_reset_0.slowest_sync_clk` (`:123`), `ila_0.clk` (`:100`), and `pl_clk0` (`:91`) → `phase_0.clk`.
- **ILA wiring:** Verified intact (`ila_0.probe0(4 downto 0)` ← `xlconcat_0_dout`, where `In0(3 downto 0)` ← `probe0(3 downto 0)` ← `phase_0.pmod_out(3 downto 0)` and `In1(0)` ← `pl_clk_gen_locked`).
- **Expected unconnected ports:** `interconnect_aresetn` (`:118`), `bus_struct_reset` (`:115`), `peripheral_reset` (`:122`), `mb_reset` (`:120`) — expected at this stage (Step 8 SmartConnect will consume `interconnect_aresetn`). No new regressions found.

---

## Closing Verdict (Task E)

### (a) Is the design safe to proceed to Step 8 (AXI path) — assuming the `xlconstant` value verifies as `0`?
**Yes, as soon as you fix Blocker 1 (`phase0.vhd` missing `end if;`) and verify Blocker 2 (`GND` `Const Val = 0`).**  
Right now, `phase0/phase0.vhd` will not compile due to the missing `end if;` at line 80, and `design_1.vhd` cannot prove `GND` isn't stuck at the `xlconstant` default `'1'`. Once those two checks pass, the clock and reset tree (`pl_clk0 -> clk_wiz(reset=0) -> proc_sys_reset_0 + phase_0 + ila_0`) is sound for adding `M_AXI_HPM0_LPD` + `AXI SmartConnect` + the magic AXI-Lite slave in Step 8 (and wiring `clk_wiz.locked -> dcm_locked` while you are in the BD).

### (b) Single most important item & remaining must-do list
- **Single most important item:** **Fix the missing `end if;` in `phase0/phase0.vhd:80` and verify `GND` (`xlconstant`) `Const Val = 0` in Vivado `design_1.bd`** — the first is a guaranteed compile blocker right now, and the second is a silent 100%-dead-clock trap if `Const Val` was left at its `1` default.
- **Remaining must-do list:**
  1. **Now (`phase0/phase0.vhd`):** Insert `end if;` before `end process;` at `:80` and remove `resetn_sync2` from `:60`; re-run `ghdl -a --std=08 phase0/phase0.vhd`.
  2. **In Vivado `design_1.bd` before Step 8:** Double-click `GND` (`xlconstant`) and confirm `Const Val = 0`.
  3. **During Step 8 (`design_1.bd`):** Wire `pl_clk_gen/locked` → `proc_sys_reset_0/dcm_locked` (**Minor 1**); enable `M_AXI_HPM0_LPD` (`maxihpm0_lpd_aclk` ← `clk_out1`); add `AXI SmartConnect` (`aresetn` ← `interconnect_aresetn`) + magic read-only AXI-Lite slave (`s_axi_aresetn` ← `peripheral_aresetn`, all clocked by `clk_out1`); assign base address in Address Editor.
  4. **Step 11 (XDC):** Constrain both `leds[1]` (`F8`) and `leds[0]` (`E8`) as `LVCMOS18`.
