# Phase 1 TODO Re-Review (Round 3) — agy Sentinel, gemini-4-hydrogen-high

Date: 2026-12-27 — interactive TUI session. Reviewing `phase1/TODO_phase1.md` rev 1.2 against the round-2 findings ([[2026-12-27_phase1_todo_review_r2]]) and the roadmap of record.

## Round-2 Finding Verification

1. **Major 1 (Step 11 ILA clock-domain ambiguity): ADDRESSED** — phase1/TODO_phase1.md:75 mandates clocking the proof ILA from rd_clk and probing only rd_clk-domain signals (word_count, err_count, rd_empty, rd_count, rd_data, rd_en), requiring a separate wr_clk ILA for write-side status and forbidding cross-probing.
2. **Major 2 (P1-D6 async_fifo vs. Step 20 single-clock AXI map): ADDRESSED** — phase1/TODO_phase1.md:46 and :97 revise P1-D6 to recommend sync_fifo (matching s_axi_aclk with no CDC crossings) and allow async_fifo only with an explicitly defined dual-clock topology.

## New Blocker / Major Findings

### Major 1 — async_fifo lacks RAM_STYLE="block" / BRAM-scale guard for M1.2 HW proof (TODO_phase1.md:60,68,72,77 — Steps 6, 7, 11, 12)

- **Why it matters on KR260:** Step 2 (TODO_phase1.md:53) flags that Vivado infers LUTRAM rather than RAMB18/RAMB36 at small default generics (16x8), yet M1.2 omits that guard. Step 6 sets async_fifo defaults to DEPTH=16, DATA_WIDTH=8, and Step 11 instantiates async_fifo across 100 MHz (wr_clk) and 67 MHz (rd_clk) without specifying RAM_STYLE="block" or a BRAM-scale depth. On UltraScale+, Distributed RAM (RAM32M/RAM64M) has synchronous write on wr_clk and asynchronous combinational read into the rd_clk read register — unlike RAMB18E2/RAMB36E2, whose independent write/read clock ports isolate the memory array. That combinational RAM32M output creates an unconstrained wr_clk -> rd_clk timing arc across every rd_data bit, violating Step 7's BRAM invariant, failing Step 12's WNS >= 0 gate under tight 100/67 MHz clk_wiz edge alignment, and generating undeclared data-path crossings in report_cdc.
- **Concrete fix:**
  1. In Step 7 (TODO_phase1.md:68), require RAM_STYLE="block" on the async_fifo memory array (or note that default 16x8 infers LUTRAM unless constrained) and keep BRAM-compatible read/output registers per the reset-exclusion rule.
  2. In Step 11 (TODO_phase1.md:72) and Step 12 (TODO_phase1.md:77), require either RAM_STYLE="block" or a BRAM-scale instance (e.g., DEPTH >= 512) for the HW proof and verify in the post-impl utilization report that async_fifo maps to RAMB18E2/RAMB36E2 (0 LUTRAM).

## Verdict

**No — rev 1.2 is not safe to execute as written** (1 open Major finding: async_fifo LUTRAM vs. BRAM inference in Steps 6, 7, 11, and 12).