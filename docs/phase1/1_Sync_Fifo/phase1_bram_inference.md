---
date: 2027-01-01
tags:
  - digital-design
  - bram
  - lutram
  - vivado
  - kr260
  - phase1
module: sync_fifo
status: reference
---

# Chapter: Inferring Block RAM vs. LUTRAM in Vivado (KR260)

Reference: [[TODO_phase1]] (Chapter 1 Guardrails) | Companions: [[phase1_fwft]], [[phase1_circular_buffer]], [[phase1_testbench_guide]] | Code: `phase1/sync_fifo.vhd`

---

## 1. The Big Picture: How Vivado Turns Your VHDL Array into Silicon

When you declare a memory array (`signal mem : mem_t;`) in VHDL, you do **not** have to instantiate Xilinx-specific primitives (`RAMB18E2` / `RAMB36E2`). Instead, Vivado reads your code and **infers** the best physical memory hardware on the Kria KR260 (XCK26 UltraScale+):

- **Block RAM (`RAMB18E2` / `RAMB36E2`):** Dedicated 18 Kb / 36 Kb SRAM tiles. Best for medium-to-large FIFOs (zero LUTs used for storage).
- **LUTRAM (Distributed RAM, `RAM32M` / `RAM64M`):** Built out of regular logic LUTs. Good for tiny single-clock buffers, *dangerous* across clock domains.
- **Flip-Flops (`FDRE`):** Individual 1-bit registers. Huge area if used accidentally for an array.

> [!NOTE] Inline Array vs. Separate Component
> Putting `mem` in its own `.vhd` file does **not** help Vivado infer BRAM. Vivado analyzes the **access pattern** and **memory size** — an inline `mem` inside `sync_fifo.vhd` and a separate `sdp_ram.vhd` module synthesize to the exact same hardware.

