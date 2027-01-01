---
date: 2027-01-01
tags:
  - digital-design
  - fifo
  - fwft
  - bram
  - phase1
module: sync_fifo
status: reference
---

# Phase 1 Notes: Circular Buffer MSB, 1-FF vs. 2-FF FWFT & Naming

Reference: [[TODO_phase1]] (Chapter 1 — M1.1 `sync_fifo`) | Code: `phase1/sync_fifo.vhd`

---

## 1. Circular Buffer & Why We Need an Extra MSB

A FIFO of depth $D = 2^N$ uses a flat memory array indexed by $N$ address bits (`0` to `2^N - 1`). When a pointer reaches the top and increments, it wraps back to `0` — forming a **circular buffer**.

- **Problem with $N$-bit pointers:** When Empty (`wr_ptr = 000, rd_ptr = 000`) and when Full after 8 writes (`wr_ptr = 000, rd_ptr = 000`), both look identical.
- **Solution with $(N+1)$-bit pointers (`ptr(N downto 0)`):**
  - `ptr(N-1 downto 0)` indexes `mem`.
  - `ptr(N)` is the **lap / wrap bit**.
  - **`empty_ram`:** `wr_ptr = rd_ptr` (all $N+1$ bits match).
  - **`full_ram`:** `wr_ptr /= rd_ptr` AND `wr_addr = rd_addr` (MSBs differ, lower bits match).

---

## 2. Standard Signal Naming Cheat Sheet

In RTL, **`_q`** comes from the flip-flop **`D` (input) / `Q` (output)** convention. Avoid putting `_reg` on combinational signals (like `empty_ram` or `full_ram`) because `_reg` specifically tells another engineer *"this is a flip-flop with 1-cycle latency."*

| Signal | Role | Kind |
|---|---|---|
| `mem` | BRAM storage array (`DEPTH × DATA_WIDTH`) | SDP BRAM (no reset) |
| `wr_ptr`, `rd_ptr` | `(ADDR_BITS + 1)`-bit write / read pointers for `mem` | Registers |
| `empty_ram` | `'1'` when `mem` has no unread words (`wr_ptr = rd_ptr`) | Combinational |
| `full_ram` | `'1'` when `mem` is full (MSBs differ, lower bits match) | Combinational |
| `ram_q` | Registered output (`Q`) of `mem` (Stage 1 data) | BRAM output FF (no reset) |
| `ram_valid` | `'1'` when `ram_q` holds an unread word | 1-bit FF (`srst → '0'`) |
| `ram_rd_en` | Read-enable for `mem` (loads `ram_q` & increments `rd_ptr`) | Combinational |
| `s1_q` | Fabric output register after `ram_q` (Stage 2 data → `rd_data`) | Fabric FF (no reset) |
| `out_valid` | `'1'` when `s1_q` holds an unread word (`empty <= not out_valid`) | 1-bit FF (`srst → '0'`) |
| `s1_rd_en` | Read-enable for Stage 1 (loads `s1_q` from `ram_q`) | Combinational |
| `rd_en` | External input: consumer is popping the head word right now | Port |
| `empty` | External output: `'1'` when no word is ready on `rd_data` | Port |

---

## 3. Core FWFT Idea: Standard Read vs. 1-FF FWFT vs. 2-FF FWFT

In a **standard (non-FWFT)** FIFO, you wait for `rd_en = '1'` *before* reading `mem`, so `rd_data` arrives 1 cycle later.
In **FWFT (First-Word Fall-Through)**, you **prefetch** from `mem` automatically before the consumer asserts `rd_en`, so `rd_data` is *already* sitting in a flip-flop whenever `empty = '0'`.

### 1-FF (1-Stage) FWFT Cheat Sheet
`mem → ram_q → rd_data`

- **`ram_valid = '1'`** means `ram_q` holds an unread word.
- **`empty = not ram_valid`** (external output).
- **`ram_rd_en = '1'`** when `mem` is not empty **AND** either:
  - `ram_q` is empty (`ram_valid = '0'`), so we prefetch the first word, **OR**
  - `rd_en = '1'`, because the consumer is taking `ram_q` on this clock edge, so we refill `ram_q` from `mem` on the exact same edge.

