# Vivado BD / bring-up pitfalls (Zynq UltraScale+, KR260)

Durable design rules for block-design reset/clock trees, constraints, and debug in this project. Mechanism notes verified against Vivado 2025.2 install sources where stated.

## Reset tree (proc_sys_reset + Clocking Wizard)

1. NEVER gate `slowest_sync_clk` (the Clock Wizard output) with the same reset it is supposed to detect. `ext_reset_in` is sampled through synchronizers + a low-pass filter clocked by `slowest_sync_clk` (`EXT_LPF_DFF : process (Slowest_Sync_Clk)` — `proc_sys_reset_v5_0_vh_rfs.vhd`): stop the clock while the reset is asserted and the request is never registered -> warm resets silently dropped. Tie `clk_wiz.reset` to GND ('0') so the MMCM free-runs and locks whenever its input clock is alive.
2. Wire `dcm_locked` to the Clock Wizard `locked` — never hardwire '1'. UltraScale+ MMCME4 starts toggling CLKOUT immediately on RST de-assert (pre-lock, slewing frequency during VCO acquisition, tens of us), so a hardwired `dcm_locked` lets the de-assertion counter run on pre-lock edges -> `peripheral_aresetn` releases before the clock is stable. Benign for blink counters; AXI SmartConnect needs >=16 clean cycles on a stable clock to de-assert — releasing it early can wedge the bridge and hang `mrd`.
3. Polarity facts: `clk_wiz.reset` is active-high (invert an active-low source only if you actually intend a clock restart — see rule 1). `proc_sys_reset` input polarity comes from its generics (`C_EXT_RESET_HIGH`/`C_AUX_RESET_HIGH`); BD port POLARITY attributes are DRC metadata only and do NOT change IP behavior — verify in the IP customization dialog. Unused `aux_reset_in` -> tie to the inactive level.
4. `peripheral_reset` / `interconnect_aresetn` / `peripheral_aresetn` are OUTPUTS of `proc_sys_reset` — never feed `peripheral_reset` back into `clk_wiz.reset` (feedback loop restarts the clock on every reset event). Fabric AXI uses active-low `aresetn` (SmartConnect + slaves) — no `srst` anywhere in the PL path.
5. Fabric counters: prefer synchronous reset (check inside `rising_edge(clk)`). A sensitivity-list async CLR on a high-fanout reset net forces recovery/removal timing checks and cannot reset while the clock is stopped. If a module must ever accept an unsynchronized `resetn`: async-assert/sync-release 2FF pair with `ASYNC_REG` — not a clock-only sync process.

## Clocks / CDC

6. Bring-up rule: one clock net for the whole path — Clock Wizard output feeds `proc_sys_reset` `slowest_sync_clk`, ILA `clk`, RTL `clk`, SmartConnect `aclk`, and slave `s_axi_aclk`. Raw PS `pl_clk0` connects only to `clk_in1`. No clock crossings inside the proof path.

## Constraints (XDC)

7. EVERY driven top-level output bit needs `PACKAGE_PIN` + `IOSTANDARD` or `write_bitstream` fails (DRC UCIO-1 / NSTD-1). There is no such thing as an optional unused LED pin — constrain it (KR260 UF2 = E8, LVCMOS18) or remove/narrow the port. Nets that stay internal (ILA probes) need no pins.

## Debug

8. ILA trigger: never edge-trigger on a signal already static '1'/'0' when the ILA gets armed (e.g. `clk_wiz` `locked` is locked long before JTAG/ILA refresh -> an edge trigger on it waits forever). Trigger on a toggling probe (e.g. a divided-clock bit) or use Trigger Immediate.
9. Wrapper ownership: hand edits inside a Vivado-generated wrapper (`design_1_wrapper`) are overwritten — or collide as duplicate `entity` — on the next BD regeneration. Before adding BD blocks, pick the ownership boundary: Add Module (RTL becomes a BD block, Vivado owns the wrapper) or a separate hand-written `top.vhd` above the generated wrapper.
10. ILA buffer capacity: the ILA's BRAM sample buffer holds only thousands of samples — it cannot continuously capture a 1e5-word data stream. For high-volume HW proofs (e.g. FIFO zero-corruption over 100k words), put an on-fabric checker in the destination clock domain that counts transfers/errors and latches status counters, then ILA-capture the counters + a few sample words instead of the data stream.

## Memory inference

11. Small memories infer LUTRAM, not BRAM: at default generics like 16x8 Vivado builds distributed RAM — verify RAMB usage at a BRAM-scale instantiation (or `RAM_STYLE="block"`), and a single-clock FIFO needs only Simple Dual-Port, not true dual-port. Keep async resets OFF the BRAM array and its output registers (they break RAMB36/RAMB18 inference or push `DOA_REG`/`DOB_REG` into fabric FFs) — reset only pointers, flags, and the FWFT valid/output stage.

## PS-PL de-isolation sequence (xsdb — verified working on KR260, Vivado/Vitis 2025.2, Phase 0 2026-12-27)

Prerequisite: `psu_init.tcl` extracted from the `.xsa` exported with `-include_bit` — do NOT pass `-include_bin` unless `.bin` generation is enabled. Exact order (deviating hangs AXI access):

1. `connect` then `targets` — inspect the chain.
2. Halt the PS: `targets -set -filter {name =~ "Cortex-A53 #0"}` then `stop`. A stock QSPI OS / U-Boot may be running (`EL2(NS)/A64`); `psu_init` over a live OS conflicts with the PS PLLs. Confirm halted in `targets` (e.g. `10* Cortex-A53 #0 (External Debug Request, EL2(NS)/A64)`).
3. `targets -set -filter {name =~ "PSU"}`, `source <path>/psu_init.tcl`, then `psu_init` FIRST, then `psu_ps_pl_isolation_removal` and `psu_ps_pl_reset_config`. `psu_init` alone leaves PS-PL isolated with `pl_resetn0` asserted. After this: `pl_clk0` starts (~199.998 MHz), `pl_resetn0` releases, `clk_wiz` locks, design runs.
4. Do NOT run `rst -system` after the bitstream is programmed — it wipes the PL (re-program the PL first if you must).
5. For `mrd`/AXI master tests, select the PS master target: `targets -set -filter {name =~ "Cortex-A53 #0"}`.

Also: after any board power-cycle the SOM boot chain owns PL reload — re-program the bitstream. `pl_clk0` is STOPPED until the `psu_init` sequence runs (hardware-verified): every fabric-clock-dependent proof — blink, ILA capture, AXI `mrd` — requires the de-isolation sequence first; there is no 'pure-PL, no-PS-needed' HW proof for `pl_clk0`-clocked designs on this board. Refresh the Vivado hw target after the sequence so `dbg_hub` sees a running clock before the ILA enumerates.
