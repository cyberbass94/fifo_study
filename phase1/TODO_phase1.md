
# Phase 1 TODO — CDC & Bus Foundations (M1.1–M1.5)

Date: 2026-12-27 — **rev 1.5** (rev 1.0 draft; rev 1.1: round-1 findings 1–10 applied — [[2026-12-27_phase1_todo_review]]; rev 1.2: round-2 verification — all 10 ADDRESSED, 2 new Majors applied — [[2026-12-27_phase1_todo_review_r2]]; rev 1.3: round-3 verification — both ADDRESSED, 1 new Major applied — [[2026-12-27_phase1_todo_review_r3]]; round-4 verdict YES — zero Blocker/Major, loop complete — [[2026-12-27_phase1_todo_review_r4]]; rev 1.4: learning-first restructure; rev 1.5: section separators + inline SVG schematics for Obsidian)
Board: Kria KR260 (K26 SOM, XCK26-SFVC784-2LV-C/I)
Scope: [[kr260_custom_soc_roadmap]] §3 (M1.1–M1.5) + §6 (M1.2 kickoff spec) + §10 (V7). Phase 0 complete — see [[TODO_phase0]].

Note: RTL is yours to write. The reference VHDL files at the repo root (`bit2gray.vhd`, `fifo_w32_d2048.vhd`, `ramb18e2_fifo_standard.vhd`, `dual_port_ram_w32_d2048.vhd`, `axi4s_fifo_w32_d2048.vhd`) are READ-ONLY study material, not deliverables. `phase1_plan.md` at the repo root predates roadmap rev2 — **superseded** by this file + the roadmap; do not follow its milestone numbering.

Hardware needed beyond Phase 0: **USB-TTL serial adapter** (M1.3/M1.4 proofs at 115200) + jumper wires for the PMOD loopback. Everything else is already owned or in the box.

---

## Phase 1 System Map

<svg viewBox="0 0 820 250" style="max-width:100%;height:auto;display:block;margin:12px auto;" xmlns="http://www.w3.org/2000/svg">
  <defs>
    <marker id="arrow-map" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="6" markerHeight="6" orient="auto-start-reverse">
      <path d="M 0 1 L 10 5 L 0 9 z" fill="#94a3b8"/>
    </marker>
    <marker id="arrow-map-cyan" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="6" markerHeight="6" orient="auto-start-reverse">
      <path d="M 0 1 L 10 5 L 0 9 z" fill="#38bdf8"/>
    </marker>
  </defs>
  <rect x="2" y="2" width="816" height="246" rx="10" fill="#0f172a" stroke="#334155" stroke-width="1.5"/>
  <text x="20" y="26" fill="#e2e8f0" font-family="ui-sans-serif,system-ui,sans-serif" font-size="13" font-weight="700">KR260 Phase 1 Architecture — How M1.1–M1.5 Connect</text>
  <!-- PS + SmartConnect -->
  <rect x="20" y="48" width="130" height="72" rx="6" fill="#1e293b" stroke="#64748b" stroke-width="1.5"/>
  <text x="85" y="74" text-anchor="middle" fill="#f8fafc" font-family="ui-monospace,monospace" font-size="12" font-weight="700">Zynq PS</text>
  <text x="85" y="92" text-anchor="middle" fill="#94a3b8" font-family="ui-monospace,monospace" font-size="10">M_AXI_HPM0_LPD</text>
  <text x="85" y="107" text-anchor="middle" fill="#38bdf8" font-family="ui-monospace,monospace" font-size="10">xsdb mrd / mwr</text>
  <rect x="180" y="56" width="110" height="56" rx="6" fill="#1e293b" stroke="#64748b" stroke-width="1.5"/>
  <text x="235" y="81" text-anchor="middle" fill="#e2e8f0" font-family="ui-monospace,monospace" font-size="11" font-weight="600">AXI</text>
  <text x="235" y="97" text-anchor="middle" fill="#e2e8f0" font-family="ui-monospace,monospace" font-size="11" font-weight="600">SmartConnect</text>
  <line x1="150" y1="84" x2="178" y2="84" stroke="#94a3b8" stroke-width="1.5" marker-end="url(#arrow-map)"/>
  <!-- M1.5 AXI-Lite Slave -->
  <rect x="320" y="48" width="150" height="72" rx="6" fill="#172554" stroke="#3b82f6" stroke-width="1.5"/>
  <text x="395" y="72" text-anchor="middle" fill="#93c5fd" font-family="ui-monospace,monospace" font-size="11" font-weight="700">M1.5 axi_lite_slave</text>
  <text x="395" y="90" text-anchor="middle" fill="#cbd5e1" font-family="ui-monospace,monospace" font-size="10">0x600DF00D | Regs</text>
  <text x="395" y="106" text-anchor="middle" fill="#cbd5e1" font-family="ui-monospace,monospace" font-size="10">100 MHz (s_axi_aclk)</text>
  <line x1="290" y1="84" x2="318" y2="84" stroke="#94a3b8" stroke-width="1.5" marker-end="url(#arrow-map)"/>
  <!-- M1.1 sync_fifo -->
  <rect x="505" y="48" width="130" height="72" rx="6" fill="#064e3b" stroke="#10b981" stroke-width="1.5"/>
  <text x="570" y="74" text-anchor="middle" fill="#6ee7b7" font-family="ui-monospace,monospace" font-size="11" font-weight="700">M1.1 sync_fifo</text>
  <text x="570" y="92" text-anchor="middle" fill="#cbd5e1" font-family="ui-monospace,monospace" font-size="10">SDP BRAM + FWFT</text>
  <text x="570" y="107" text-anchor="middle" fill="#cbd5e1" font-family="ui-monospace,monospace" font-size="10">100 MHz</text>
  <line x1="470" y1="74" x2="503" y2="74" stroke="#94a3b8" stroke-width="1.5" marker-end="url(#arrow-map)"/>
  <line x1="505" y1="96" x2="472" y2="96" stroke="#94a3b8" stroke-width="1.5" marker-end="url(#arrow-map)"/>
  <!-- M1.3/M1.4 UART -->
  <rect x="665" y="48" width="135" height="72" rx="6" fill="#3b0764" stroke="#a855f7" stroke-width="1.5"/>
  <text x="732" y="71" text-anchor="middle" fill="#d8b4fe" font-family="ui-monospace,monospace" font-size="11" font-weight="700">M1.3/1.4 UART</text>
  <text x="732" y="88" text-anchor="middle" fill="#cbd5e1" font-family="ui-monospace,monospace" font-size="10">TX + 16x RX</text>
  <text x="732" y="104" text-anchor="middle" fill="#f0abfc" font-family="ui-monospace,monospace" font-size="10">PMOD ↔ USB-TTL</text>
  <line x1="635" y1="84" x2="663" y2="84" stroke="#94a3b8" stroke-width="1.5" marker-end="url(#arrow-map)"/>
  <!-- M1.2 async_fifo standalone CDC proof -->
  <rect x="20" y="150" width="780" height="80" rx="6" fill="#1e293b" stroke="#f59e0b" stroke-width="1.5" stroke-dasharray="6 4"/>
  <text x="36" y="172" fill="#fcd34d" font-family="ui-monospace,monospace" font-size="11" font-weight="700">M1.2 Standalone Hardware CDC Proof (100 MHz → 67 MHz)</text>
  <rect x="40" y="184" width="160" height="34" rx="4" fill="#0f172a" stroke="#38bdf8" stroke-width="1.2"/>
  <text x="120" y="205" text-anchor="middle" fill="#7dd3fc" font-family="ui-monospace,monospace" font-size="10">Pattern Gen (100 MHz)</text>
  <rect x="255" y="184" width="180" height="34" rx="4" fill="#451a03" stroke="#f59e0b" stroke-width="1.5"/>
  <text x="345" y="205" text-anchor="middle" fill="#fde68a" font-family="ui-monospace,monospace" font-size="11" font-weight="700">M1.2 async_fifo (CDC)</text>
  <rect x="490" y="184" width="170" height="34" rx="4" fill="#0f172a" stroke="#34d399" stroke-width="1.2"/>
  <text x="575" y="205" text-anchor="middle" fill="#6ee7b7" font-family="ui-monospace,monospace" font-size="10">Seq Checker (67 MHz)</text>
  <rect x="690" y="184" width="90" height="34" rx="4" fill="#0f172a" stroke="#94a3b8" stroke-width="1.2"/>
  <text x="735" y="205" text-anchor="middle" fill="#e2e8f0" font-family="ui-monospace,monospace" font-size="10">ILA (67 MHz)</text>
  <line x1="200" y1="201" x2="253" y2="201" stroke="#38bdf8" stroke-width="1.5" marker-end="url(#arrow-map-cyan)"/>
  <line x1="435" y1="201" x2="488" y2="201" stroke="#38bdf8" stroke-width="1.5" marker-end="url(#arrow-map-cyan)"/>
  <line x1="660" y1="201" x2="688" y2="201" stroke="#94a3b8" stroke-width="1.5" marker-end="url(#arrow-map)"/>