> [!NOTE] Correction on "Single Register Bubble"
> A single register **with no prefetch** has a 1-cycle latency bubble. A single register **`ram_q` WITH `ram_valid` + `ram_rd_en`** has **ZERO bubbles** on back-to-back reads for a 1-cycle BRAM! Adding a 2nd register (`s1_q`) is *not* required to fix a bubble — it is an optional pipeline stage for `Fmax` (data-path timing isolation) or 2-cycle BRAMs (`DOB_REG = 1`).

<svg viewBox="0 0 800 220" style="max-width:100%;height:auto;display:block;margin:12px auto;" xmlns="http://www.w3.org/2000/svg">
  <defs>
    <marker id="arr1" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="6" markerHeight="6" orient="auto-start-reverse">
      <path d="M 0 1 L 10 5 L 0 9 z" fill="#94a3b8"/>
    </marker>
    <marker id="arr1g" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="6" markerHeight="6" orient="auto-start-reverse">
      <path d="M 0 1 L 10 5 L 0 9 z" fill="#34d399"/>
    </marker>
    <marker id="arr1a" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="6" markerHeight="6" orient="auto-start-reverse">
      <path d="M 0 1 L 10 5 L 0 9 z" fill="#fbbf24"/>
    </marker>
  </defs>
  <rect x="2" y="2" width="796" height="216" rx="10" fill="#0f172a" stroke="#334155" stroke-width="1.5"/>
  <text x="20" y="26" fill="#7dd3fc" font-family="ui-sans-serif,system-ui,sans-serif" font-size="13" font-weight="700">1-FF (1-Stage) FWFT — Zero Bubbles with 1-Cycle BRAM</text>

  <!-- wr_ptr / rd_ptr -->
  <rect x="24" y="48" width="120" height="80" rx="6" fill="#1e293b" stroke="#64748b" stroke-width="1.5"/>
  <text x="84" y="72" text-anchor="middle" fill="#e2e8f0" font-family="ui-monospace,monospace" font-size="11" font-weight="700">wr_ptr / rd_ptr</text>
  <text x="84" y="92" text-anchor="middle" fill="#94a3b8" font-family="ui-monospace,monospace" font-size="9">inc rd_ptr on</text>
  <text x="84" y="106" text-anchor="middle" fill="#fbbf24" font-family="ui-monospace,monospace" font-size="9">ram_rd_en = '1'</text>

  <!-- mem BRAM -->
  <rect x="176" y="48" width="160" height="80" rx="6" fill="#064e3b" stroke="#10b981" stroke-width="1.5"/>
  <text x="256" y="74" text-anchor="middle" fill="#6ee7b7" font-family="ui-monospace,monospace" font-size="12" font-weight="700">mem (BRAM)</text>
  <text x="256" y="94" text-anchor="middle" fill="#cbd5e1" font-family="ui-monospace,monospace" font-size="10">empty_ram = (wr==rd)</text>
  <text x="256" y="112" text-anchor="middle" fill="#a7f3d0" font-family="ui-monospace,monospace" font-size="9">No reset on mem</text>

  <!-- Stage 1 ram_q + ram_valid -->
  <rect x="380" y="48" width="190" height="80" rx="6" fill="#172554" stroke="#38bdf8" stroke-width="1.5"/>
  <text x="475" y="70" text-anchor="middle" fill="#7dd3fc" font-family="ui-monospace,monospace" font-size="11" font-weight="700">Stage 1: ram_q (FF)</text>
  <line x1="392" y1="80" x2="558" y2="80" stroke="#334155" stroke-width="1"/>
  <text x="475" y="99" text-anchor="middle" fill="#fde68a" font-family="ui-monospace,monospace" font-size="10">ram_valid (1-bit FF)</text>
  <text x="475" y="116" text-anchor="middle" fill="#94a3b8" font-family="ui-monospace,monospace" font-size="9">srst → '0' | holds on stall</text>

  <!-- External outputs -->
  <rect x="618" y="48" width="156" height="80" rx="6" fill="#1e293b" stroke="#34d399" stroke-width="1.5"/>
  <text x="696" y="76" text-anchor="middle" fill="#6ee7b7" font-family="ui-monospace,monospace" font-size="11" font-weight="700">rd_data &lt;= ram_q</text>
  <text x="696" y="98" text-anchor="middle" fill="#fbbf24" font-family="ui-monospace,monospace" font-size="10">empty &lt;= not ram_valid</text>
  <text x="696" y="116" text-anchor="middle" fill="#94a3b8" font-family="ui-monospace,monospace" font-size="9">in: rd_en (pop)</text>

  <!-- Control equation bar -->
  <rect x="24" y="148" width="750" height="50" rx="6" fill="#451a03" stroke="#f59e0b" stroke-width="1.2"/>
  <text x="40" y="170" fill="#fde68a" font-family="ui-monospace,monospace" font-size="10" font-weight="700">ram_rd_en &lt;= (not empty_ram) and ((not ram_valid) or rd_en);</text>
  <text x="40" y="187" fill="#cbd5e1" font-family="ui-monospace,monospace" font-size="9">count = (wr_ptr - rd_ptr) + ram_valid   |   Note: rd_en feeds ram_rd_en (same-cycle control path)</text>

  <!-- Arrows -->
  <line x1="144" y1="88" x2="174" y2="88" stroke="#94a3b8" stroke-width="1.5" marker-end="url(#arr1)"/>
  <line x1="336" y1="88" x2="378" y2="88" stroke="#34d399" stroke-width="1.5" marker-end="url(#arr1g)"/>
  <line x1="570" y1="88" x2="616" y2="88" stroke="#34d399" stroke-width="1.5" marker-end="url(#arr1g)"/>
  <path d="M 256 148 L 256 130" fill="none" stroke="#fbbf24" stroke-width="1.5" marker-end="url(#arr1a)"/>
  <path d="M 475 148 L 475 130" fill="none" stroke="#fbbf24" stroke-width="1.5" marker-end="url(#arr1a)"/>