<svg viewBox="0 0 800 280" style="max-width:100%;height:auto;display:block;margin:12px auto;" xmlns="http://www.w3.org/2000/svg">
  <defs>
    <marker id="arr-bram" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="6" markerHeight="6" orient="auto-start-reverse">
      <path d="M 0 1 L 10 5 L 0 9 z" fill="#94a3b8"/>
    </marker>
  </defs>
  <rect x="2" y="2" width="796" height="276" rx="10" fill="#0f172a" stroke="#334155" stroke-width="1.5"/>
  <text x="20" y="28" fill="#6ee7b7" font-family="ui-sans-serif,system-ui,sans-serif" font-size="13" font-weight="700">Vivado Memory Inference Decision Tree (UltraScale+ / KR260)</text>

  <rect x="24" y="52" width="210" height="68" rx="6" fill="#1e293b" stroke="#38bdf8" stroke-width="1.5"/>
  <text x="129" y="74" text-anchor="middle" fill="#7dd3fc" font-family="ui-monospace,monospace" font-size="11" font-weight="700">1. Is mem reset on srst?</text>
  <text x="129" y="94" text-anchor="middle" fill="#cbd5e1" font-family="ui-monospace,monospace" font-size="9">mem &lt;= (others =&gt; '0')?</text>
  <text x="129" y="110" text-anchor="middle" fill="#94a3b8" font-family="ui-monospace,monospace" font-size="9">BRAM has NO bulk reset pin</text>

  <rect x="24" y="160" width="210" height="58" rx="6" fill="#4c0519" stroke="#f43f5e" stroke-width="1.5"/>
  <text x="129" y="182" text-anchor="middle" fill="#fda4af" font-family="ui-monospace,monospace" font-size="11" font-weight="700">Flip-Flops (FDRE)</text>
  <text x="129" y="200" text-anchor="middle" fill="#fecdd3" font-family="ui-monospace,monospace" font-size="9">Huge area! Never reset mem</text>
  <line x1="129" y1="120" x2="129" y2="158" stroke="#94a3b8" stroke-width="1.5" marker-end="url(#arr-bram)"/>
  <text x="142" y="144" fill="#fda4af" font-family="ui-monospace,monospace" font-size="9" font-weight="700">YES</text>

  <rect x="285" y="52" width="220" height="68" rx="6" fill="#1e293b" stroke="#38bdf8" stroke-width="1.5"/>
  <text x="395" y="74" text-anchor="middle" fill="#7dd3fc" font-family="ui-monospace,monospace" font-size="11" font-weight="700">2. Is read synchronous?</text>
  <text x="395" y="94" text-anchor="middle" fill="#cbd5e1" font-family="ui-monospace,monospace" font-size="9">ram_q &lt;= mem(rd_addr)</text>
  <text x="395" y="110" text-anchor="middle" fill="#94a3b8" font-family="ui-monospace,monospace" font-size="9">inside rising_edge(clk)?</text>
  <line x1="234" y1="86" x2="283" y2="86" stroke="#94a3b8" stroke-width="1.5" marker-end="url(#arr-bram)"/>
  <text x="256" y="78" fill="#6ee7b7" font-family="ui-monospace,monospace" font-size="9" font-weight="700">NO</text>

  <rect x="285" y="160" width="220" height="58" rx="6" fill="#451a03" stroke="#f59e0b" stroke-width="1.5"/>
  <text x="395" y="182" text-anchor="middle" fill="#fde68a" font-family="ui-monospace,monospace" font-size="11" font-weight="700">LUTRAM (Distributed)</text>
  <text x="395" y="200" text-anchor="middle" fill="#fcd34d" font-family="ui-monospace,monospace" font-size="9">Async read forces LUTs (RAM32M)</text>
  <line x1="395" y1="120" x2="395" y2="158" stroke="#94a3b8" stroke-width="1.5" marker-end="url(#arr-bram)"/>
  <text x="408" y="144" fill="#fbbf24" font-family="ui-monospace,monospace" font-size="9" font-weight="700">NO</text>

  <rect x="555" y="52" width="220" height="68" rx="6" fill="#1e293b" stroke="#38bdf8" stroke-width="1.5"/>
  <text x="665" y="74" text-anchor="middle" fill="#7dd3fc" font-family="ui-monospace,monospace" font-size="11" font-weight="700">3. Size ≥ threshold OR</text>
  <text x="665" y="92" text-anchor="middle" fill="#7dd3fc" font-family="ui-monospace,monospace" font-size="11" font-weight="700">ram_style = "block"?</text>
  <text x="665" y="110" text-anchor="middle" fill="#94a3b8" font-family="ui-monospace,monospace" font-size="9">e.g. 8x8 (64b) vs 1024x32 (32Kb)</text>
  <line x1="505" y1="86" x2="553" y2="86" stroke="#94a3b8" stroke-width="1.5" marker-end="url(#arr-bram)"/>
  <text x="526" y="78" fill="#6ee7b7" font-family="ui-monospace,monospace" font-size="9" font-weight="700">YES</text>

  <rect x="555" y="160" width="220" height="58" rx="6" fill="#064e3b" stroke="#10b981" stroke-width="1.5"/>
  <text x="665" y="182" text-anchor="middle" fill="#6ee7b7" font-family="ui-monospace,monospace" font-size="11" font-weight="700">Block RAM (RAMB18/36E2)</text>
  <text x="665" y="200" text-anchor="middle" fill="#a7f3d0" font-family="ui-monospace,monospace" font-size="9">Zero LUTs for storage!</text>
  <line x1="665" y1="120" x2="665" y2="158" stroke="#94a3b8" stroke-width="1.5" marker-end="url(#arr-bram)"/>
  <text x="678" y="144" fill="#6ee7b7" font-family="ui-monospace,monospace" font-size="9" font-weight="700">YES</text>

  <rect x="24" y="232" width="751" height="32" rx="6" fill="#172554" stroke="#3b82f6" stroke-width="1.2"/>
  <text x="400" y="252" text-anchor="middle" fill="#e2e8f0" font-family="ui-monospace,monospace" font-size="10">If Step 3 is NO (e.g. small DEPTH=8 without ram_style="block"), Vivado auto-picks LUTRAM to save BRAMs.</text>
</svg>

---

## 2. Step-by-Step Rules (With Bad vs. Good VHDL Snippets)

### Rule 1 — Declare a Clean 1D Array of `std_logic_vector`
Keep the storage type simple so Vivado recognizes it immediately as a memory matrix.

```vhdl
type mem_t is array (0 to DEPTH - 1) of std_logic_vector(DATA_WIDTH - 1 downto 0);
signal mem : mem_t;
```

### Rule 2 — NEVER Reset `mem` (The #1 BRAM Killer)
A physical Block RAM has **no bulk-clear pin** — it can only write one address per clock edge. If you try to wipe all `DEPTH` entries on a single `srst = '1'` cycle, Vivado has no choice except to build the entire array out of individual flip-flops (`FDRE`).

> **Bad (forces Flip-Flops):**
> ```vhdl
> if srst = '1' then
>   wr_ptr <= (others => '0');
>   mem    <= (others => (others => '0'));  -- KILLS BRAM inference!
> end if;
> ```
>
> **Good (clean BRAM inference — from `sync_fifo.vhd`):**
> ```vhdl
> if srst = '1' then
>   wr_ptr    <= (others => '0');
>   rd_ptr    <= (others => '0');
>   ram_valid <= '0';
>   out_valid <= '0';
> end if;
> -- mem, ram_q, and s1_q are NOT reset. Stale bytes are invisible once
> -- pointers and valid flags are 0, and get overwritten before being read.
> ```