</svg>

---

## Facts Inherited from Phase 0 (verified — do not re-derive)

| Fact | Value | Source |
|---|---|---|
| xsdb de-isolation sequence | VERIFIED working: halt `Cortex-A53 #0` → `targets -set PSU` → source `psu_init.tcl` → `psu_init` → `psu_ps_pl_isolation_removal` → `psu_ps_pl_reset_config`; then refresh the Vivado hw target; no `rst -system` after PL programming | [[TODO_phase0]] step 16 (user-verified 2026-12-27) |
| Clocks | raw `pl_clk0` ≈ 200 MHz (measured ~199.998) but **STOPPED until the xsdb sequence runs**; the design clock is the clk_wiz output = 100 MHz — all divider/blink/timing math uses the divided clock | Phase 0 HW + steps 15/17 |
| ILA/dbg_hub | does NOT enumerate until `pl_clk0` runs (xsdb sequence + hw target refresh) — a bitstream-only program is not enough for any ILA proof | [[TODO_phase0]] steps 15/17 |
| LED pins | UF1 = F8, UF2 = E8, LVCMOS18 (bank 66, VCCO_HPA 1.0–1.8 V) | [[TODO_phase0]] verified facts |
| AXI | `M_AXI_HPM0_LPD` window base `0x8000_0000` (OCCUPIED by the Phase 0 bring-up slave — see step 22); magic-reg convention `0x600DF00D`; SmartConnect mandatory between HPM0_LPD and any AXI-Lite slave | roadmap M1.5 + Phase 0 step 8 |
| PMOD/HDIO banks 43–45 | LVCMOS33 allowed (1.2–3.3 V) — the roadmap's LVCMOS33 note applies HERE only, never on bank 66 | roadmap |
| JTAG | on-board FTDI at CC J4; re-program the PL after every power-cycle (SOM boot chain owns reload) | Phase 0 |

---

## Design Trade-offs to Decide Before Coding (record answers in this file)

- **P1-D1 — FIFO read style (M1.1/M1.2):** **FWFT / show-ahead** (`rd_data` is valid whenever `!rd_empty`; `rd_en` acts as an ack/pop) vs. **registered read** (`rd_data` appears 1 cycle after `rd_en`).
  - *What this teaches & consequence:* FWFT eliminates the 1-cycle read-latency bubble in downstream consumers (UART TX, AXI-Stream, Phase 2 video scanout), at the cost of a small output-stage skid/prefetch register sitting in front of the BRAM's registered read. Roadmap recommends FWFT (default if undecided).
- **P1-D2 — `sync_fifo` full/empty tracking (M1.1):** **Extra pointer MSB** (`ADDR_BITS+1` pointers; `empty` when `wr_ptr == rd_ptr`, `full` when MSBs differ and lower bits match) vs. **width-exact occupancy counter** (`count` incremented on `wr && !rd`, decremented on `rd && !wr`).
  - *What this teaches & consequence:* Extra-MSB pointers teach the exact indexing geometry you will reuse in M1.2's Gray-code `async_fifo`. An occupancy counter is intuitive for single-clock status, but cannot cross clock domains directly. Pick one and write down why.
- **P1-D3 — UART `tx_start` while busy policy (M1.3):** **Ignore** new `tx_start` pulses while `tx_busy='1'` vs. **1-deep queue/buffer**.
  - *What this teaches & consequence:* Hardware interfaces must define backpressure semantics explicitly—never leave them accidental. Note how choosing "ignore" directly affects M1.4's PC echo path (making a `sync_fifo` buffer mandatory between RX and TX). Choose, document, and test explicitly.
- **P1-D4 — Testbench run-script template (all milestones):** Standardize the `make sim` target structure (GHDL `--std=08`, analyze → elaborate → run with assertions enabled).
  - *What this teaches & consequence:* Reproducible, single-command self-checking simulation is the backbone of RTL velocity for the next 12 months (roadmap §6).
- **P1-D5 — Block Design (BD) strategy:** Extend the Phase 0 `design_1` project (add a second `clk_wiz` output + FIFO/UART/AXI-Lite blocks) vs. create a fresh project.
  - *Recommendation:* Extend Phase 0—the reset tree, `xsdb` flow, and XDC pin facts are already hardware-proven there. **When reopening `design_1`, first verify `clk_wiz/locked` → `proc_sys_reset/dcm_locked` is wired (Phase 0 round-4 Minor 1 carryover) before adding SmartConnect/M1.5 blocks.**
- **P1-D6 — Which FIFO the M1.5 register map exposes:** `sync_fifo` (M1.1, single-clock) vs. `async_fifo` (M1.2).
  - *What this teaches & consequence:* `axi_lite_slave` runs solely on `s_axi_aclk` (100 MHz). Using `sync_fifo` (**recommended**) keeps push/pop/status free of unnecessary CDC crossings, while the 100/67 MHz CDC proof lives cleanly in M1.2 step 11. Using `async_fifo` is ONLY valid with an explicitly defined dual-clock topology in steps 20/22 (e.g., two `async_fifo`s in a 100→67→100 MHz loopback, or AXI-side push at 100 MHz feeding a 67 MHz consumer with only write-domain status exposed to AXI)—never a bare `async_fifo` whose both ports the AXI slave drives/samples.

---

## A. M1.1 — Parameterized Synchronous FIFO (~6–8 h)

### Milestone Brief
- **What you will learn:** How elastic storage decouples a producer from a consumer in a single clock domain, how circular-buffer wrap-around distinguishes "full" from "empty," and how your RTL coding style controls whether Vivado synthesizes Block RAM (`RAMB18E2`/`RAMB36E2`) vs. distributed LUTRAM.
- **Digital design concepts touched:**
  - **Circular buffer & wrap-around ambiguity:** With `DEPTH = 2^N`, `N`-bit read and write pointers are identical both when the FIFO is empty and when it is completely full. Adding a `(N+1)`th MSB (or tracking a separate `count`) resolves the ambiguity cleanly.
  - **FWFT vs. standard registered read:** Block RAM reads are inherently synchronous (data appears 1 cycle after `rd_addr` is presented). To get FWFT ("show-ahead") behavior, you build a tiny prefetch/output stage that keeps the next valid word ready on `rd_data` before `rd_en` is asserted.
  - **Simple dual-port (SDP) vs. true dual-port (TDP):** A synchronous FIFO only ever writes on one port and reads on the other—SDP is sufficient and maps natively to FPGA Block RAM primitives.
  - **Self-checking verification:** Instead of eyeballing waveforms, a behavioral reference queue in the testbench predicts every popped word and catches off-by-one/corner bugs automatically.
- **What you will build & prove:** Parameterized `sync_fifo.vhd` + self-checking `tb_sync_fifo.vhd` passing all corner cases in GHDL `--std=08`. (No standalone HW proof—it is re-proven inside M1.2 and M1.4/M1.5.)

### Schematic — `sync_fifo` (SDP BRAM + Extra-MSB Pointers + FWFT Stage)

