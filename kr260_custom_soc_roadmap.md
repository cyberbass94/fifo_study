# KR260 Custom-SoC Roadmap: Async FIFO -> Video IPs -> RV32 -> Doom

## 1. Master roadmap at a glance

| Phase | ~Hours | Exit artifact |
| :--- | :--- | :--- |
| **0 Board bring-up gate** | 10-18 | JTAG: `psu_init` + your bitstream programmed; PL blink + ILA captured; `xsdb` can read a PL register - the whole dev loop proven |
| **1 CDC & bus foundations** | 50-70 | Self-checked async FIFO IP (sim+ILA), UART TX/RX to PC at 115200, AXI4-Lite slave poked via `xsdb` (`M_AXI_HPM0_LPD`, `0x8000_0000`) |
| **2 Custom video pipeline** | 90-120 | Colorbars from YOUR VTC/packer/fb_reader into PS DP TX native live-video -> real pixels on a monitor (R5 stub does AV-buffer + link training) |
| **3 RV32I soft-core + bare-metal graphics** | 95-125 | `riscv-tests` rv32ui 100% pass in sim (via D1 decision); core boots bare-metal C from PL BRAM; animated wireframe cube on monitor |
| **4 M-ext, caches, DDR4** | 65-90 | `rv32um` pass; L1 I/D caches; AXI4 master into `S_AXI_HP0_FPD` (non-coherent); execute-from-DDR; CoreMark score on UART |
| **5 doomgeneric bring-up** | 65-105 | Doom from DDR4 on the monitor, playable (>=15 fps @320x200), input over UART; includes libc stubs + WAD file layer |

**Hour reconciliation (per review r2F5 - no unlabeled slack):**
- **Milestone sums:** P0 10-18, P1 42-56, P2 64-92, P3 74-98, P4 58-76, P5 58-92 = **306-432 h**.
- **Labeled integration/verification buffer per phase:** P1 +8-14, P2 +26-28, P3 +21-27, P4 +7-14, P5 +7-13 = **+69-96 h** (synth-debug iterations, V-item execution beyond what P0 already carries, bring-up re-runs). This is the number the phase rows in the table above already include.
- **Grand total:** **375-528 h**.
- **Schedule feasibility** (8-11 months = ~35-48 weeks, not weekends-times-hours arithmetic):
  - **10-11 h/wk x 48 wk ~ 480-528 h:** full plan fits in 11 months at the top of your range.
  - **8 h/wk x 48 wk ~ 384 h:** fits only WITH the priced cuts below.
  - **5-7 h/wk (~175-336 h):** either extend to ~14-18 months, or scope to P0-P4 + a scaled-down M5 (drop M5.4 tuning, ship first-light Doom). Decide at Phase 2 exit, not now.
  - **Priced pre-authorized cuts:** 640x400 Doom stretch -10-15 h; URAM framebuffer option -6 h; YMODEM loader bonus -8 h; 720p VTC step -4 h; (M2.5 already deleted: -15-25 h).

---

## 2. Phase 0 - Board bring-up gate (10-18 h) [NEW, moved from M1.5 per review F5]

