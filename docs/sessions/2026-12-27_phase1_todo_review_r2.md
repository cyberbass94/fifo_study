# Phase 1 TODO Re-Review (Round 2) — agy Sentinel verification pass, gemini-4-hydrogen-high

Date: 2026-12-27 — interactive TUI session (headless `-p` mode auto-denied a tool permission; switched to interactive per skill). Reviewing `phase1/TODO_phase1.md` rev 1.1 against round-1 findings ([[2026-12-27_phase1_todo_review]]) and the roadmap of record.

## Round-1 Finding Verification

1. **Blocker 1 (Unpowered clk_wiz + 1e5-word ILA): ADDRESSED** — TODO_phase1.md:72-74 mandates the Phase 0 xsdb de-isolation sequence + hw_target refresh, fixes the flow to wr_clk → rd_clk, and adds an on-fabric rd_clk sequence checker (>= 100,000 words, latched err_count) for ILA readout.
2. **Major 2 (uart_rx clk/srst + 2FF rx_pin sync): ADDRESSED** — TODO_phase1.md:87 adds clk, srst, and a 2FF ASYNC_REG synchronizer on rx_pin ahead of edge detection/oversampling.
3. **Major 3 (Reset polarity, BRAM packing, reset-CDC gaps): ADDRESSED** — TODO_phase1.md:67,70,75-76 excludes the BRAM array/read register from async reset, sets set_bus_skew <= min(T_wr, T_rd), constrains reset-sync FFs (ASYNC_REG + set_false_path in SCOPED_TO_REF async_fifo), defines wr_rst/rd_rst polarity against pl_resetn0, and updates Step 12's report_cdc expectation.
4. **Major 4 (Conflicting loopback vs. PC-echo wiring): ADDRESSED** — TODO_phase1.md:89-91 splits Step 19 into (a) PMOD TX→RX jumper loopback with PL pattern gen/checker and (b) PC USB-TTL → PL RX → sync_fifo (M1.1) → PL TX → PC echo (diff 1 KB).
5. **Major 5 (Phase 0 magic-slave collision at 0x8000_0000): ADDRESSED** — TODO_phase1.md:46,96,98-99 adds P1-D6, explicitly requires removing/replacing the Phase 0 slave or recording a distinct Address Editor base for Step 23, and specifies interconnect_aresetn vs. peripheral_aresetn.
6. **Minor 6 (BRAM check at 16x8 & FWFT output stage): ADDRESSED** — TODO_phase1.md:41,53 specifies Simple Dual-Port BRAM, a BRAM-scale synthesis check (1024x32 or RAM_STYLE="block"), and the FWFT output stage.
7. **Minor 7 (AXI-Lite FIFO pop-on-read during RREADY stalls): ADDRESSED** — TODO_phase1.md:96-97 restricts pop to once per transaction (RVALID && RREADY or AR acceptance) and adds a stalled-RREADY check to Step 21.
8. **Minor 8 (Exit-gate omissions): ADDRESSED** — TODO_phase1.md:83,88,105-107 adds the M1.3 ILA baud-accuracy capture (868 clocks/bit with transition capture), M1.2 report_bus_skew + clock interaction verification, and M1.4 baud budget table.
9. **Minor 9 (99.991 MHz fractional-divider sim trick): ADDRESSED** — TODO_phase1.md:118 drops the trick in favor of half_period := 5000.45 ps in the GHDL TB.
10. **Nit 10 (Phase 0 BD carryover): ADDRESSED** — TODO_phase1.md:45 instructs verifying clk_wiz/locked → proc_sys_reset/dcm_locked upon reopening design_1.

## New Blocker / Major Findings

### Major 1 — Unconstrained cross-domain ILA probing in M1.2 HW proof (TODO_phase1.md:74, Step 11)

- **Why it matters on KR260:** A Vivado ILA core has a single clk input, yet Step 11 leaves the ILA clock unspecified while instructing it to capture word_count and err_count (rd_clk at 67 MHz) alongside "the flags" (wr_full is wr_clk at 100 MHz; rd_empty is rd_clk at 67 MHz). Wiring any wr_clk signal into a rd_clk-clocked ILA (or rd_clk checker signals into a wr_clk ILA) introduces an unconstrained inter-clock path outside SCOPED_TO_REF async_fifo. Because 100 MHz and 67 MHz from clk_wiz share a primary clock (pl_clk0) with tight/fractional edge alignment (e.g., 0.075 ns at exact 67.000 MHz vs. 100.000 MHz), this directly fails Step 12's WNS/WHS >= 0 and "no undeclared crossings" report_cdc gates.
- **Fix:** Specify in Step 11 that the proof ILA is clocked by rd_clk and probes only rd_clk-domain signals (word_count, err_count, rd_empty, rd_count, rd_data, rd_en); if write-side flags (wr_full, wr_count) are probed, require a separate wr_clk-clocked ILA.

### Major 2 — P1-D6 async_fifo CDC recommendation conflicts with Step 20's single-clock push/pop register map (TODO_phase1.md:46, :96)

- **Why it matters on KR260:** axi_lite_slave runs solely on s_axi_aclk (100 MHz from M_AXI_HPM0_LPD / SmartConnect). P1-D6 recommends exposing async_fifo so "the map then doubles as a live CDC demo", while Step 20 specifies "FIFO push/pop + status" inside axi_lite_slave. Both cannot hold cleanly: if async_fifo spans 100 MHz and 67 MHz to act as a CDC demo, axi_lite_slave cannot synchronously drive/sample both wr_* and rd_* ports without creating unsynchronized CDC crossings and failing report_cdc; if both FIFO clocks are tied to 100 MHz, it is not a CDC demo.
- **Fix:** Either (a) recommend sync_fifo in P1-D6 for M1.5's single-clock AXI push/pop register map (keeping Step 11 as the 100/67 MHz CDC proof), or (b) if async_fifo is kept in P1-D6, explicitly define a dual-clock topology in Step 20/22 (e.g., two async_fifos in a 100 MHz → 67 MHz → 100 MHz loopback, or AXI-side push only at 100 MHz feeding a 67 MHz UART/consumer with only write-domain status exposed to AXI).

## Verdict

**No — rev 1.1 is not safe to execute as written** (2 open Major findings: Step 11 ILA clock-domain ambiguity and the P1-D6/Step 20 async_fifo CDC contradiction).