### Rule 3 — Use Synchronous Write AND Synchronous Read (SDP Pattern)
A FIFO only ever writes on one port and reads on the other — matching a **Simple Dual-Port (SDP)** BRAM directly.

> **Bad (asynchronous read forces LUTRAM):**
> ```vhdl
> ram_q <= mem(to_integer(rd_addr));  -- Outside rising_edge(clk)!
> ```
>
> **Good (1-cycle synchronous read & write — from `sync_fifo.vhd`):**
> ```vhdl
> process_write : process(clk) begin
>   if rising_edge(clk) then
>     if srst = '1' then
>       wr_ptr <= (others => '0');
>     elsif (wr_en = '1' and full_ram = '0') then
>       wr_ptr <= wr_ptr + 1;
>       mem(to_integer(wr_addr)) <= wr_data;
>     end if;
>   end if;
> end process;
>
> process_read : process(clk) begin
>   if rising_edge(clk) then
>     if srst = '1' then
>       rd_ptr <= (others => '0');
>     else
>       if (ram_rd_en = '1') then
>         rd_ptr <= rd_ptr + 1;
>         ram_q  <= mem(to_integer(rd_addr));  -- packed into BRAM output reg!
>       end if;
>       if (s1_rd_en = '1') then
>         s1_q <= ram_q;                       -- fast fabric FF (Stage 2)
>       end if;
>     end if;
>   end if;
> end process;
> ```

### Rule 4 — Control BRAM vs. LUTRAM with Size or `ram_style`
At `DEPTH = 8, DATA_WIDTH = 8` (64 bits), Vivado normally chooses **LUTRAM** because spending an 18,432-bit `RAMB18E2` on 64 bits would waste 99.6% of the block.
- **For Chapter 2 (`async_fifo`) or large FIFOs:** Force BRAM explicitly so you never get an accidental LUTRAM async read across clock domains:
  ```vhdl
  attribute ram_style : string;
  attribute ram_style of mem : signal is "block";
  ```
- **Or test synthesis at BRAM scale** (e.g., `DEPTH = 1024, DATA_WIDTH = 32` = 32 Kb → 1 × `RAMB36E2`).

---

## 3. GHDL vs. Vivado: What Each Tool Actually Does

| Tool | What it does with `mem` | What it proves |
|---|---|---|
| **GHDL** | Treats `mem` as a plain array in CPU RAM (no BRAM/LUTRAM choice, 0 ns wire delay). | **Clock-cycle logic** matches a 1-cycle synchronous BRAM. |
| **Vivado Synthesis** | Reads access pattern + size + `ram_style`, maps `mem` to `RAMB18E2`/`RAMB36E2`, `RAM32M`, or `FDRE`. | **Hardware resource type** (`Block RAM Tile` > 0, `LUT as Memory` = 0). |
| **Vivado STA** | Measures real silicon $T_{\text{cko}}$ + routing delays at worst-case PVT corners. | **Timing closure** (`WNS ≥ 0`, `WHS ≥ 0` at 100 MHz / 10 ns). |

---

## 4. Key Q&A / Gotchas

1. **Why does BRAM `ram_q` sometimes lower `Fmax`?**
   `ram_q` sits inside a dedicated BRAM column on the die, so its clock-to-out ($T_{\text{cko}}$) and routing delay are slightly longer than a normal fabric FF. Adding a fabric register (`s1_q`) after `ram_q` pipelines that data path cleanly (see [[phase1_fwft]]).
2. **Do I need to add `after 600 ps` in RTL to simulate BRAM delay in GHDL?**
   **No.** Vivado ignores `after`, and guessed delays in GHDL don't check setup/hold timing. Let **GHDL** check clock cycles and **Vivado STA** check real silicon nanoseconds.
3. **Why is LUTRAM dangerous in `async_fifo` (Chapter 2)?**
   Because distributed LUTRAM can synthesize with an asynchronous combinational read path, creating an unconstrained `wr_clk → rd_clk` timing arc across every `rd_data` bit. Always force `ram_style = "block"` and verify **0 LUTRAM** in post-impl utilization.

---

## 5. Checklist Before Signing Off BRAM Inference in Vivado

- [ ] `mem` has **no** reset branch (`srst` only resets pointers and valid bits).
- [ ] Write and read are both inside `if rising_edge(clk)` (1 write port, 1 read port).
- [ ] `ram_q` is **not** reset (so it can pack into BRAM's internal output register).
- [ ] For `async_fifo` or small-depth BRAM tests: `attribute ram_style of mem : signal is "block";` is added.
- [ ] Checked Vivado **Utilization Report**: `Block RAM Tile` > 0 and `LUT as Memory` = 0.
- [ ] Checked Vivado **Timing Summary**: `WNS ≥ 0` and `WHS ≥ 0`.