### M0.1 KR260 JTAG programming + PS-PL de-isolation loop
- **Deliverable:** a trivial Vivado project (K26 carrier preset): PS IP running, one LED/PMOD blink counter, one ILA on it, ONE tiny read-only magic AXI-Lite register (a 2-entity bring-up slave owned by this milestone - independent of your M1.5 design block, so Phase 0's proof never depends on learner RTL), clock PL0 -> Clock Wizard -> 50/100 MHz. Program via Vivado `hw_server` ("Program Device" first; if blocked, follow V4 fallback chain). From `xsdb`: run/attach `psu_init` equivalent (Vitis-generated `psu_init.tcl`) FIRST, then access PL: blink visible, ILA captures, `mrd` of the magic register answers.
- **RECORD** the exact init sequence (`psu_init` -> de-isolate -> PL0 clock -> `pl_resetn0`) as a reusable checklist file - M1.2/M1.5/M4.4 hardware proofs re-run it verbatim.
- **Concepts locked in:** ZU+ PS-PL isolation and the `pl_resetn0`/PL-clock sequencing (why AXI hangs without it), what survives power-cycle on a Kria SOM (PL reload comes from the SOM boot chain - your design must be re-programmed after boot, treat it like an FPGA dev board on power-up).
- **Proof:** blink observed + ILA screenshot + `xsdb` `mrd` of magic register. THIS IS THE GATE for every HW proof below; if V4 fallback (`xmutil load-bit` on the preinstalled PetaLinux as a dumb loader) is needed, decide it here, keep all app work bare-metal.
- **Also here: top-level housekeeping you will carry forever:**
  - **Reset strategy:** `pl_resetn0` + Processor System Reset (`xlrst`) per AXI-interconnect domain; one async-assert/sync-release reset synchronizer per clock domain; document the tree.
  - **XDC discipline:** PMOD `IOSTANDARD` (LVCMOS33 - check carrier spec), clock pin constraints, `set_input_jitter`/defaults noted; timing-closure checklist: `WNS>=0` AND `WHS>=0` on every run, no critical warnings about unregistered I/O, keep paths registered.
  - **Record K26 device facts** from the device view: BRAM36 count, URAM count, DSP count, speed grade (V5).

---

## 3. Phase 1 - Clock-Domain Crossing & Bus Foundations (50-70 h)

### M1.1 Parameterized synchronous FIFO (~6-8 h)
- **Deliverable:** `sync_fifo` entity; generics `DATA_WIDTH`, `DEPTH` (power of 2); ports: `clk`, `srst`, `wr_en`, `wr_data`, `full`, `rd_en`, `rd_data`, `empty`, `count`.
- **Concepts:** full/empty via extra pointer bit vs. width-exact counters; FWFT ("show-ahead") vs registered read; BRAM inference rules (single-clock true-dual-port).
- **Proof (sim):** self-checking GHDL TB (reference queue): simultaneous read+write; exactly-full/empty corners; assertions: write-when-full never mutates, read-when-empty never advances pointer.
- **Proof (HW):** none (fabric IP) - but re-proven as the body of M1.2.

### M1.2 Asynchronous FIFO, Gray-code CDC (~10-14 h) <- kickoff spec in section 6
- **Deliverable:** `async_fifo`: independent `wr_clk`/`wr_rst` and `rd_clk`/`rd_rst`; generics as M1.1; domain-local `wr_count`/`rd_count` snapshots.
- **Concepts:** Gray pointer +1-MSB full/empty; 2FF synchronizers with `ASYNC_REG`; ONLY gray pointers cross; per-domain async-assert/synchronized-deassert reset; MTBF math (2FF); constraint practice (corrected per review F3): `set_max_delay -datapath_only` (= largest clock period involved) from each source FF to its 1st sync FF, PLUS `set_bus_skew` bounding the multi-bit gray bus in the segment source-FFs -> first-stage sync FFs (bound sized relative to the source update interval, not "between stages"), plus `ASYNC_REG` on the FF pairs; do NOT additionally apply `set_clock_groups -asynchronous` across these paths - clock groups override the `max_delay` bound and would silently discard the skew requirement you rely on (choose per-crossing `max_delay`+`bus_skew` for this design; note clock-group usage for truly unrelated high-speed domains later).
- **Proof (sim):** clock-ratio matrix + conservation scoreboard + reset-mid-traffic (full contract in section 6).
- **Proof (HW):** two clock wizard outputs (e.g. 100/67 MHz), known pattern through the FIFO into an ILA; `1e5` words zero corruption; exit with the ILA capture archived.

### M1.3 UART TX (8N1) (~6-8 h)
- **Deliverable:** `uart_tx`: `clk`, `srst`, `tx_start`, `tx_data[7:0]`, `tx_busy`, `tx_pin`; generics `CLK_HZ`, `BAUD`.
- **Concepts:** baud divider + remainder (<2% divider error vs 10-bit-time budget); LSB-first; stop-bit margin; no combinational busy->pin path.
- **Proof (sim):** independent byte-framing checker with bit-timing assertions; back-to-back frames; start-while-busy policy (ignore vs queue - choose, document, test).
- **Proof (HW):** PMOD pin + USB-TTL reader at 115200 ("OK!"); ILA-verified divider accuracy.

### M1.4 UART RX with 16x oversampling (~8-10 h)
- **Deliverable:** `uart_rx`: `rx_pin`, `rx_data`, `rx_valid`, `frame_err` (+optional parity), generics `CLK_HZ`, `BAUD`.
- **Concepts:** start-edge detection w/ re-arm; 3-of-3 or 2-of-3 majority sampling at bit centers; frame error = stop bit low; tolerance budget is a SYSTEM budget (TX+RX combined).
- **Proof (sim, corrected per reviews F3+r2F2):** jitter on start edge; line glitch mid-byte; clock-offset vectors at +/-2% and +/-3% per side MUST pass. Negative test defined by COMBINED TX+RX mismatch (the honest budget, ~+/-4-5% total for 8N1): construct a directed byte pattern and start-phase where the accumulated offset demonstrably pushes the stop-bit sample outside the stop bit, and require `frame_err` on exactly those bytes - "set offsets to 4.5% and expect errors" is not deterministic, the waveform math is. Design and document your own budget table.
- **Proof (HW):** PMOD TX->RX jumper loopback + PC-injected 1 KB random stream echoed; diff clean; `frame_err` counter readable later via M1.5 map.

### M1.5 AXI4-Lite slave register block (~12-16 h)
- **Deliverable:** `axi_lite_slave`: AW/W/AR/B/R per AM004 (3 fixed arbitration rules); minimal map: UART TX trigger, RX last byte + `frame_err` counter, FIFO push/pop + status, magic RO reg `0x600DF00D`.
- **Concepts:** VALID independent of READY (no combinational loops); single outstanding; DECERR on unmapped; `WSTRB` byte lanes.
- **Proof (sim):** AXI-Lite master BFM with randomized READY stalls on every channel, simultaneous AW/AR torture, DECERR vectors, full readback scoreboard.
- **Proof (HW, corrected naming per review F5):** connect to PS `M_AXI_HPM0_LPD` (default base `0x8000_0000`; FPD window via `M_AXI_HPM0_FPD` at `0xA000_0000` if you want FPD-side addressing). `xsdb`: `mrd 0x80000000` -> magic reg; `mwr` -> your PL UART prints hello at 115200 over the Phase-1 PMOD wiring.
- **Exit:** magic read + hello observed via `xsdb` + USB-TTL (Phase 0 already proved the loop; this proves AXI4-Lite).

**Phase-1 exit gate:** all TBs green in one `make sim`; `proofs/` dir holds ILA + `xsdb` transcripts.

---

## 4. Phase 2 - Custom Video Pipeline IPs (90-120 h)

### M2.1 Video Timing Controller (VTC) + colorbar (~10-12 h)
- **Deliverable:** `vtc` (`hactive`/`vactive`/`hsync`/`vsync` + `pixel_clk`; start 640x480@60, then 1280x720@60), `bars` pattern keyed on active coords.
- **Concepts:** porch order, sync polarity, pixel budget math, vsync anchoring, off-by-one active-window bugs.
- **Proof (sim):** cycle-exact porch/active assertions on every line.
- **Proof (HW):** pixels on the monitor - enabled by doing M2.4 early (option A, assumed): VTC is the source for the PS-DP bring-up the moment M2.1 sim passes; ILA-only fallback (option B) otherwise.

### M2.2 AXI4-Stream pixel packer / format converter (~10-12 h)
- **Deliverable:** `pix_packer`: AXIS slave (RGB24 1px/clk) -> AXIS master (packed 2px/clk, RGB565 or RGBA32); `tvalid`/`tready`/`tdata`/`tkeep`/`tuser(sof,eol)`; `tlast` optional (video streams rarely use it - document); backpressure-safe.
- **Concepts:** TVALID-not-gated-by-TREADY legality, 1 vs 2-cycle skid buffers, `tkeep` for final lane, bubble accounting.
- **Proof (sim):** READY-stall torture; per-line/per-frame hash scoreboard end-to-end.
- **Proof (HW):** packer sits on the WRITE/source side of `fb_reader` only - the scanout chain (`fb_reader` -> native video -> PS DP) is pixel-clock driven with NO backpressure anywhere, so an AXIS-stalling stage must never sit between `fb_reader` and the PS; artificial stall generation is exercised write-side. Monitor output pixel-perfect; ILA shows no dropped/duplicated pixels under write-side throttling.

### M2.3 BRAM framebuffer reader IP (~14-18 h) [sizing corrected per review F2]
- **Deliverable:** `fb_reader`: write side (write port + `wr_base` + `commit_stb`), read side streams pixels to the live-video stage timed by VTC; page flip at vsync (tear-free).
- **SIZING (fixed math):** 640x480xRGB565 = 600 KB ~ 4.9 Mb ~ 133 BRAM36 -> does NOT fit double-buffered in K26 BRAM (device total per V5, ~128-144 BRAM36 class + 64 URAM x 36 KB ~ 2.3 MB URAM).
  - **Default target:** **320x200 @ 8-bit (CMAP256) = 64 KB/page** (~14 BRAM36/page, 28 double-buffered) - matches Doom's practical render size and keeps the tear-free double-buffer design.
  - **Options:** URAM for 320x200xRGB565 (2x128 KB fits easily) - but URAM ports are single-clock: if the writer and scanout clocks differ, use one URAM array per clock side plus an explicit async-FIFO page-commit CDC bridge, never a casually dual-clocked shared array.
  - **640x480 modes** -> move framebuffer to DDR + DPDMA ("non-live") path as an explicit alternative design (not the default).
- **Concepts:** double buffering + atomic commit + vsync flip; 1 px/clk read-port budget; BRAM vs URAM primitives and inference vs instantiated; clock-crossing source-clock->pixel-clock via M1.2 FIFOs (reuse).
- **Proof (sim):** animated pattern via TB writer -> frame-hash readout match; commit-mid-frame -> reader shows only complete frames.
- **Proof (HW):** PL pattern-writer drives `fb_reader`; animated pattern visible on monitor.

### M2.4 DisplayPort OUTPUT via PS DP TX live-video path + R5 stub (~30-50 h; re-architected per review F1; hours raised)
- **PL deliverable:** feed the PS "DP video in" native interface from your pipeline: `dp_live_video_in_pixel0/1` (width per PS docs - verify in V1), `de`/`hs`/`vs`, and `dp_video_in_clk` owned by the PL; add a small AXIS->native-video staging layer if your chain is packetized. (These are PS-IP video-in ports, NOT external pins - correct your earlier mental model.)
- **PS deliverable (R5#0 bare-metal Vitis app, NOT PetaLinux):** `psu_init` (clocks/DDR), `XAVBuf` configure AV buffer for live-video source, `XDpPsu`: read EDID via AUX, set mode (640x480@60 first), link train, then park in a mailbox loop (Phase 3-5 use it as loader/debug agent). AUX + hot-plug live on PS MIO - no PL board signals needed here.
- **Fallback path (documented, not default):** DPDMA "non-live" mode - `XDpDma` fetches the framebuffer from DDR through PS-internal interconnect and feeds the DP TX itself; `S_AXI_DP` is the DP subsystem's AXI-Stream input port served internally by DPDMA - your PL does not stream into it. Revisit in Phase 4/5 if the live path fights you at high resolution.
- **Concepts:** PS=link/PHY/AUX + AV mux, PL=stream+timing; pixel-clock handoff at the PS IP; DP lane BW math; R5 debug loop via JTAG; `XAVBuf`/`XDpPsu` API shapes.
- **Proof (HW):** YOUR bars/patterns from YOUR pipeline stable on a real monitor via the KR260 DP connector; archived mode report + photo. Closes Phase 2.

### M2.5 (deleted per review F1)
- There is no external DP input on KR260; live video input means PL->DP-TX. Camera-style sources, if ever wanted, go through MIPI CSI (separate subsystem) or PMOD parallel - out of scope for the Doom path.

---

## 5. Phase 3 - Minimal RV32I Soft-Core (95-125 h)

**Sequencing note:** single-cycle core is a teaching step; rebuild 5-stage. Under time pressure, cut the single-cycle step to "run 6 hand-picked tests" and never optimize it.

### M3.1 Datapath pieces: ALU, register file, decoder (~10-12 h)
- **Deliverables:** `rv32i_alu` (RV32I ALU ops + SLT/SLTU + branch cmps), `rv32i_rf` (2R1W, `x0` hard zero, write-in-2nd-half-cycle documented), `rv32i_decode` (control fields for the 37 base instructions).
- **Proof:** exhaustive ALU vectors + instruction-by-instruction decoder table walk vs spec.

### M3.2 Single-cycle integration + `riscv-tests` `rv32ui` in sim (~14-18 h)
- **Deliverable:** `rv32i_single` + `mem_if` (`imem` + `dmem` ports behind an async-BRAM FSM with `mem_stall`); boot ROM maps `tohost`; Makefile: `riscv32-unknown-elf-gcc` (`-march=rv32i -mabi=ilp32`) + `riscv-test-env` -> ELF -> `objcopy` hex -> GHDL boots it; `tohost==1` pass.
- **DECISION D1 (added per review F4, tightened per review r2F3):** stock `riscv-tests` "p" environment startup uses CSRs (`mhartid`, `mstatus`, `mtvec`, `mepc`, `mcause`), `mret` and `ecall`, plus a trap entry. Two options:
  - **(a)** implement minimal Zicsr + trap subset: those 5 CSRs, `mtvec` vectoring, trap cause decode for `ecall` and illegal-instr, `mret` return, ~1-2 days of RTL -> stock `riscv-tests` run unchanged; also the hook for fence/illegal-instr handling later. Compile with a Zicsr-capable ISA string (`rv32i_zicsr` now, `rv32im_zicsr` in Phase 4) - plain `rv32i` will not assemble the env's CSR instructions.
  - **(b)** strip the test env yourself (custom `head.S` without CSRs) -> less RTL, but you diverge from stock tests and lose the same harness for later phases.
  - **Recommended: (a).** Decide in V6, before coding: pin the `riscv-tests` revision you use, read its `env/p/link` + entry code line by line, and write a boot-time probe test that touches each absent CSR to confirm which are truly required.
- **Known expected-fails to document:** `rv32ui` misaligned tests (`ma_*`) are expected-fail on a fixed-alignment embedded core (per `riscv-tests`' own README).
- **Proof:** `make riscv-tests` -> 100% pass (minus documented expected-fails) in GHDL; hand-trace 2 early failures to waveform notes.

### M3.3 5-stage pipeline: forwarding, hazards, branches (~20-28 h)
- **Deliverable:** `rv32i_pipe`: IF/ID/EX/MEM/WB; full EX+MEM forwarding; load-use interlock; stall-or-flush branch policy (predictors deferred to Phase 4); flush = squash IF/ID refetch; keep D1 trap subset working through the pipeline (precise enough for `riscv-tests` trap usage).
- **Proof:** full `rv32ui` re-pass; directed hazard vectors (ALU chains, load-use, taken/not-taken branches); trap precision vectors: `ecall`/illegal-instr landing in each pipeline stage, with concurrent load stalls and branch flushes, checking `mepc`/`mcause` values and no wrong-architectural-state retirement; cycle-count table vs single-cycle on 6 benchmarks.

### M3.4 Core SoC glue: bus + MMIO (~12-16 h)
- **Deliverable:** `rv32i_soc`: core -> simple internal bus -> {boot ROM BRAM, RAM BRAM, Phase-1 UART, `fb_writer` (push pixels into `fb_reader` write port), timer counter}; memory map documented once and reused by all linker scripts. Uncached window rule: everything MMIO is uncached by address (M4.3).
- **Proof (sim):** bring-up C prints `"hello from rv32i"` to captured UART; `fb` frame-hash scoreboard passes.

### M3.5 Bare-metal C graphics on hardware (~18-24 h)
- **Deliverable:** your own `crt0` (~40 asm lines), linker script per M3.4 map, tiny stdlib, plasma/rays animation + rotating wireframe cube (fixed-point rotations, line rasterizer) shown via the Phase-2 DP live path; core runs from PL BRAM at 50-100 MHz.
- **Proof (HW):** monitor shows animated cube; UART logs frame times.

---

## 6. Phase 1 M1.2 kickoff spec - Asynchronous FIFO (start coding here)

### Entity & generics
- entity `async_fifo`; generics: `DATA_WIDTH : positive := 8`, `DEPTH : positive := 16` (power of 2; `ADDR_BITS = log2(DEPTH)`; pointer width `ADDR_BITS + 1`).
- **Write domain:** `wr_clk`, `wr_rst` (async assert), `wr_en`, `wr_data(DATA_WIDTH-1 downto 0)`, `wr_full`, `wr_count(ADDR_BITS downto 0)`.
- **Read domain:** `rd_clk`, `rd_rst` (async assert), `rd_en`, `rd_data(DATA_WIDTH-1 downto 0)`, `rd_empty`, `rd_count(ADDR_BITS downto 0)`.
- **Read style (decide before coding):** FWFT/show-ahead recommended - `rd_data` valid when `!rd_empty`; `rd_en` pops; matches UART/video consumption.

### Invariants (these ARE your testbench)
1. Only two gray-coded pointers cross domains (write-ptr -> read domain, read-ptr -> write domain), each bit through a 2FF chain carrying the `ASYNC_REG` attribute; no binary value ever crosses.
2. `wr_full`/`rd_empty` computed in the local domain from the synchronized remote gray pointer:
  - `empty` = gray pointers equal;
  - `full` = gray pointers differ in exactly the two MSBs (the extra MSB bit makes full distinct from empty).
3. Counts are conservative snapshots (skew <= 1 remote clock); status only, never control.
4. **Assertion:** write while `wr_full='1'` never changes memory contents; read while `rd_empty='1'` never advances the read pointer.
5. **Resets:** async assert, 2FF-synchronized release, per domain; pointer chains reset to 0 consistently.
6. **Data path:** BRAM with registered read + one FWFT output stage; zero inferred latches (0 synth warnings).

### Constraints (corrected recipe per review F3; interpret, don't paste)
- **Sim:** `create_clock` for both clocks at your test ratios.
- **Synth XDC per crossing:** `set_max_delay -datapath_only <Tmax>` from each source pointer FF to its first sync FF; `set_bus_skew -rise/-fall` on the multi-bit gray-pointer net group for the segment source-FFs -> first-stage sync FFs (the skew budget must be consistent with how often the source pointers update - never larger than that interval); `ASYNC_REG` on the FF pairs (also makes Vivado keep them physically close). After route, VERIFY with `report_bus_skew` + `report_cdc` - constraints you never re-check after route are decorative.
- **Do NOT combine** `set_clock_groups -asynchronous` with those `max_delays` - groups override them and your skew bound silently disappears. Pick ONE regime; this design uses per-crossing `max_delay` + `bus_skew`.
- Read `report_cdc` (expect exactly the pointer crossings) and the clock interaction report; compute 2FF MTBF once using Vivado-reported register tau values at your clock rates (100 MHz x 67 MHz class -> astronomically high; the exercise is doing the math once, not believing it).

### Testbench contract (self-checking, dual-clock)
- **Reference model:** queue process mirroring expected contents.
- **Drivers:** independent random `wr_en`/`rd_en` at 10/50/90% duty.
- **Clock matrix (full TB under each):** `(100,100)`, `(100,50)`, `(50,100)`, `(100,99.991 MHz)`, `(10,1000)`, `(1000,10)`.
- **Scenarios:** fill/drain at exact boundaries; simultaneous r/w at full/empty; async reset of one domain mid-traffic then conservation from the reset point; power-up empty check.
- **Scoreboard:** popped word == model head always; write/popped/depth counters reconcile at end.
- **Pass:** all matrix runs green, assertions enabled, `>=0.5e6` words. Make the run script the template for every TB for the next 12 months.

---

## 7. Phase 4 - RV32IM, Caches, DDR4 (65-90 h)

### M4.1 M extension (~10-12 h)
- `mul`/`mulh`/`mulhsu`/`mulhu` (3-stage registered or array, document choice); `div`/`divu`/`rem`/`remu` iterative restoring/SRT-lite (<=34 cycles) with pipeline stall on busy.
- **Proof:** `rv32um` full pass + directed sign/zero/overflow-corner vectors in unit TBs.

### M4.2 AXI4 (full) master (~14-18 h)
- `axi4_master`: AR/R INCR bursts (4-8 beats), AW/W/B, outstanding >=2, byte-lane `WSTRB` mapping.
- **Concepts:** 4 KB boundary rules, VALID/READY legality, cache-line fill = 16-byte bursts, channel independence.
- **Proof:** AXI4 BFM TB with R-channel reordering + READY stalls on every channel.

### M4.3 L1 direct-mapped I/D caches, write-back D-cache (~18-24 h)
- 4 KB each, 16-B lines, direct-mapped; I$ read-only refill FSM; D$ dirty bits + write buffer; your `fence` design = global flush op (document); MMIO/FB window uncached by address segmentation (memory map from M3.4).
- **Concepts:** tag/index/offset math, conflict/line-straddle vectors, eviction ordering, cache<->bus outstanding-burst interlock, why framebuffer writes want uncached/streaming rather than cached WB.
- **Proof:** `rv32ui` re-pass with caches enabled against a configurable-latency memory model; directed miss/conflict/straddle vectors; cycle-delta table on 3 benchmarks.

### M4.4 HPC/HP port into PS DDR4 + execute-from-DDR (~16-22 h) [names corrected per review F5]
- **PL:** `axi4_master` -> PS `S_AXI_HP0_FPD` (non-coherent; choice rationale: no running OS shares the carve; ordering by design - R5 loads/flushes, then releases core reset; mailbox lives in PL, not DDR). Coherent alternative `S_AXI_HPC0_FPD` documented with its cost (CCI snooping, SMMU config) - not default.
- **PS:** address segments for the HP port - carve `0x1000_0000-0x10FF_FFFF` (16 MB code+heap) + WAD region `0x1100_0000+` (shareware WAD 4 MB; give 16 MB headroom).
- **Boot flow:** tiny PL BRAM boot ROM at `0x0000_0000` (jump-to-DDR after setup); R5 stub loads ELF+WAD into DDR (`xsdb` dow into R5-visible memory or R5 fetches via its own path), R5 flushes its caches, writes mailbox, releases PL core reset.
- **Proof (HW):** `riscv-tests` subset runs from DDR with caches on; CoreMark score on UART; timing: `WNS>=0` at 100 MHz, attempt 150 MHz once and record.

---

## 8. Phase 5 - doomgeneric bring-up (65-105 h)

### M5.1 C runtime + loader + FILE layer (~15-25 h; scope raised per review F4)
- **Deliverables:** DDR linker script (text/data/bss/heap + FB mapping); your own bump/coalesce `malloc` (~150 lines, document fragmentation policy vs Doom's allocation pattern); **newlib syscall stubs:** `_sbrk`, `_write`, `_read`, `_open`, `_lseek`, `_close`, `_fstat` (+ whatever your newlib config pulls: check link errors, keep list in a table); a tiny read-only "file system": one memory-backed file over the DDR WAD region (`open("doom1.wad")`) -> maps to base+len; everything else -> fail; WAD delivery: `xsdb` download into DDR via R5.
- **FILE-layer contract (gate per review r2F3 - Doom's real access pattern, not a magic-byte peek):** `fopen("doom1.wad")` must succeed by name (match the `-iwad` default filename Doom passes); length via `_fstat`/`fseek(SEEK_END)+ftell`; independent read positions per open handle; `SEEK_SET`/`SEEK_END` both honored; short reads and EOF behavior correct; `fread` of the 4-byte header returns `"IWAD"` or `"PWAD"`, then the lump-directory read (`numlumps` + table) succeeds at the offset from the header.
- **Proof (HW):** hello + `malloc` torture + MB/s memset throughput over UART + the full FILE-layer contract above executed against the DDR WAD region, header lump-directory printed via UART.

### M5.2 Tick + the doomgeneric hooks (~8-12 h)
- **Timer:** free-running PL ms counter register (no PS API). Hooks per fetched contract (section 0): `DG_Init`, `DG_DrawFrame` (blit `DG_ScreenBuffer` -> `fb_writer`, commit page), `DG_SleepMs`, `DG_GetTicksMs`, `DG_GetKey` (your UART RX -> 3-deep key queue; map WASD/arrows/space/enter to Doom keys yourself), `DG_SetWindowTitle` -> no-op. First target `DOOMGENERIC_RESX/Y=320x200`; evaluate `CMAP256` 8-bit (halves FB bandwidth; palette->RGB565 conversion: in blit loop vs in `fb_reader` - measure).
- **Proof (HW):** "fake-doom" test app fills the buffer with a moving gradient at 35 Hz through the same hooks; verify frame pacing, zero tear, zero dropped commits.

### M5.3 doomgeneric build + first light (~20-30 h; raised per review F4: porting friction is real)
- Clone `ozkl/doomgeneric`; add your own platform dir (their pattern: one `dg_*.c` implementing the hooks); `rv32im` cross-build; expect small patches for newlib/libm gaps (`floorf` etc. - keep a patch log); `-Wl,--gc-sections`; link the M5.1 FILE layer; WAD via `doomgeneric_Create` `argv` pointing at your memory-backed filename.
- **Proof (HW):** Doom title screen renders; level starts; input responds even at low FPS.
- **Entry gate (review r2F3):** M5.1's full FILE-layer contract already passed against the WAD in DDR, and `doomgeneric_Create`'s `-iwad` path opens the memory-backed name - if first light hangs, suspect the runtime layer (M5.1) before the engine.

### M5.4 Performance to playable (~15-25 h)
- **Levers (measure each via CoreMark + frame-time histogram on UART):** core clock to timing-closure limit, 2-bit local branch predictor (your RTL), I$ to 8 KB, uncached FB streaming writes, 320x200 + `CMAP256` default, render-quality cvars (detail level).
- **Definition of done:** E1M1 walkthrough, sustained >=15 fps at 320x200, invisible input latency; archive the frame-time histogram + FPS.
- **Stretch (optional, pre-authorized cut):** 640x400, instruction-trace hook for hang debugging.

---

## 9. KR260 integration architecture (least-pain recommendation) [rev2]

```text
[Windows host]--JTAG (Vivado hw_server, xsdb, Vitis)--> [K26]
       |                                                 |
 bitstream + ELF/WAD downloads            PS side: R5#0 bare-metal stub
- psu_init: clocks(PL0)/DDR/de-isolation  - XAVBuf (live src) + XDpPsu (EDID/link train)
                                          - load ELF+WAD into DDR carve, flush
                                          - mailbox -> release PL core reset
                                          A53s held in reset/WFI. No PetaLinux.

[PC USB-TTL]--UART@PMOD<--> [ YOUR PL: rv32i_soc: core|L1$|axi4_master ]
                                   |
                            S_AXI_HP0_FPD --> PS --> DDR4 carve (code/heap/WAD)
                            your video IPs: VTC -> pix_packer -> fb_reader
                                   |-> dp_live_video_in_* (native) -> PS DP TX -> monitor
                            Phase-1 IPs: async_fifo, UART, axi_lite_slave <- M_AXI_HPM0_LPD
```

### Decisions and rationale
1. **No PetaLinux:** R5#0 bare-metal stub handles `psu_init`, DP link training (the single sanctioned vendor-driver use), loader, and mailbox reset control.
2. **Video path:** PL drives the PS DP TX through the native `dp_live_video_in_*` live interface (your VTC owns the pixel clock); DPDMA/`S_AXI_DP` from DDR is the documented fallback for high-res modes.
3. **PL->DDR interface:** `S_AXI_HP0_FPD` non-coherent default (ordering by design); HPC coherent option documented and rejected. SMMU state on K26 PS preset: verify in V3.
4. **PS->PL register path:** `M_AXI_HPM0_LPD` (`0x8000_0000`) for your AXI4-Lite map.
5. **Clocks:** PS PL0 clock -> PL Clock Wizards; record exact PS IP clock-output selection in V3.
6. **Programming loop (gated by V4, exercised in Phase 0):** JTAG program-device first; on power-cycle the K26 boot chain reloads the SOM's own image, so re-program after boot (dev-board habit). Fallbacks if JTAG direct is blocked:
   - **(a)** own `BOOT.BIN` (`fsbl_0` golden + your app/bitstream) flashed per K26 documentation,
   - **(b)** last resort: preinstalled PetaLinux purely as a loader (`xmutil load-bit`) while all app work stays bare-metal. Never "PetaLinux as the platform".

---

## 10. Open verification items (week 1; each has a concrete check)

- **V1 - DP video-in contract:** in the Vivado PS IP (KR260 board preset): DP subsystem ports - exact names/widths of the live-video in ports (`dp_live_video_in_*`: component count, bits per component, pixels per clock, `dp_video_in_clk` frequency rules), `XAVBuf` live-source selection + format registers, `XDpPsu` mode timing that must match the PL raster, and the underflow policy if the PL starves the interface. For indexed (`CMAP256`) scanout: which palette the PS DP TX applies (register table via R5?) vs. converting RGB565 in the PL. Record from the tool + TRM (the board-file preset is the authority, not blog posts).
- **V2 - PS IP PL-side port list for your design:** confirm `M_AXI_HPM0_LPD`/`M_AXI_HPM0_FPD` and `S_AXI_HP0_FPD`/`S_AXI_HPC0_FPD` appear when enabled, their default address segments, and the segment editor path for your DDR carve. Record names + bases. **PROVE the carve:** with `HPM0_LPD` window set to `0x8000_0000` (separate from `HPM0_FPD` `0xA000_0000`) and `HP0` segment set to the full candidate `0x1000_0000-0x11FF_FFFF`: R5 `mrd`/DDR write-read through its own path AND PL core path via `HP0` both succeed at both carve ends, and the region is excluded from anything the loader/psu config reserves (no overlap with ELF load addresses or FSBL/ATF/PMU regions). Record both maps.
- **V3 - SMMU & Clock state:** SMMU state for HP/HPC ports on the K26 preset + PS PL0 clock output availability + PL clock source options. From the PS IP config UI.
- **V4 - JTAG programming loop on KR260 (Phase 0 runs this first):** program a blink+ILA design via `hw_server`; document what survives power-cycle and the exact `psu_init`-before-PL-access sequence. If blocked, exercise fallback chain (Section 9.6) and pick the loop. Gates every hardware proof in this plan.
- **V5 - K26 device facts:** BRAM36/URAM/DSP counts, speed grade, from the Vivado device view; feed the framebuffer sizing math (Section 4, M2.3).
- **V6 - Toolchain + test-env decision D1:** build `rv32ui` once with `spike` (`riscv-isa-sim`) to prove the ELF/tohost harness; decide minimal-Zicsr (recommended) vs stripped env; record the decision here.
  - *WSL2 specifics:* keep the RTL/design tree in the Linux filesystem (`~/...`), never under `/mnt/c` (I/O penalty); GHDL via `apt` (`ghdl-gcc`) on the Ubuntu WSL2 instance; RISC-V toolchain: `riscv-collab` `riscv32-unknown-elf-gcc` release tarball (preferred, clean `rv32ima`/`ilp32`) or `apt` `gcc-riscv64-unknown-elf` with `-march=rv32ima -mabi=ilp32`; `spike` needs a CMake build. Board/JTAG side stays fully on Windows (Vivado `hw_server`, Vitis, `xsdb`) - no `usbipd` needed.
- **V7 - GHDL `--std=08` vs Vivado VHDL-2008 synthesis subset:** pass one 08-ism (e.g. conditional aggregate) through synth early; keep GHDL primary (Verilator VHDL front end not production-grade).

---

## 11. Top risks (with kill-switches)

1. **Doom perf on a hobby RV32:** single-issue in-order RV32IM at 100-150 MHz is roughly 486-class; playable at 320x200 is a fair bar, 640x400 may not be.
   - *Kill-switches:* resolution, `CMAP256`, branch predictor, clock. Done = >=15 fps at 320x200, not 60 fps.
2. **KR260 boot/PR quirks vs plain FPGA boards (V4):**
   - *Kill-switch:* fallback chain in Section 9.6; worst case still ships without adopting PetaLinux as your platform.
3. **DP link training fiddliness (monitor/EDID matrix):**
   - *Kill-switches:* `XAVBuf`/`XDpPsu` on a known-good monitor; DPDMA fallback path; ILA-only fallback for video milestones.
4. **Time-slip:** full plan ~375-528 h.
   - *Kill-switches:* pre-authorized cuts (Section 1) + optional milestones keep the Doom line shippable at ~5-7 h/week; Phases 1, 2, and 4 are independently shippable otherwise.