<svg viewBox="0 0 780 250" style="max-width:100%;height:auto;display:block;margin:12px auto;" xmlns="http://www.w3.org/2000/svg">
  <defs>
    <marker id="arrow-m11" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="6" markerHeight="6" orient="auto-start-reverse">
      <path d="M 0 1 L 10 5 L 0 9 z" fill="#94a3b8"/>
    </marker>
    <marker id="arrow-m11-grn" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="6" markerHeight="6" orient="auto-start-reverse">
      <path d="M 0 1 L 10 5 L 0 9 z" fill="#34d399"/>
    </marker>
  </defs>
  <rect x="2" y="2" width="776" height="246" rx="10" fill="#0f172a" stroke="#334155" stroke-width="1.5"/>
  <text x="20" y="26" fill="#6ee7b7" font-family="ui-sans-serif,system-ui,sans-serif" font-size="13" font-weight="700">sync_fifo — Single Clock Domain (clk, srst)</text>
  <!-- Write Control -->
  <rect x="24" y="48" width="160" height="82" rx="6" fill="#1e293b" stroke="#38bdf8" stroke-width="1.5"/>
  <text x="104" y="70" text-anchor="middle" fill="#7dd3fc" font-family="ui-monospace,monospace" font-size="11" font-weight="700">Write Pointer</text>
  <text x="104" y="88" text-anchor="middle" fill="#cbd5e1" font-family="ui-monospace,monospace" font-size="10">wr_ptr[N:0]</text>
  <text x="104" y="104" text-anchor="middle" fill="#94a3b8" font-family="ui-monospace,monospace" font-size="9">inc on wr_en &amp; !full</text>
  <text x="104" y="120" text-anchor="middle" fill="#f8fafc" font-family="ui-monospace,monospace" font-size="9">addr = wr_ptr[N-1:0]</text>
  <!-- SDP BRAM -->
  <rect x="240" y="48" width="190" height="110" rx="6" fill="#064e3b" stroke="#10b981" stroke-width="1.5"/>
  <text x="335" y="74" text-anchor="middle" fill="#6ee7b7" font-family="ui-monospace,monospace" font-size="12" font-weight="700">SDP Block RAM</text>
  <text x="335" y="94" text-anchor="middle" fill="#cbd5e1" font-family="ui-monospace,monospace" font-size="10">DEPTH × DATA_WIDTH</text>
  <text x="335" y="112" text-anchor="middle" fill="#a7f3d0" font-family="ui-monospace,monospace" font-size="9">Sync Read (no async rst!)</text>
  <text x="335" y="128" text-anchor="middle" fill="#94a3b8" font-family="ui-monospace,monospace" font-size="9">Port A: wr_addr, wr_data</text>
  <text x="335" y="143" text-anchor="middle" fill="#94a3b8" font-family="ui-monospace,monospace" font-size="9">Port B: rd_addr → ram_q</text>
  <!-- FWFT Output Stage -->
  <rect x="475" y="58" width="160" height="82" rx="6" fill="#1e293b" stroke="#a855f7" stroke-width="1.5"/>
  <text x="555" y="80" text-anchor="middle" fill="#d8b4fe" font-family="ui-monospace,monospace" font-size="11" font-weight="700">FWFT Output Stage</text>
  <text x="555" y="98" text-anchor="middle" fill="#cbd5e1" font-family="ui-monospace,monospace" font-size="10">Prefetch Reg / Mux</text>
  <text x="555" y="115" text-anchor="middle" fill="#94a3b8" font-family="ui-monospace,monospace" font-size="9">rd_data valid when !empty</text>
  <text x="555" y="130" text-anchor="middle" fill="#94a3b8" font-family="ui-monospace,monospace" font-size="9">rd_en pops next word</text>
  <!-- Read Control -->
  <rect x="24" y="148" width="160" height="82" rx="6" fill="#1e293b" stroke="#38bdf8" stroke-width="1.5"/>
  <text x="104" y="170" text-anchor="middle" fill="#7dd3fc" font-family="ui-monospace,monospace" font-size="11" font-weight="700">Read Pointer</text>
  <text x="104" y="188" text-anchor="middle" fill="#cbd5e1" font-family="ui-monospace,monospace" font-size="10">rd_ptr[N:0]</text>
  <text x="104" y="204" text-anchor="middle" fill="#94a3b8" font-family="ui-monospace,monospace" font-size="9">inc on rd_en &amp; !empty</text>
  <text x="104" y="220" text-anchor="middle" fill="#f8fafc" font-family="ui-monospace,monospace" font-size="9">addr = rd_ptr[N-1:0]</text>
  <!-- Flag Logic -->
  <rect x="240" y="176" width="395" height="54" rx="6" fill="#172554" stroke="#3b82f6" stroke-width="1.5"/>
  <text x="437" y="196" text-anchor="middle" fill="#93c5fd" font-family="ui-monospace,monospace" font-size="11" font-weight="700">Flag &amp; Occupancy Comparators</text>
  <text x="437" y="216" text-anchor="middle" fill="#e2e8f0" font-family="ui-monospace,monospace" font-size="10">empty: wr == rd  |  full: (wr[N]!=rd[N]) &amp;&amp; (wr[N-1:0]==rd[N-1:0])  |  count = wr - rd</text>
  <!-- Outputs -->
  <text x="705" y="95" text-anchor="middle" fill="#e2e8f0" font-family="ui-monospace,monospace" font-size="11" font-weight="700">rd_data</text>
  <text x="705" y="198" text-anchor="middle" fill="#fbbf24" font-family="ui-monospace,monospace" font-size="10">full, empty</text>
  <text x="705" y="214" text-anchor="middle" fill="#fbbf24" font-family="ui-monospace,monospace" font-size="10">count[N:0]</text>
  <!-- Arrows -->
  <line x1="184" y1="88" x2="238" y2="88" stroke="#94a3b8" stroke-width="1.5" marker-end="url(#arrow-m11)"/>
  <line x1="184" y1="180" x2="238" y2="140" stroke="#94a3b8" stroke-width="1.5" marker-end="url(#arrow-m11)"/>
  <line x1="430" y1="98" x2="473" y2="98" stroke="#34d399" stroke-width="1.5" marker-end="url(#arrow-m11-grn)"/>
  <line x1="635" y1="98" x2="672" y2="98" stroke="#34d399" stroke-width="1.5" marker-end="url(#arrow-m11-grn)"/>
  <line x1="184" y1="115" x2="238" y2="192" stroke="#94a3b8" stroke-width="1.2" marker-end="url(#arrow-m11)"/>
  <line x1="184" y1="205" x2="238" y2="205" stroke="#94a3b8" stroke-width="1.2" marker-end="url(#arrow-m11)"/>
  <line x1="635" y1="203" x2="665" y2="203" stroke="#94a3b8" stroke-width="1.2" marker-end="url(#arrow-m11)"/>
</svg>

### Design & Simulation Steps
- [ ] 1. Write `phase1/sync_fifo.vhd`: generics `DATA_WIDTH`, `DEPTH` (power of 2); ports per roadmap §3 M1.1: `clk`, `srst`, `wr_en`, `wr_data`, `full`, `rd_en`, `rd_data`, `empty`, `count`. Apply **P1-D1** and **P1-D2**.
- [ ] 2. Design the memory array as **simple dual-port** (1 write port / 1 read port) with synchronous read and zero inferred latches. Verify BRAM inference in synthesis (see Guardrails).
- [ ] 3. Write `tb_sync_fifo.vhd`: self-checking GHDL TB with a behavioral reference-queue model; test simultaneous read+write, exactly-full / exactly-empty corners, and assert that write-when-full never mutates memory and read-when-empty never advances the pointer.
- [ ] 4. Run GHDL `--std=08` analyze + elaborate + run green using the **P1-D4** `make sim` template.
- [ ] 5. Record design notes in the session note (pointer/flag math, BRAM inference decision). **No HW proof for M1.1** — fabric IP, re-proven as the body of M1.2.

> [!NOTE] Hardware & Tool Guardrails (M1.1)
> - **BRAM inference trap:** At small default depths, Vivado infers LUTRAM instead of `RAMB18E2`/`RAMB36E2`. Verify BRAM inference with a BRAM-scale instantiation (e.g., `1024x32`) or `RAM_STYLE="block"`, and check the synthesis resource report against `DEPTH × DATA_WIDTH`.

