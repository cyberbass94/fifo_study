---
date: 2026-12-30
tags:
  - digital-design
  - bram
  - vivado
  - kr260
  - phase1
module: sync_fifo
status: reference
---

# Phase 1 Notes: Inferring Block RAM vs. LUTRAM in Vivado (KR260)

Reference: [[TODO_phase1]] (Chapter 1 Guardrails) | Companions: [[phase1_fwft]], [[phase1_circular_buffer]]

---

## 1. Inline Array vs. Separate Component

A common misconception is that putting a RAM array in its own `.vhd` component is required for Vivado to infer Block RAM (`RAMB18E2` / `RAMB36E2`).

**In reality, inline vs. component makes zero difference to synthesis.**
Vivado analyzes the **RTL access pattern** and **memory size** — not file boundaries. An inline `mem` array inside `sync_fifo.vhd` and a separate `sdp_ram.vhd` component synthesize to the exact same silicon primitives.

---

## 2. How Vivado Decides: BRAM vs. LUTRAM vs. Flip-Flops

<svg viewBox="0 0 800 280" style="max-width:100%;height:auto;display:block;margin:12px auto;" xmlns="http://www.w3.org/2000/svg">
  <defs>
    <marker id="arr-bram" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="6" markerHeight="6" orient="auto-start-reverse">
      <path d="M 0 1 L 10 5 L 0 9 z" fill="#94a3b8"/>
    </marker>
  </defs>
  <rect x="2" y="2" width="796" height="276" rx="10" fill="#0f172a" stroke="#334155" stroke-width="1.5"/>
  <text x="20" y="28" fill="#6ee7b7" font-family="ui-sans-serif,system-ui,sans-serif" font-size="13" font-weight="700">Vivado Memory Inference Decision Tree (UltraScale+ / KR260)</text>

  <!-- Step 1: Reset check -->
  <rect x="24" y="52" width="210" height="68" rx="6" fill="#1e293b" stroke="#38bdf8" stroke-width="1.5"/>
  <text x="129" y="74" text-anchor="middle" fill="#7dd3fc" font-family="ui-monospace,monospace" font-size="11" font-weight="700">1. Is mem reset on srst?</text>
  <text x="129" y="94" text-anchor="middle" fill="#cbd5e1" font-family="ui-monospace,monospace" font-size="9">mem &lt;= (others =&gt; '0')?</text>
  <text x="129" y="110" text-anchor="middle" fill="#94a3b8" font-family="ui-monospace,monospace" font-size="9">BRAM has NO bulk reset pin</text>

  <!-- Step 1 YES -> FFs -->
  <rect x="24" y="160" width="210" height="58" rx="6" fill="#4c0519" stroke="#f43f5e" stroke-width="1.5"/>
  <text x="129" y="182" text-anchor="middle" fill="#fda4af" font-family="ui-monospace,monospace" font-size="11" font-weight="700">Flip-Flops (FDRE)</text>
  <text x="129" y="200" text-anchor="middle" fill="#fecdd3" font-family="ui-monospace,monospace" font-size="9">Huge area! Never reset mem</text>
  <line x1="129" y1="120" x2="129" y2="158" stroke="#94a3b8" stroke-width="1.5" marker-end="url(#arr-bram)"/>
  <text x="142" y="144" fill="#fda4af" font-family="ui-monospace,monospace" font-size="9" font-weight="700">YES</text>

  <!-- Step 2: Sync read check -->
  <rect x="285" y="52" width="220" height="68" rx="6" fill="#1e293b" stroke="#38bdf8" stroke-width="1.5"/>
  <text x="395" y="74" text-anchor="middle" fill="#7dd3fc" font-family="ui-monospace,monospace" font-size="11" font-weight="700">2. Is read synchronous?</text>
  <text x="395" y="94" text-anchor="middle" fill="#cbd5e1" font-family="ui-monospace,monospace" font-size="9">ram_q &lt;= mem(rd_addr)</text>
  <text x="395" y="110" text-anchor="middle" fill="#94a3b8" font-family="ui-monospace,monospace" font-size="9">inside rising_edge(clk)?</text>
  <line x1="234" y1="86" x2="283" y2="86" stroke="#94a3b8" stroke-width="1.5" marker-end="url(#arr-bram)"/>
  <text x="256" y="78" fill="#6ee7b7" font-family="ui-monospace,monospace" font-size="9" font-weight="700">NO</text>

  <!-- Step 2 NO -> LUTRAM -->
  <rect x="285" y="160" width="220" height="58" rx="6" fill="#451a03" stroke="#f59e0b" stroke-width="1.5"/>
  <text x="395" y="182" text-anchor="middle" fill="#fde68a" font-family="ui-monospace,monospace" font-size="11" font-weight="700">LUTRAM (Distributed)</text>
  <text x="395" y="200" text-anchor="middle" fill="#fcd34d" font-family="ui-monospace,monospace" font-size="9">Async read forces LUTs (RAM32M)</text>
  <line x1="395" y1="120" x2="395" y2="158" stroke="#94a3b8" stroke-width="1.5" marker-end="url(#arr-bram)"/>
  <text x="408" y="144" fill="#fbbf24" font-family="ui-monospace,monospace" font-size="9" font-weight="700">NO</text>

  <!-- Step 3: Size / attribute check -->
  <rect x="555" y="52" width="220" height="68" rx="6" fill="#1e293b" stroke="#38bdf8" stroke-width="1.5"/>
  <text x="665" y="74" text-anchor="middle" fill="#7dd3fc" font-family="ui-monospace,monospace" font-size="11" font-weight="700">3. Size ≥ threshold OR</text>
  <text x="665" y="92" text-anchor="middle" fill="#7dd3fc" font-family="ui-monospace,monospace" font-size="11" font-weight="700">ram_style = "block"?</text>
  <text x="665" y="110" text-anchor="middle" fill="#94a3b8" font-family="ui-monospace,monospace" font-size="9">e.g. 8x8 (64b) vs 1024x32 (32Kb)</text>
  <line x1="505" y1="86" x2="553" y2="86" stroke="#94a3b8" stroke-width="1.5" marker-end="url(#arr-bram)"/>
  <text x="526" y="78" fill="#6ee7b7" font-family="ui-monospace,monospace" font-size="9" font-weight="700">YES</text>

  <!-- Step 3 YES -> BRAM -->
  <rect x="555" y="160" width="220" height="58" rx="6" fill="#064e3b" stroke="#10b981" stroke-width="1.5"/>
  <text x="665" y="182" text-anchor="middle" fill="#6ee7b7" font-family="ui-monospace,monospace" font-size="11" font-weight="700">Block RAM (RAMB18/36E2)</text>
  <text x="665" y="200" text-anchor="middle" fill="#a7f3d0" font-family="ui-monospace,monospace" font-size="9">Zero LUTs for storage!</text>
  <line x1="665" y1="120" x2="665" y2="158" stroke="#94a3b8" stroke-width="1.5" marker-end="url(#arr-bram)"/>
  <text x="678" y="144" fill="#6ee7b7" font-family="ui-monospace,monospace" font-size="9" font-weight="700">YES</text>

  <!-- Step 3 NO note -->
  <rect x="24" y="232" width="751" height="32" rx="6" fill="#172554" stroke="#3b82f6" stroke-width="1.2"/>
  <text x="400" y="252" text-anchor="middle" fill="#e2e8f0" font-family="ui-monospace,monospace" font-size="10">If Step 3 is NO (e.g. small DEPTH=8 without ram_style="block"), Vivado auto-picks LUTRAM to save BRAMs.</text>