</svg>

### How 1-FF Works Cycle-by-Cycle (`mem` starts with `A, B, C`)

| Cycle | Consumer | `mem` | `empty_ram` | `ram_rd_en` | `ram_q` | `ram_valid` | `empty` | What happens on this rising edge |
|---|---|---|---|---|---|---|---|---|
| **0** | `rd_en = 0` | `[A, B, C]` | `0` | **`1`** (prefetch) | empty | `0` | `1` | `mem` → **`A`** into `ram_q`, `rd_ptr` becomes `1`, `ram_valid <= '1'` |
| **1** | **`rd_en = 0` (stall)** | `[B, C]` | `0` | **`0`** (hold!) | **`A`** | **`1`** | **`0`** | Nothing moves! `ram_rd_en = '0'` keeps **`A`** safe in `ram_q` |
| **2** | **`rd_en = 1` (pop `A`)** | `[B, C]` | `0` | **`1`** (refill) | **`A`** | **`1`** | **`0`** | Consumer takes **`A`**, **`B`** replaces it in `ram_q`, `rd_ptr` becomes `2` |
| **3** | **`rd_en = 1` (pop `B`)** | `[C]` | `0` | **`1`** (refill) | **`B`** | **`1`** | **`0`** | Consumer takes **`B`**, **`C`** replaces it in `ram_q`, `rd_ptr` becomes `3` |
| **4** | **`rd_en = 1` (pop `C`)** | `[ ]` | **`1`** | **`0`** (no refill) | **`C`** | **`1`** | **`0`** | Consumer takes **`C`**, nothing left in `mem`, `ram_valid <= '0'` |
| **5** | `rd_en = 0` | `[ ]` | `1` | `0` | stale | **`0`** | **`1`** | Done — FIFO is empty (`count = 0`) |

### Minimal 1-FF VHDL Pattern