### Check Your Understanding (M1.1)
1. Why can't you tell `full` from `empty` using only `ADDR_BITS`-wide pointers without an extra bit or counter?
2. If you write and read simultaneously when the FIFO is neither full nor empty, what happens to `count`, and what happens if you try to write+read when `full='1'` (or `empty='1'`)?
3. Why does adding an asynchronous reset to the memory array prevent Vivado from inferring Block RAM?

---

## B. M1.2 — Asynchronous FIFO, Gray-code CDC (~10–14 h) ← Kickoff Spec: Roadmap §6

### Milestone Brief
- **What you will learn:** How two completely independent clock domains exchange multi-bit data safely without metastability corruption, dropped words, or phantom reads—and how to constrain and verify Clock-Domain Crossing (CDC) paths in real FPGA timing tools.
- **Digital design concepts touched:**
  - **Why binary pointers fail across CDC:** Incrementing `0111 → 1000` flips 4 bits at once. Under routing skew between two asynchronous clocks, the receiving domain can sample a mix of old and new bits (e.g., `1111` or `0000`), jumping to a completely bogus address.
  - **Gray-code guarantee:** Adjacent Gray-code values differ in **exactly 1 bit**. Under CDC skew, the receiving domain can only ever sample either the *old* pointer or the *new* pointer—never a phantom intermediate value.
  - **2FF synchronizers & MTBF:** Passing each Gray bit through a 2-stage flip-flop chain (`ASYNC_REG`) gives metastable states ~1 clock period to resolve before downstream logic reads them, pushing Mean Time Between Failures (MTBF) into astronomical timescales.
  - **Conservative local flags:** Because the remote Gray pointer arrives 2–3 cycles late, `wr_full` stays asserted slightly longer than the true physical occupancy, and `rd_empty` stays asserted slightly longer too. That conservatism is what guarantees zero overflow and zero underflow.
  - **Full/empty in Gray space:** With `(ADDR_BITS + 1)`-bit Gray pointers, `empty` is still `wr_ptr_gray == rd_ptr_gray`, while `full` occurs when the **top two MSBs differ** and all lower bits match.
  - **CDC constraints (`max_delay` + `bus_skew` vs. `clock_groups`):** Bounding source-FF → first-sync-FF delay with `set_max_delay -datapath_only` and bounding multi-bit spread with `set_bus_skew` ensures two consecutive Gray transitions never overlap in flight. Using `set_clock_groups -asynchronous` would silently delete those bounds!
- **What you will build & prove:** `async_fifo.vhd` + 6-ratio clock-matrix `tb_async_fifo.vhd` (`≥ 0.5e6` words) + Vivado CDC/skew/MTBF analysis + KR260 `100 MHz → 67 MHz` hardware proof (`100,000` words, zero corruption).

### Schematic — `async_fifo` (Dual-Clock CDC Boundary & Gray-Code 2FF Syncs)

<svg viewBox="0 0 820 320" style="max-width:100%;height:auto;display:block;margin:12px auto;" xmlns="http://www.w3.org/2000/svg">
  <defs>
    <marker id="arrow-m12" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="6" markerHeight="6" orient="auto-start-reverse">
      <path d="M 0 1 L 10 5 L 0 9 z" fill="#94a3b8"/>
    </marker>
    <marker id="arrow-m12-amb" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="6" markerHeight="6" orient="auto-start-reverse">
      <path d="M 0 1 L 10 5 L 0 9 z" fill="#fbbf24"/>
    </marker>
  </defs>
  <rect x="2" y="2" width="816" height="316" rx="10" fill="#0f172a" stroke="#334155" stroke-width="1.5"/>
  <!-- Domain Labels -->
  <text x="24" y="26" fill="#38bdf8" font-family="ui-sans-serif,system-ui,sans-serif" font-size="13" font-weight="700">WRITE DOMAIN (wr_clk, wr_rst)</text>
  <text x="530" y="26" fill="#34d399" font-family="ui-sans-serif,system-ui,sans-serif" font-size="13" font-weight="700">READ DOMAIN (rd_clk, rd_rst)</text>
  <!-- CDC Boundary Line -->
  <line x1="410" y1="36" x2="410" y2="306" stroke="#f59e0b" stroke-width="2" stroke-dasharray="6 5"/>
  <rect x="364" y="36" width="92" height="18" rx="4" fill="#451a03" stroke="#f59e0b" stroke-width="1"/>
  <text x="410" y="48" text-anchor="middle" fill="#fde68a" font-family="ui-monospace,monospace" font-size="9" font-weight="700">CDC BOUNDARY</text>
  <!-- Dual-Clock BRAM (straddles boundary) -->
  <rect x="310" y="64" width="200" height="72" rx="6" fill="#064e3b" stroke="#10b981" stroke-width="1.5"/>
  <text x="410" y="86" text-anchor="middle" fill="#6ee7b7" font-family="ui-monospace,monospace" font-size="11" font-weight="700">RAMB18E2 / RAMB36E2</text>
  <text x="410" y="104" text-anchor="middle" fill="#cbd5e1" font-family="ui-monospace,monospace" font-size="10">wr_clk Port A | rd_clk Port B</text>
  <text x="410" y="122" text-anchor="middle" fill="#a7f3d0" font-family="ui-monospace,monospace" font-size="9">RAM_STYLE="block" (0 LUTRAM)</text>
  <!-- Write Ptr + Bin2Gray -->
  <rect x="24" y="64" width="160" height="72" rx="6" fill="#1e293b" stroke="#38bdf8" stroke-width="1.5"/>
  <text x="104" y="84" text-anchor="middle" fill="#7dd3fc" font-family="ui-monospace,monospace" font-size="11" font-weight="700">wr_ptr_bin / gray</text>
  <text x="104" y="102" text-anchor="middle" fill="#cbd5e1" font-family="ui-monospace,monospace" font-size="9">wr_data → Port A</text>
  <text x="104" y="118" text-anchor="middle" fill="#94a3b8" font-family="ui-monospace,monospace" font-size="9">Gray reg drives CDC</text>
  <!-- Read Ptr + Bin2Gray + FWFT -->
  <rect x="626" y="64" width="170" height="72" rx="6" fill="#1e293b" stroke="#34d399" stroke-width="1.5"/>
  <text x="711" y="84" text-anchor="middle" fill="#6ee7b7" font-family="ui-monospace,monospace" font-size="11" font-weight="700">rd_ptr_bin / gray</text>
  <text x="711" y="102" text-anchor="middle" fill="#cbd5e1" font-family="ui-monospace,monospace" font-size="9">Port B → FWFT Stage</text>
  <text x="711" y="118" text-anchor="middle" fill="#94a3b8" font-family="ui-monospace,monospace" font-size="9">→ rd_data</text>
  <!-- 2FF Sync: wr_gray -> rd_clk (top crossing) -->
  <rect x="445" y="156" width="150" height="46" rx="6" fill="#451a03" stroke="#f59e0b" stroke-width="1.5"/>
  <text x="520" y="175" text-anchor="middle" fill="#fde68a" font-family="ui-monospace,monospace" font-size="10" font-weight="700">2FF ASYNC_REG (rd_clk)</text>
  <text x="520" y="191" text-anchor="middle" fill="#cbd5e1" font-family="ui-monospace,monospace" font-size="9">wr_gray_sync2</text>
  <!-- 2FF Sync: rd_gray -> wr_clk (bottom crossing) -->
  <rect x="225" y="156" width="150" height="46" rx="6" fill="#451a03" stroke="#f59e0b" stroke-width="1.5"/>
  <text x="300" y="175" text-anchor="middle" fill="#fde68a" font-family="ui-monospace,monospace" font-size="10" font-weight="700">2FF ASYNC_REG (wr_clk)</text>
  <text x="300" y="191" text-anchor="middle" fill="#cbd5e1" font-family="ui-monospace,monospace" font-size="9">rd_gray_sync2</text>
  <!-- Full Logic (wr domain) -->
  <rect x="24" y="224" width="350" height="68" rx="6" fill="#172554" stroke="#3b82f6" stroke-width="1.5"/>
  <text x="199" y="245" text-anchor="middle" fill="#93c5fd" font-family="ui-monospace,monospace" font-size="11" font-weight="700">Write Flag Logic (wr_full, wr_count)</text>
  <text x="199" y="264" text-anchor="middle" fill="#e2e8f0" font-family="ui-monospace,monospace" font-size="10">wr_full: top 2 MSBs differ &amp;&amp; lower bits equal</text>
  <text x="199" y="280" text-anchor="middle" fill="#94a3b8" font-family="ui-monospace,monospace" font-size="9">(conservative — never overflows)</text>
  <!-- Empty Logic (rd domain) -->
  <rect x="446" y="224" width="350" height="68" rx="6" fill="#172554" stroke="#3b82f6" stroke-width="1.5"/>
  <text x="621" y="245" text-anchor="middle" fill="#93c5fd" font-family="ui-monospace,monospace" font-size="11" font-weight="700">Read Flag Logic (rd_empty, rd_count)</text>
  <text x="621" y="264" text-anchor="middle" fill="#e2e8f0" font-family="ui-monospace,monospace" font-size="10">rd_empty: rd_gray == wr_gray_sync2</text>
  <text x="621" y="280" text-anchor="middle" fill="#94a3b8" font-family="ui-monospace,monospace" font-size="9">(conservative — never underflows)</text>
  <!-- Arrows -->
  <line x1="184" y1="98" x2="308" y2="98" stroke="#94a3b8" stroke-width="1.5" marker-end="url(#arrow-m12)"/>
  <line x1="510" y1="98" x2="624" y2="98" stroke="#94a3b8" stroke-width="1.5" marker-end="url(#arrow-m12)"/>
  <!-- Gray crossings -->
  <path d="M 104 136 L 104 148 L 430 148 L 443 172" fill="none" stroke="#fbbf24" stroke-width="1.5" marker-end="url(#arrow-m12-amb)"/>
  <path d="M 711 136 L 711 148 L 390 148 L 377 172" fill="none" stroke="#fbbf24" stroke-width="1.5" marker-end="url(#arrow-m12-amb)"/>
  <line x1="300" y1="202" x2="300" y2="222" stroke="#94a3b8" stroke-width="1.5" marker-end="url(#arrow-m12)"/>
  <line x1="520" y1="202" x2="520" y2="222" stroke="#94a3b8" stroke-width="1.5" marker-end="url(#arrow-m12)"/>
  <text x="410" y="309" text-anchor="middle" fill="#fcd34d" font-family="ui-monospace,monospace" font-size="9">XDC: set_max_delay -datapath_only + set_bus_skew ≤ min(T_wr, T_rd) — NO set_clock_groups</text>