</svg>

---

## 3. The 4 Rules for Clean SDP BRAM Inference in VHDL

1. **Declare a clean 1D array of `std_logic_vector`:**
   ```vhdl
   type mem_t is array (0 to DEPTH - 1) of std_logic_vector(DATA_WIDTH - 1 downto 0);
   signal mem : mem_t;
   ```
2. **Never reset `mem`:**
   Reset `wr_ptr`, `rd_ptr`, `ram_valid`, and `out_valid` on `srst = '1'` — **leave `mem` out of the reset branch**.
3. **Synchronous write + synchronous read (1 write port, 1 read port):**
   ```vhdl
   -- Inside process_write (rising_edge(clk)):
   if wr_en = '1' and full_i = '0' then
     mem(to_integer(wr_addr)) <= wr_data;
     wr_ptr <= wr_ptr + 1;
   end if;

   -- Inside process_read (rising_edge(clk)):
   if rd_en_ram = '1' then
     ram_q <= mem(to_integer(rd_addr));
     rd_ptr <= rd_ptr + 1;
   end if;
   ```
   *(Do not reset `ram_q` either if you want Vivado to pack `ram_q` into the BRAM's built-in `DOA/DOB` output register.)*
4. **Verify BRAM vs. LUTRAM at scale (or with `ram_style`):**
   - At `DEPTH = 8, DATA_WIDTH = 8` (64 bits), Vivado normally infers **LUTRAM** (`RAM32M`) because one `RAMB18E2` is 18,432 bits.
   - To force BRAM even at small sizes, add:
     ```vhdl
     attribute ram_style : string;
     attribute ram_style of mem : signal is "block";
     ```
   - Or test synthesis with a BRAM-scale instance (e.g., `DEPTH = 1024, DATA_WIDTH = 32`) and check the **Utilization Report** (`Block RAM Tile` > 0, `LUT as Memory` = 0).

---

## 4. Why Resetting `mem` Kills BRAM Inference

If you write this inside `if srst = '1' then`:
```vhdl
mem <= (others => (others => '0')); -- ❌ NEVER DO THIS
```
Vivado is **physically unable** to map `mem` to Block RAM (`RAMB18E2` / `RAMB36E2`):
- **No bulk-clear hardware:** A Block RAM is a dense SRAM matrix with only one write port. It can write **one address per clock cycle**, not all `DEPTH` rows simultaneously on a single `srst` pulse.
- **Forced Flip-Flop fallback:** To obey `mem <= (others => (others => '0'))` in 1 clock cycle, synthesis abandons BRAM (and even LUTRAM) and builds the entire memory array out of individual `FDRE` flip-flops — exploding area and routing.
- **The fix:** Reset only the **pointers and valid flags** (`wr_ptr <= 0`, `rd_ptr <= 0`, `ram_valid <= '0'`, `out_valid <= '0'`). Whatever stale bytes sit in `mem` are invisible once pointers and valid flags are `0`, and will simply be overwritten before they can ever be read.