```vhdl
-- Outputs & enable
full      <= full_ram;
empty     <= not ram_valid;
rd_data   <= ram_q;
ram_rd_en <= (not empty_ram) and ((not ram_valid) or rd_en);
-- count  = (wr_ptr - rd_ptr) + ram_valid

-- Data path (no reset on mem or ram_q for clean BRAM inference)
process_read_1ff: process(clk) begin
  if rising_edge(clk) then
    if srst = '1' then
      rd_ptr    <= (others => '0');
      ram_valid <= '0';
    else
      if ram_rd_en = '1' then
        rd_ptr    <= rd_ptr + 1;
        ram_q     <= mem(to_integer(rd_addr));
        ram_valid <= '1';
      elsif rd_en = '1' then           -- only reached when ram_rd_en = '0'
        ram_valid <= '0';
      end if;
    end if;
  end if;
end process;
```

- **When to pick 1-FF:** Simpler, 1-cycle wakeup from empty, zero bubbles on back-to-back reads, plenty fast at 100 MHz on UltraScale+.
- **When to pick 2-FF (below):** When you want a fast fabric FF (`s1_q`) isolating BRAM's slower $T_{\text{cko}}$ from downstream logic, or when using a 2-cycle BRAM (`DOB_REG = 1`).

---

## 4. 2-FF (2-Stage) FWFT Architecture (`sync_fifo.vhd`)

Adding a second register (`s1_q` + `out_valid`) simply **copies the exact same 1-FF rule twice and chains them together**:
- `ram_rd_en` is the `rd_en` for **`mem`** (BRAM → `ram_q`).
- `s1_rd_en` is the `rd_en` for **Stage 1** (`ram_q` → `s1_q`).
- `rd_en` is the `rd_en` for **Stage 2** (`s1_q` → consumer).