</svg>

### Design, Simulation & Hardware Steps
- [ ] 6. Write `phase1/async_fifo.vhd` per roadmap §6 entity & generics: `DATA_WIDTH : positive := 8`, `DEPTH : positive := 16` (power of 2; `ADDR_BITS = log2(DEPTH)`; pointer width `ADDR_BITS + 1`). Write domain: `wr_clk`, `wr_rst` (async assert), `wr_en`, `wr_data`, `wr_full`, `wr_count(ADDR_BITS downto 0)`. Read domain mirrors (`rd_clk`, `rd_rst`, `rd_en`, `rd_data`, `rd_empty`, `rd_count`). Read style per **P1-D1**.
- [ ] 7. Implement the §6 invariants:
  - Only the two Gray-coded pointers cross domains, each bit through a 2FF chain carrying `ASYNC_REG`; **no binary value ever crosses**.
  - `empty` = Gray pointers equal; `full` = Gray pointers differ in exactly the two MSBs and match in all lower bits.
  - `wr_count`/`rd_count` are conservative snapshots (skew ≤ 1 remote clock) — status only, never control.
  - Assertions: write while `wr_full='1'` never changes memory contents; read while `rd_empty='1'` never advances the read pointer.
  - Resets: async assert, 2FF-synchronized release, per domain; pointer chains reset to 0 consistently.
  - Data path: BRAM array + registered read + one FWFT output stage (if FWFT chosen); **do NOT async-reset the BRAM array or its read/output register** (reset only pointers, flags, and FWFT valid stage). Zero inferred latches (0 synth warnings).
- [ ] 8. Write `tb_async_fifo.vhd` per the §6 testbench contract:
  - Reference-queue model; independent random `wr_en`/`rd_en` at 10/50/90% duty.
  - **Clock matrix (full TB under each):** `(100, 100)`, `(100, 50)`, `(50, 100)`, `(100, 99.991 MHz)`, `(10, 1000)`, `(1000, 10)` MHz.
  - Scenarios: fill/drain at exact boundaries; simultaneous r/w at full/empty; async reset of one domain mid-traffic then conservation from the reset point; power-up empty check.
  - Scoreboard: popped word == model head always; write/popped/depth counters reconcile at end. **Pass = all matrix runs green, assertions enabled, ≥ 0.5e6 words.**
- [ ] 9. Write module-scoped CDC constraints (`SCOPED_TO_REF async_fifo` XDC):
  - Per crossing: `set_max_delay -datapath_only <Tmax>` (= largest clock period involved) from each source pointer FF to its first sync FF.
  - Multi-bit Gray bus: `set_bus_skew -rise/-fall` for source-FFs → first-stage sync FFs, bounded `≤ min(T_wr, T_rd)` so skew never exceeds one source update interval.
  - `ASYNC_REG` on the 2FF sync pairs and reset-synchronizer pairs; `set_false_path` to the async preset/clear pins of the reset-synchronizer FFs.
  - **Do NOT add `set_clock_groups -asynchronous`** across these paths.
  - After route: inspect `report_bus_skew`, `report_cdc`, and the clock interaction report; compute 2FF MTBF once using Vivado-reported register $\tau$ values at your clock rates.
- [ ] 10. **V7 check (roadmap §10):** Pass one VHDL-2008-ism (e.g., a conditional aggregate) through Vivado synthesis early; GHDL `--std=08` stays primary sim. Record the result.
- [ ] 11. **HW proof:** Extend the Phase 0 BD per **P1-D5** with a second `clk_wiz` output (`100 MHz` write domain, `67 MHz` read domain) and `async_fifo` between them.
  - Generate a known pattern in the `wr_clk` domain and read/check it in the `rd_clk` domain with an **on-fabric sequence checker** (counts `≥ 100,000` received words, latches `err_count` on mismatch).
  - Use an ILA clocked by `rd_clk` to capture `word_count`, `err_count`, and sample words. **1e5 words, zero corruption** is the pass criterion; archive the ILA capture + checker result under `phase1/proofs/`.
- [ ] 12. Timing & implementation gate: final run meets **WNS ≥ 0 AND WHS ≥ 0**; `report_cdc` shows **only** the two pointer crossings plus the declared reset-synchronizer crossings (no undeclared crossings); `report_bus_skew` + clock interaction report verified; post-impl utilization confirms `async_fifo` maps to `RAMB18E2`/`RAMB36E2` (0 LUTRAM); MTBF math recorded in the session note.

> [!WARNING] Hardware & Tool Guardrails (M1.2)
> - **BRAM-scale / `RAM_STYLE="block"` guard:** At the default `16x8`, Vivado infers distributed LUTRAM (`RAM32M`/`RAM64M`), whose asynchronous combinational read creates an unconstrained `wr_clk → rd_clk` timing arc across every `rd_data` bit under tight `100/67 MHz` `clk_wiz` edge alignment—failing WNS and polluting `report_cdc`. Force `RAM_STYLE="block"` on the memory array (or use `DEPTH ≥ 512` in HW) and verify 0 LUTRAM in post-impl utilization.
> - **Reset exclusion for BRAM:** An async reset on the BRAM read path breaks `RAMB18E2`/`RAMB36E2` inference or forces the output register out of `DOA_REG`/`DOB_REG` into fabric FFs.
> - **ILA clock-domain rule:** An ILA core has **one** `clk` input. Clock the proof ILA with `rd_clk` and probe **only** `rd_clk`-domain signals (`word_count`, `err_count`, `rd_empty`, `rd_count`, `rd_data`, `rd_en`). If you also want write-side status (`wr_full`, `wr_count`), use a **separate** ILA clocked by `wr_clk`—never cross-probe domains with one ILA.
> - **Phase 0 board loop:** `pl_clk0` is stopped until the verified `xsdb` sequence runs ([[TODO_phase0]] step 16) and the hw target is refreshed; `clk_wiz` will not lock and `dbg_hub`/ILA will not enumerate on a bitstream-only program.
> - **HW reset polarity:** Define `wr_rst`/`rd_rst` explicitly against active-low `pl_resetn0` (e.g., inverted `pl_resetn0` per domain, or a second `proc_sys_reset` clocked by `67 MHz`), giving each domain async assert / synchronized release. Record the choice in the session note.

