### Phase 1 TODO Review (`phase1/TODO_phase1.md`)

#### Blocker
1. **Unpowered `clk_wiz` + unprovable `1e5`-word ILA claim (`phase1/TODO_phase1.md:69`, Step 11)**
   - **Why it matters on KR260:** Extending the Phase 0 BD feeds `clk_wiz` from PS `pl_clk0` and `proc_sys_reset` from `pl_resetn0`. Phase 0 proved (`phase0/TODO_phase0.md:120, 142, 152`) that until `xsdb` runs `psu_init` + `psu_ps_pl_isolation_removal` + `psu_ps_pl_reset_config` (followed by a Vivado hw_target refresh), `pl_clk0` is stopped, `clk_wiz` will not lock, and `dbg_hub`/ILA will not enumerate. Additionally, `"written read-side"` is backwards, and an UltraScale+ BRAM-backed ILA holds only a few thousand samples—it cannot continuously capture `1e5` words to prove zero corruption.
   - **Fix:** Mandate the Phase 0 `xsdb` sequence + hw_target refresh before ILA capture. Correct the flow to `"written on wr_clk, read/checked on rd_clk"`, and add an on-fabric PRBS/sequence checker in the `rd_clk` domain that counts `>= 100,000` words and latches `err_count`; use the ILA to capture `word_count >= 1e5`, `err_count == 0`, flags, and sample words.

#### Major
2. **Missing `clk`/`srst` and 2FF input synchronizer on `rx_pin` (`phase1/TODO_phase1.md:81`, Step 17)**
   - **Why it matters on KR260:** `rx_pin` arrives asynchronously from an external PMOD/USB-TTL line. Driving start-edge detection and majority sampling directly from an unsynchronized pin risks metastability and inter-FF skew across fabric routing.
   - **Fix:** List `clk` and `srst` in the port spec and require a 2FF `ASYNC_REG` synchronizer on `rx_pin` ahead of edge detection and oversampling.

3. **Reset polarity, BRAM packing, and reset-CDC gaps (`phase1/TODO_phase1.md:64-65, 67, 69-70`, Steps 7, 9, 11–12)**
   - **Why it matters on KR260:** Async resets on the BRAM read process or output register prevent `RAMB18E2`/`RAMB36E2` inference or force output registers out of `DOA_REG`/`DOB_REG` into fabric FFs. Unconstrained reset-synchronizer crossings also trigger extra `report_cdc` findings (breaking Step 12's `"exactly the two pointer crossings"` gate), and Step 11 omits the second domain's reset source (`rd_clk` at 67 MHz) and `wr_rst`/`rd_rst` polarity vs. active-low `pl_resetn0`.
   - **Fix:** Exclude the BRAM array/read register from async reset (reset only pointers, flags, and FWFT valid stage). Define `wr_rst`/`rd_rst` polarity explicitly, drive both domains cleanly (e.g., `pl_resetn0` inverted or a second `proc_sys_reset` for `rd_clk`), constrain reset-sync FFs (`ASYNC_REG` + `set_false_path` to async preset/clear pins) in a module-scoped XDC (`SCOPED_TO_REF async_fifo`), and specify `set_bus_skew <= min(T_wr, T_rd)`.

4. **Conflicting loopback vs. PC-echo wiring (`phase1/TODO_phase1.md:83`, Step 19)**
   - **Why it matters on KR260:** Connecting both PMOD TX and USB-TTL TX onto PMOD RX causes driver contention. Direct `uart_rx`→`uart_tx` echo without buffering also drops bytes under small PC/PL baud mismatch if P1-D3 ignores start-while-busy.
   - **Fix:** Separate into two topologies: (a) PMOD TX→RX jumper loopback driven by a PL pattern checker, and (b) PC USB-TTL→PL RX→`sync_fifo` (M1.1)→PL TX→PC echo (`diff` 1 KB stream).

5. **Phase 0 magic-slave collision (`phase1/TODO_phase1.md:89-90`, Steps 22–23)**
   - **Why it matters on KR260:** Under P1-D5 (extending Phase 0's BD), Phase 0's bring-up slave already occupies `0x8000_0000`. Adding `axi_lite_slave` without removing it leaves `mrd 0x8000_0000` hitting the Phase 0 dummy slave.
   - **Fix:** Explicitly remove/replace the Phase 0 magic slave (or assign a distinct offset and pass that exact address in Step 23). Also specify `interconnect_aresetn` for SmartConnect `aresetn` vs. `peripheral_aresetn` for `axi_lite_slave`, and state which FIFO (`sync_fifo` vs. `async_fifo`) the M1.5 map accesses.

#### Minor
6. **BRAM check vs. default generics & FWFT (`phase1/TODO_phase1.md:50-51`, Steps 1–2):** At default `16x8`, Vivado infers LUTRAM, not `RAMB18`/`RAMB36`; also `sync_fifo` only needs Simple Dual-Port (1W/1R), and FWFT (P1-D1) needs an output stage over registered BRAM read. **Fix:** Verify `RAMB` counts using a BRAM-scale synthesis instantiation (e.g., `1024x32`) or `RAM_STYLE="block"`, and note the FWFT output register.
7. **AXI-Lite FIFO pop-on-read side effect (`phase1/TODO_phase1.md:87-88`, Steps 20–21):** Ensure a FIFO-pop read pops **once** per transaction (`RVALID && RREADY` or `AR` acceptance), never repeatedly during `RREADY` stalls; add a stalled-pop check to Step 21.
8. **Exit-gate omissions vs. roadmap (`phase1/TODO_phase1.md:94-99`, Step 24):** Add M1.3's ILA baud-accuracy capture (at 100 MHz, 1 bit @ 115200 = 868 clocks—use ILA transition capture/capture-control), M1.2's `report_bus_skew` + clock interaction verification, and M1.4's baud budget table in the session note.
9. **Sim time-waster (`phase1/TODO_phase1.md:108`, Open items):** Do not build a `"fractional-divider trick"` for `99.991 MHz` in GHDL; generate it directly in the TB (`half_period := 5000.45 ps` with `ps`/`fs` resolution).

#### Nit
10. **Phase 0 BD carryover (`phase1/TODO_phase1.md:44`, P1-D5):** When reopening `design_1`, verify `clk_wiz/locked` drives `proc_sys_reset/dcm_locked` (flagged in Phase 0 review r4) before adding SmartConnect/M1.5 blocks.

---

### Verdict
**No — not safe to execute as written.**

**Single most important fix:** Rewrite **Step 11 (`phase1/TODO_phase1.md:69`)** to require the Phase 0 `xsdb` (`psu_init` + de-isolation + reset config + hw_target refresh) sequence so `pl_clk0`/`clk_wiz`/`dbg_hub` actually run, fix the `"written read-side"` direction, and mandate an on-fabric `1e5`-word sequence checker latched for ILA readout.