<svg viewBox="0 0 820 270" style="max-width:100%;height:auto;display:block;margin:12px auto;" xmlns="http://www.w3.org/2000/svg">
  <defs>
    <marker id="arr2" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="6" markerHeight="6" orient="auto-start-reverse">
      <path d="M 0 1 L 10 5 L 0 9 z" fill="#94a3b8"/>
    </marker>
    <marker id="arr2g" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="6" markerHeight="6" orient="auto-start-reverse">
      <path d="M 0 1 L 10 5 L 0 9 z" fill="#34d399"/>
    </marker>
    <marker id="arr2a" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="6" markerHeight="6" orient="auto-start-reverse">
      <path d="M 0 1 L 10 5 L 0 9 z" fill="#fbbf24"/>
    </marker>
  </defs>
  <rect x="2" y="2" width="816" height="266" rx="10" fill="#0f172a" stroke="#334155" stroke-width="1.5"/>
  <text x="20" y="26" fill="#d8b4fe" font-family="ui-sans-serif,system-ui,sans-serif" font-size="13" font-weight="700">2-FF (2-Stage) FWFT Pipeline — As Implemented in phase1/sync_fifo.vhd</text>

  <!-- Pointers -->
  <rect x="20" y="52" width="118" height="90" rx="6" fill="#1e293b" stroke="#64748b" stroke-width="1.5"/>
  <text x="79" y="76" text-anchor="middle" fill="#e2e8f0" font-family="ui-monospace,monospace" font-size="10" font-weight="700">wr_ptr / rd_ptr</text>
  <text x="79" y="96" text-anchor="middle" fill="#94a3b8" font-family="ui-monospace,monospace" font-size="9">ADDR_BITS+1 bits</text>
  <text x="79" y="114" text-anchor="middle" fill="#fbbf24" font-family="ui-monospace,monospace" font-size="9">rd_ptr++ on</text>
  <text x="79" y="128" text-anchor="middle" fill="#fbbf24" font-family="ui-monospace,monospace" font-size="9">ram_rd_en = '1'</text>

  <!-- mem BRAM -->
  <rect x="164" y="52" width="136" height="90" rx="6" fill="#064e3b" stroke="#10b981" stroke-width="1.5"/>
  <text x="232" y="78" text-anchor="middle" fill="#6ee7b7" font-family="ui-monospace,monospace" font-size="11" font-weight="700">mem (BRAM)</text>
  <text x="232" y="98" text-anchor="middle" fill="#cbd5e1" font-family="ui-monospace,monospace" font-size="9">empty_ram = (wr==rd)</text>
  <text x="232" y="114" text-anchor="middle" fill="#cbd5e1" font-family="ui-monospace,monospace" font-size="9">full_ram (lap MSB)</text>
  <text x="232" y="130" text-anchor="middle" fill="#a7f3d0" font-family="ui-monospace,monospace" font-size="8">No reset on mem</text>

  <!-- Stage 1 -->
  <rect x="330" y="52" width="150" height="90" rx="6" fill="#172554" stroke="#38bdf8" stroke-width="1.5"/>
  <text x="405" y="75" text-anchor="middle" fill="#7dd3fc" font-family="ui-monospace,monospace" font-size="11" font-weight="700">Stage 1: ram_q</text>
  <text x="405" y="91" text-anchor="middle" fill="#94a3b8" font-family="ui-monospace,monospace" font-size="8">BRAM reg (no reset)</text>
  <line x1="342" y1="100" x2="468" y2="100" stroke="#334155" stroke-width="1"/>
  <text x="405" y="118" text-anchor="middle" fill="#fde68a" font-family="ui-monospace,monospace" font-size="10">ram_valid (FF)</text>
  <text x="405" y="132" text-anchor="middle" fill="#94a3b8" font-family="ui-monospace,monospace" font-size="8">srst → '0'</text>

  <!-- Stage 2 -->
  <rect x="510" y="52" width="150" height="90" rx="6" fill="#3b0764" stroke="#a855f7" stroke-width="1.5"/>
  <text x="585" y="75" text-anchor="middle" fill="#d8b4fe" font-family="ui-monospace,monospace" font-size="11" font-weight="700">Stage 2: s1_q</text>
  <text x="585" y="91" text-anchor="middle" fill="#cbd5e1" font-family="ui-monospace,monospace" font-size="8">Fabric FF (no reset)</text>
  <line x1="522" y1="100" x2="648" y2="100" stroke="#581c87" stroke-width="1"/>
  <text x="585" y="118" text-anchor="middle" fill="#fde68a" font-family="ui-monospace,monospace" font-size="10">out_valid (FF)</text>
  <text x="585" y="132" text-anchor="middle" fill="#cbd5e1" font-family="ui-monospace,monospace" font-size="8">srst → '0'</text>

  <!-- Outputs -->
  <rect x="688" y="52" width="112" height="90" rx="6" fill="#1e293b" stroke="#34d399" stroke-width="1.5"/>
  <text x="744" y="78" text-anchor="middle" fill="#6ee7b7" font-family="ui-monospace,monospace" font-size="10" font-weight="700">rd_data</text>
  <text x="744" y="93" text-anchor="middle" fill="#94a3b8" font-family="ui-monospace,monospace" font-size="9">(&lt;= s1_q)</text>
  <text x="744" y="114" text-anchor="middle" fill="#fbbf24" font-family="ui-monospace,monospace" font-size="10" font-weight="700">empty</text>
  <text x="744" y="129" text-anchor="middle" fill="#94a3b8" font-family="ui-monospace,monospace" font-size="8">(&lt;= not out_valid)</text>

  <!-- Control equations box -->
  <rect x="20" y="164" width="780" height="84" rx="6" fill="#1e293b" stroke="#f59e0b" stroke-width="1.5"/>
  <text x="36" y="186" fill="#fde68a" font-family="ui-monospace,monospace" font-size="10" font-weight="700">Combinational Enable Chain (exact same rule copied twice):</text>
  <text x="36" y="206" fill="#e2e8f0" font-family="ui-monospace,monospace" font-size="10">s1_rd_en  &lt;= ram_valid       and ((not out_valid) or rd_en);     -- rd_en for Stage 1 (ram_q → s1_q)</text>
  <text x="36" y="223" fill="#e2e8f0" font-family="ui-monospace,monospace" font-size="10">ram_rd_en &lt;= (not empty_ram) and ((not ram_valid) or s1_rd_en);  -- rd_en for mem    (mem   → ram_q)</text>
  <text x="36" y="240" fill="#6ee7b7" font-family="ui-monospace,monospace" font-size="10">count     &lt;= (wr_ptr - rd_ptr) + ram_valid + out_valid           -- total unread words across all 3 slots</text>

  <!-- Data Arrows -->
  <line x1="138" y1="97" x2="162" y2="97" stroke="#94a3b8" stroke-width="1.5" marker-end="url(#arr2)"/>
  <line x1="300" y1="97" x2="328" y2="97" stroke="#34d399" stroke-width="1.5" marker-end="url(#arr2g)"/>
  <line x1="480" y1="97" x2="508" y2="97" stroke="#34d399" stroke-width="1.5" marker-end="url(#arr2g)"/>
  <line x1="660" y1="97" x2="686" y2="97" stroke="#34d399" stroke-width="1.5" marker-end="url(#arr2g)"/>

  <!-- Enable arrows upward -->
  <path d="M 232 164 L 232 144" fill="none" stroke="#fbbf24" stroke-width="1.5" marker-end="url(#arr2a)"/>
  <path d="M 405 164 L 405 144" fill="none" stroke="#fbbf24" stroke-width="1.5" marker-end="url(#arr2a)"/>
  <path d="M 585 164 L 585 144" fill="none" stroke="#fbbf24" stroke-width="1.5" marker-end="url(#arr2a)"/>
  <text x="200" y="158" fill="#fbbf24" font-family="ui-monospace,monospace" font-size="8">ram_rd_en</text>
  <text x="372" y="158" fill="#fbbf24" font-family="ui-monospace,monospace" font-size="8">ram_rd_en</text>
  <text x="556" y="158" fill="#fbbf24" font-family="ui-monospace,monospace" font-size="8">s1_rd_en</text>