### Check Your Understanding (M1.2)
1. Why must `full` in Gray code check that the **two** MSBs differ (rather than just the single MSB like in binary)?
2. Why does `set_clock_groups -asynchronous` break our Gray-code CDC guarantee even though the clocks are genuinely asynchronous?
3. During an async reset of `wr_clk` mid-traffic, why is it critical that `rd_clk` doesn't interpret the resetting write pointer as valid new data?

---

## C. M1.3 — UART TX, 8N1 (~6–8 h)

### Milestone Brief
- **What you will learn:** How asynchronous serial protocols work without a shared clock wire, how to derive clean baud timing from a fast system clock with bounded frequency error, and why external I/O pins must be glitch-free.
- **Digital design concepts touched:**
  - **8N1 framing & baud timing:** 1 start bit (`0`), 8 data bits (LSB-first), 1 stop bit (`1`) = 10 bit-times per byte. Because there is no clock wire, TX and RX rely on agreed bit periods; a baud divider with `< 2%` error leaves comfortable margin inside the total ~4–5% system budget.
  - **Registered output discipline:** Driving `tx_pin` from a combinational mux (e.g., `tx_busy` gating) can emit runt glitches onto the external wire that a sensitive RX mistakes for a false start bit. Keep `tx_pin` purely registered.
  - **Backpressure semantics:** Explicitly choosing and testing what `tx_start` does while `tx_busy='1'` (**P1-D3**).
- **What you will build & prove:** `uart_tx.vhd` + bit-timing checker `tb_uart_tx.vhd` + live `115200` baud `"OK!"` output on a KR260 PMOD pin read by a PC USB-TTL adapter and verified by ILA.

### Design, Simulation & Hardware Steps
- [ ] 13. **Verify PMOD pin + bank** from `board_resources/kr260_schematic.pdf` + UG1092 BEFORE writing any XDC (PMOD/HDIO banks 43–45 = `LVCMOS33`; do NOT reuse Phase 0 bank-66 `LVCMOS18` facts). Record the chosen pin in this file.
- [ ] 14. Write `phase1/uart_tx.vhd`: `clk`, `srst`, `tx_start`, `tx_data[7:0]`, `tx_busy`, `tx_pin`; generics `CLK_HZ`, `BAUD`. Implement baud divider + remainder (**< 2% divider error vs. 10-bit-time budget—show the math**), LSB-first shift, stop-bit margin, and no combinational `busy → pin` path.
- [ ] 15. Write `tb_uart_tx.vhd`: independent byte-framing checker with bit-timing assertions; back-to-back frames; start-while-busy behavior per **P1-D3** tested explicitly.
- [ ] 16. **HW proof:** PMOD TX pin + USB-TTL reader at `115200` receives `OK!` repeatedly; ILA-verified divider accuracy (`868` clocks/bit at `115200 @ 100 MHz`). Save transcript/screenshot → `phase1/proofs/`.

> [!NOTE] Hardware & Tool Guardrails (M1.3)
> - **ILA window for slow baud rates:** At `100 MHz`, 1 bit at `115200` baud is `868` clocks (~8,680 clocks for one 10-bit frame). Use ILA transition capture / capture control rather than trying to capture raw continuous samples across multiple frames.

### Check Your Understanding (M1.3)
1. At `100 MHz` and `115200` baud, what is the exact integer divider (`868` vs `868.055...`), what is the resulting percentage error, and how many clocks of drift accumulate by the stop bit?
2. Why is a combinational path from `tx_busy` or `tx_start` to `tx_pin` dangerous on a physical PMOD wire?

---

## D. M1.4 — UART RX with 16x Oversampling (~8–10 h)

### Milestone Brief
- **What you will learn:** How a receiver recovers timing and clean data from an unclocked, noisy, asynchronous serial wire—and how to calculate and verify a real-world system clock-tolerance budget.
- **Digital design concepts touched:**
  - **Input synchronization:** `rx_pin` is completely asynchronous to `clk`; feeding it directly to edge-detection and sampling FFs risks metastability and inter-FF routing skew. A 2FF `ASYNC_REG` synchronizer must sit at the front door.
  - **16x oversampling & bit-center alignment:** Running an internal tick at `16 × BAUD` lets the RX detect the falling start edge within `1/16`th of a bit time, wait `8` ticks to verify the start bit's center (rejecting narrow glitches), and then sample every subsequent data/stop bit every `16` ticks right at its center.
  - **Majority voting:** Taking 2-of-3 or 3-of-3 samples around the bit center rejects single-tick impulse noise.
  - **System error budget:** Framing fails when the *combined* TX + RX clock drift pushes the stop-bit sample outside the stop bit (~±4–5% total for 8N1). Testing with directed worst-case byte/phase patterns proves the exact boundary where `frame_err` triggers.
- **What you will build & prove:** `uart_rx.vhd` + jitter/glitch/offset `tb_uart_rx.vhd` + two separate HW proofs on KR260 (jumper loopback + buffered 1 KB PC echo).

### Schematic — `uart_rx` (2FF Input Sync + 16x Oversampling + Majority Voter)

<svg viewBox="0 0 800 180" style="max-width:100%;height:auto;display:block;margin:12px auto;" xmlns="http://www.w3.org/2000/svg">
  <defs>
    <marker id="arrow-m14" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="6" markerHeight="6" orient="auto-start-reverse">
      <path d="M 0 1 L 10 5 L 0 9 z" fill="#94a3b8"/>
    </marker>
  </defs>
  <rect x="2" y="2" width="796" height="176" rx="10" fill="#0f172a" stroke="#334155" stroke-width="1.5"/>
  <text x="20" y="26" fill="#d8b4fe" font-family="ui-sans-serif,system-ui,sans-serif" font-size="13" font-weight="700">uart_rx — 16x Oversampling Datapath (clk, srst)</text>
  <text x="38" y="88" text-anchor="middle" fill="#f0abfc" font-family="ui-monospace,monospace" font-size="11" font-weight="700">rx_pin</text>
  <text x="38" y="104" text-anchor="middle" fill="#94a3b8" font-family="ui-monospace,monospace" font-size="9">(async)</text>
  <!-- 2FF Sync -->
  <rect x="76" y="54" width="120" height="66" rx="6" fill="#451a03" stroke="#f59e0b" stroke-width="1.5"/>
  <text x="136" y="78" text-anchor="middle" fill="#fde68a" font-family="ui-monospace,monospace" font-size="11" font-weight="700">2FF Sync</text>
  <text x="136" y="96" text-anchor="middle" fill="#cbd5e1" font-family="ui-monospace,monospace" font-size="9">ASYNC_REG</text>
  <text x="136" y="110" text-anchor="middle" fill="#94a3b8" font-family="ui-monospace,monospace" font-size="9">rx_sync2</text>
  <!-- Edge Detect + 16x FSM -->
  <rect x="230" y="54" width="160" height="66" rx="6" fill="#1e293b" stroke="#38bdf8" stroke-width="1.5"/>
  <text x="310" y="76" text-anchor="middle" fill="#7dd3fc" font-family="ui-monospace,monospace" font-size="11" font-weight="700">Start Detect + FSM</text>
  <text x="310" y="94" text-anchor="middle" fill="#cbd5e1" font-family="ui-monospace,monospace" font-size="9">16x baud tick</text>
  <text x="310" y="109" text-anchor="middle" fill="#94a3b8" font-family="ui-monospace,monospace" font-size="9">+8 start, +16 data/stop</text>
  <!-- Majority Voter -->
  <rect x="424" y="54" width="145" height="66" rx="6" fill="#1e293b" stroke="#a855f7" stroke-width="1.5"/>
  <text x="496" y="76" text-anchor="middle" fill="#d8b4fe" font-family="ui-monospace,monospace" font-size="11" font-weight="700">Majority Voter</text>
  <text x="496" y="94" text-anchor="middle" fill="#cbd5e1" font-family="ui-monospace,monospace" font-size="9">2-of-3 / 3-of-3</text>
  <text x="496" y="109" text-anchor="middle" fill="#94a3b8" font-family="ui-monospace,monospace" font-size="9">at bit center</text>
  <!-- Shift Reg + Frame Check -->
  <rect x="604" y="54" width="170" height="66" rx="6" fill="#064e3b" stroke="#10b981" stroke-width="1.5"/>
  <text x="689" y="76" text-anchor="middle" fill="#6ee7b7" font-family="ui-monospace,monospace" font-size="11" font-weight="700">Shift Reg &amp; Check</text>
  <text x="689" y="94" text-anchor="middle" fill="#cbd5e1" font-family="ui-monospace,monospace" font-size="9">rx_data[7:0], rx_valid</text>
  <text x="689" y="109" text-anchor="middle" fill="#fca5a5" font-family="ui-monospace,monospace" font-size="9">frame_err (stop == '0')</text>
  <!-- Arrows -->
  <line x1="60" y1="87" x2="74" y2="87" stroke="#94a3b8" stroke-width="1.5" marker-end="url(#arrow-m14)"/>
  <line x1="196" y1="87" x2="228" y2="87" stroke="#94a3b8" stroke-width="1.5" marker-end="url(#arrow-m14)"/>
  <line x1="390" y1="87" x2="422" y2="87" stroke="#94a3b8" stroke-width="1.5" marker-end="url(#arrow-m14)"/>
  <line x1="569" y1="87" x2="602" y2="87" stroke="#94a3b8" stroke-width="1.5" marker-end="url(#arrow-m14)"/>
  <text x="400" y="154" text-anchor="middle" fill="#94a3b8" font-family="ui-monospace,monospace" font-size="10">Total 8N1 Clock-Drift Budget (TX + RX combined): ~±4–5% before stop-bit sample slips</text>
</svg>

### Design, Simulation & Hardware Steps
- [ ] 17. Write `phase1/uart_rx.vhd`: `clk`, `srst`, `rx_pin`, `rx_data`, `rx_valid`, `frame_err` (+ optional parity); generics `CLK_HZ`, `BAUD`. Include a **2FF `ASYNC_REG` synchronizer** on `rx_pin` ahead of start-edge detection and oversampling; start-edge detection with re-arm; 3-of-3 or 2-of-3 majority sampling at bit centers; `frame_err` = stop bit low.
- [ ] 18. Write `tb_uart_rx.vhd` per roadmap (corrected per reviews F3+r2F2):
  - Test jitter on the start edge and a line glitch mid-byte.
  - Clock-offset vectors at **±2% AND ±3% per side MUST pass**.
  - Negative test defined by **COMBINED TX+RX mismatch** (~±4–5% total for 8N1): construct a directed byte pattern + start phase where accumulated offset demonstrably pushes the stop-bit sample outside the stop bit, and require `frame_err` on **exactly** those bytes (waveform math, not "set offsets to 4.5% and expect errors").
  - Design and document your own **baud budget table** in the session note (also an exit-gate item, step 24).
- [ ] 19. **HW proof — two separate topologies, never mixed:**
  - **(a) Jumper loopback:** PMOD TX→RX jumper driven by a PL pattern generator, checked by a PL pattern checker.
  - **(b) PC echo:** PC USB-TTL → PL `rx_pin` → **`sync_fifo` (M1.1) buffer** → PL `tx_pin` → PC; inject a 1 KB random stream, echo it, `diff` clean. (The FIFO buffer prevents dropped bytes under small PC/PL baud mismatch if **P1-D3** ignores `tx_start` while busy.)
  - Wire up `frame_err` counter for readback via the M1.5 register map.

> [!WARNING] Hardware & Tool Guardrails (M1.4)
> - **No driver contention:** Never connect the TX→RX jumper and the USB-TTL TX wire to PMOD RX at the same time—they will fight each other electrically. Run topology (a) and topology (b) separately.

### Check Your Understanding (M1.4)
1. Why is `16x` oversampling used instead of `1x` or `4x`—specifically, what is the worst-case start-edge alignment error at `16x`?
2. Why does a `0x55` (`01010101`) or `0x00` byte behave differently under clock drift when testing `frame_err` vs. `0xFF`?
3. Why did we put `sync_fifo` between RX and TX in the PC echo hardware test even though both run at `115200` nominal baud?

---

## E. M1.5 — AXI4-Lite Slave Register Block (~12–16 h)

### Milestone Brief
- **What you will learn:** How a processor (Zynq PS or your future RV32 core) talks to custom PL peripherals over an industry-standard memory-mapped bus, and how AXI's channel-decoupled `VALID`/`READY` protocol prevents bus deadlocks.
- **Digital design concepts touched:**
  - **AXI4-Lite 5-channel decoupling:** Write Address (`AW`), Write Data (`W`), Write Response (`B`), Read Address (`AR`), and Read Data (`R`) are independent handshake channels. **`VALID` must never depend combinationally on `READY`** (wait for `VALID` before asserting `READY`, or register `VALID` independently)—otherwise a master waiting on `READY` and a slave waiting on `VALID` will deadlock.
  - **Arbitration & single-outstanding:** Defining deterministic rules (per AM004) when `AW` and `AR` arrive simultaneously, and tracking one active transaction cleanly.
  - **Byte lanes & error responses:** Using `WSTRB` for partial-word writes, and returning `DECERR` (`2'b11`) on unmapped addresses instead of silently failing.
  - **Side-effect-safe reads:** Reading a FIFO-pop register must pop **once** per transaction (on the `RVALID && RREADY` handshake or `AR` acceptance), never repeatedly while a master stalls `RREADY='0'`.
- **What you will build & prove:** `axi_lite_slave.vhd` + randomized-stall BFM testbench + Vivado BD integration via SmartConnect to `M_AXI_HPM0_LPD` + `xsdb` `mrd`/`mwr` proof printing hello over your PL UART.

### Schematic — `axi_lite_slave` (5-Channel Handshake & Register Map)