</svg>

### Watch It Move (`mem` starts with `A, B, C`)

| Cycle | Consumer | `mem` | Stage 1 (`ram_q`) | Stage 2 (`s1_q`) | `empty` | What happens on this rising edge |
|---|---|---|---|---|---|---|
| **0** | `rd_en = 0` | `[A, B, C]` | empty (`v=0`) | empty (`v=0`) | `1` | `mem` → **`A`** into Stage 1 (`rd_ptr` becomes `1`) |
| **1** | `rd_en = 0` | `[B, C]` | **`A`** (`v=1`) | empty (`v=0`) | `1` | **`A`** → Stage 2 **AND** `mem` → **`B`** into Stage 1 (`rd_ptr` becomes `2`) |
| **2** | **`rd_en = 0` (stall)** | `[C]` | **`B`** (`v=1`) | **`A`** (`v=1`) | **`0`** | Nothing moves! Both stages **hold** (`A` and `B` stay safe) |
| **3** | **`rd_en = 1` (pop `A`)** | `[C]` | **`B`** (`v=1`) | **`A`** (`v=1`) | **`0`** | **Pipeline step:** Consumer takes **`A`**, **`B`** → Stage 2, **`C`** → Stage 1 |
| **4** | **`rd_en = 1` (pop `B`)** | `[ ]` | **`C`** (`v=1`) | **`B`** (`v=1`) | **`0`** | Consumer takes **`B`**, **`C`** → Stage 2 (Stage 1 becomes empty) |
| **5** | **`rd_en = 1` (pop `C`)** | `[ ]` | empty (`v=0`) | **`C`** (`v=1`) | **`0`** | Consumer takes **`C`** (Stage 2 becomes empty) |
| **6** | `rd_en = 0` | `[ ]` | empty (`v=0`) | empty (`v=0`) | **`1`** | Done — FIFO is empty (`count = 0`) |

---

## 5. Key Questions & Gotchas Answered

1. **Why is reading & writing `ram_q` on the same rising edge safe?**
   - Just like a shift register (`s1_q <= ram_q; ram_q <= mem(...)`): just before the edge, Stage 2 captures the **old** `ram_q`; just after the edge ($T_{\text{cko}}$), `ram_q` updates to the **new** word from `mem`. Zero race condition.