<svg viewBox="0 0 800 220" style="max-width:100%;height:auto;display:block;margin:12px auto;" xmlns="http://www.w3.org/2000/svg">
  <defs>
    <marker id="arrow-m15" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="6" markerHeight="6" orient="auto-start-reverse">
      <path d="M 0 1 L 10 5 L 0 9 z" fill="#94a3b8"/>
    </marker>
  </defs>
  <rect x="2" y="2" width="796" height="216" rx="10" fill="#0f172a" stroke="#334155" stroke-width="1.5"/>
  <text x="20" y="26" fill="#93c5fd" font-family="ui-sans-serif,system-ui,sans-serif" font-size="13" font-weight="700">axi_lite_slave — Decoupled 5-Channel Interface (s_axi_aclk)</text>
  <!-- SmartConnect -->
  <rect x="24" y="48" width="140" height="148" rx="6" fill="#1e293b" stroke="#64748b" stroke-width="1.5"/>
  <text x="94" y="114" text-anchor="middle" fill="#e2e8f0" font-family="ui-monospace,monospace" font-size="11" font-weight="700">AXI</text>
  <text x="94" y="132" text-anchor="middle" fill="#e2e8f0" font-family="ui-monospace,monospace" font-size="11" font-weight="700">SmartConnect</text>
  <text x="94" y="154" text-anchor="middle" fill="#94a3b8" font-family="ui-monospace,monospace" font-size="9">← M_AXI_HPM0_LPD</text>
  <!-- 5 channels -->
  <text x="225" y="64" text-anchor="middle" fill="#38bdf8" font-family="ui-monospace,monospace" font-size="10">AW (addr) →</text>
  <text x="225" y="94" text-anchor="middle" fill="#38bdf8" font-family="ui-monospace,monospace" font-size="10">W (data/strb) →</text>
  <text x="225" y="124" text-anchor="middle" fill="#fbbf24" font-family="ui-monospace,monospace" font-size="10">← B (OKAY/DECERR)</text>
  <text x="225" y="154" text-anchor="middle" fill="#34d399" font-family="ui-monospace,monospace" font-size="10">AR (addr) →</text>
  <text x="225" y="184" text-anchor="middle" fill="#34d399" font-family="ui-monospace,monospace" font-size="10">← R (data/resp)</text>
  <line x1="164" y1="68" x2="286" y2="68" stroke="#38bdf8" stroke-width="1.2" marker-end="url(#arrow-m15)"/>
  <line x1="164" y1="98" x2="286" y2="98" stroke="#38bdf8" stroke-width="1.2" marker-end="url(#arrow-m15)"/>
  <line x1="288" y1="128" x2="166" y2="128" stroke="#fbbf24" stroke-width="1.2" marker-end="url(#arrow-m15)"/>
  <line x1="164" y1="158" x2="286" y2="158" stroke="#34d399" stroke-width="1.2" marker-end="url(#arrow-m15)"/>
  <line x1="288" y1="188" x2="166" y2="188" stroke="#34d399" stroke-width="1.2" marker-end="url(#arrow-m15)"/>
  <!-- Arbiter + FSM -->
  <rect x="290" y="48" width="210" height="148" rx="6" fill="#172554" stroke="#3b82f6" stroke-width="1.5"/>
  <text x="395" y="74" text-anchor="middle" fill="#93c5fd" font-family="ui-monospace,monospace" font-size="11" font-weight="700">FSM &amp; AM004 Arbiter</text>
  <text x="395" y="96" text-anchor="middle" fill="#cbd5e1" font-family="ui-monospace,monospace" font-size="9">• VALID indep. of READY</text>
  <text x="395" y="114" text-anchor="middle" fill="#cbd5e1" font-family="ui-monospace,monospace" font-size="9">• Single outstanding txn</text>
  <text x="395" y="132" text-anchor="middle" fill="#cbd5e1" font-family="ui-monospace,monospace" font-size="9">• WSTRB byte enables</text>
  <text x="395" y="150" text-anchor="middle" fill="#cbd5e1" font-family="ui-monospace,monospace" font-size="9">• DECERR on unmapped</text>
  <text x="395" y="168" text-anchor="middle" fill="#fde68a" font-family="ui-monospace,monospace" font-size="9">• 1 pop per RVALID&amp;&amp;RREADY</text>
  <!-- Register Map -->
  <rect x="536" y="48" width="240" height="148" rx="6" fill="#1e293b" stroke="#10b981" stroke-width="1.5"/>
  <text x="656" y="72" text-anchor="middle" fill="#6ee7b7" font-family="ui-monospace,monospace" font-size="11" font-weight="700">Register Map (Peripherals)</text>
  <text x="656" y="96" text-anchor="middle" fill="#f8fafc" font-family="ui-monospace,monospace" font-size="10">+0x00: Magic RO (0x600DF00D)</text>
  <text x="656" y="118" text-anchor="middle" fill="#cbd5e1" font-family="ui-monospace,monospace" font-size="10">+0x04: UART TX Trigger</text>
  <text x="656" y="140" text-anchor="middle" fill="#cbd5e1" font-family="ui-monospace,monospace" font-size="10">+0x08: UART RX + frame_err</text>
  <text x="656" y="162" text-anchor="middle" fill="#cbd5e1" font-family="ui-monospace,monospace" font-size="10">+0x0C: sync_fifo Push/Pop</text>
  <text x="656" y="182" text-anchor="middle" fill="#94a3b8" font-family="ui-monospace,monospace" font-size="9">(+0x10: FIFO Status)</text>
  <line x1="500" y1="122" x2="534" y2="122" stroke="#94a3b8" stroke-width="1.5" marker-end="url(#arrow-m15)"/>
</svg>

### Design, Simulation & Hardware Steps
- [ ] 20. Write `phase1/axi_lite_slave.vhd` per AM004 (3 fixed arbitration rules): AW/W/AR/B/R channels; minimal register map per **P1-D6** (recommended: `sync_fifo` on `s_axi_aclk`):
  - UART TX trigger
  - RX last byte + `frame_err` counter
  - FIFO push/pop + status
  - Magic RO register `0x600DF00D`
  - Ensure `VALID` is independent of `READY` (no combinational loops), single outstanding transaction, `DECERR` on unmapped addresses, `WSTRB` byte lanes, and single-pop-on-handshake for FIFO reads.
- [ ] 21. Write an AXI-Lite master BFM testbench: randomized `READY` stalls on every channel, simultaneous `AW`/`AR` torture, `DECERR` vectors, full readback scoreboard, **plus a stalled-pop check** (hold `RREADY` low for many cycles mid-read and verify the FIFO pops exactly once).
- [ ] 22. BD integration: connect via **AXI SmartConnect** to PS `M_AXI_HPM0_LPD`. Record the Address Editor base address (see Guardrails). Assign resets: `interconnect_aresetn` → SmartConnect `aresetn`; `peripheral_aresetn` → `axi_lite_slave` `aresetn`.
- [ ] 23. **HW proof** (`xsdb` — Phase 0 sequence verbatim, hw target refresh included): `mrd` at the **recorded** Address Editor base → `0x600DF00D`; `mwr` to the UART TX trigger → your PL UART prints hello at `115200` over the Phase 1 PMOD wiring. Save transcript → `phase1/proofs/`.

> [!WARNING] Hardware & Tool Guardrails (M1.5)
> - **SmartConnect mandatory:** Do NOT wire AXI-Lite RTL directly to `M_AXI_HPM0_LPD` (Phase 0 step 8 rule).
> - **Phase 0 address collision:** Under **P1-D5**, the Phase 0 bring-up magic slave already occupies `0x8000_0000`—explicitly remove/replace it, or assign the new block a distinct offset and **record the Address Editor base** (step 23 must use the recorded value, never a guessed one).

### Check Your Understanding (M1.5)
1. What happens if an AXI-Lite slave asserts `AWREADY <= AWVALID` while a master asserts `AWVALID <= AWREADY`?
2. Why does AXI4-Lite separate `AW` and `W` into two channels, and what must your slave do if `WVALID` arrives *before* `AWVALID` (or vice versa)?
3. Why would popping a FIFO on `ARVALID` without gating by transaction completion—or popping whenever `RVALID='1'`—cause data loss under `RREADY` backpressure?

---

## F. Phase-1 Exit Gate

- [ ] 24. Phase 1 is DONE only when ALL of:
  - All TBs green in one `make sim` (**P1-D4** template).
  - `phase1/proofs/` holds:
    - M1.2 ILA capture + on-fabric checker result (`1e5` words zero corruption),
    - M1.3 UART transcript **and ILA baud-accuracy capture** (`868` clocks/bit at `115200 @ 100 MHz`),
    - M1.4 loopback + 1 KB echo `diff`,
    - M1.5 `xsdb` `mrd`/`mwr` transcript.
  - M1.2 CDC: `report_cdc` shows exactly the declared crossings (step 12); `report_bus_skew` + clock interaction report verified; post-impl utilization confirms 0 LUTRAM; MTBF math recorded; WNS/WHS ≥ 0.
  - M1.4 baud budget table recorded in the session note.
  - V7 result recorded.
  - Decisions **P1-D1…P1-D6** recorded in this file.

  Then Phase 2 (M2.1 VTC — roadmap §4).

---

## Open Items to Verify While You Work

- PMOD pin numbers + bank for the UART proofs (step 13).
- ~~Fractional-divider trick for 99.991 MHz~~ — **resolved (review Minor 9): no trick needed.** Generate the clock directly in the GHDL TB (`half_period := 5000.45 ps`; ps/fs resolution handles it).
- ILA capture window sizing for the step-11 checker readout and the step-16 baud-accuracy capture (transition capture / capture control).