2. **What does `Fmax` mean, and how does 2-FF help?**
   - `Fmax` is the maximum clock frequency where the slowest flip-flop-to-flip-flop path still meets setup time ($T_{\text{clk}} \ge T_{\text{cko}} + T_{\text{logic}} + T_{\text{route}} + T_{\text{su}}$).
   - Adding `s1_q` splits the **data path**: BRAM's slower $T_{\text{cko}}$ only drives a short wire into the fabric FF `s1_q` (zero logic in between), and consumer logic starts fresh from fast fabric FF `s1_q`.
   - *Honest caveat:* With the simple combinational equations above, `rd_en` still feeds `s1_rd_en → ram_rd_en` combinationally, so only the **data path** is pipelined — not the `rd_en` control path.
3. **Why do `ram_valid` and `out_valid` use `if ... elsif` instead of flipping?**
   - Both start at `'0'` on reset.
   - **Word moved IN** → `'1'` *(even if a word also moved OUT on the same edge — the `if` branch wins!)*.
   - **Only moved OUT** (no refill) → `'0'`.
   - **Neither** (stall) → hold value (never clear when both enables are `'0'`).
4. **Why MUST `rd_ptr` increment on `ram_rd_en = '1'` (not `s1_rd_en`)?**
   - `rd_ptr` is the read address for **`mem`**. If you waited for `s1_rd_en`, `mem` would read the first word (`mem(0)`) twice!
   - The 0–2 words that already left `mem` are tracked by **`ram_valid`** and **`out_valid`**, so total unread words = `(wr_ptr - rd_ptr) + ram_valid + out_valid`.
5. **Why is `empty <= not out_valid` correct even though `count = 1` for 2 cycles on wakeup?**
   - `empty` answers: *"Is there a valid word sitting on `rd_data` (`s1_q`) **right now**?"*
   - While the first word travels `mem → ram_q → s1_q`, `empty` stays `'1'` for 2 cycles, then drops to `'0'` as soon as the word arrives. Standard Xilinx FWFT FIFOs behave the exact same way.

---

## 6. Reference VHDL Snippet (`phase1/sync_fifo.vhd`)

```vhdl
-- Outputs
full    <= full_ram;
empty   <= not out_valid;
rd_data <= s1_q;

-- Enable chain (same 1-FF rule copied twice)
s1_rd_en  <= ram_valid       and ((not out_valid) or rd_en);
ram_rd_en <= (not empty_ram) and ((not ram_valid) or s1_rd_en);

-- Total unread words = mem + Stage 1 + Stage 2
process_count: process(wr_ptr, rd_ptr, ram_valid, out_valid)
  variable total : unsigned(ADDR_BITS downto 0);
begin
  total := wr_ptr - rd_ptr;
  if ram_valid = '1' then total := total + 1; end if;
  if out_valid = '1' then total := total + 1; end if;
  count <= std_logic_vector(total);
end process;

-- Data path (no reset on mem, ram_q, or s1_q for clean BRAM inference)
process_read: process(clk) begin
  if rising_edge(clk) then
    if srst = '1' then
      rd_ptr <= (others => '0');
    else
      if ram_rd_en = '1' then
        rd_ptr <= rd_ptr + 1;
        ram_q  <= mem(to_integer(rd_addr));
      end if;
      if s1_rd_en = '1' then
        s1_q <= ram_q;
      end if;
    end if;
  end if;
end process;

-- Valid-bit tracking
process_fwft_out: process(clk) begin
  if rising_edge(clk) then
    if srst = '1' then
      ram_valid <= '0';
      out_valid <= '0';
    else
      if ram_rd_en = '1' then
        ram_valid <= '1';
      elsif s1_rd_en = '1' then       -- only reached when ram_rd_en = '0'
        ram_valid <= '0';
      end if;

      if s1_rd_en = '1' then
        out_valid <= '1';
      elsif rd_en = '1' then          -- only reached when s1_rd_en = '0'
        out_valid <= '0';
      end if;
    end if;
  end if;
end process;
```
