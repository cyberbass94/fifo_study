---
date: 2026-12-30
tags:
  - digital-design
  - fifo
  - fwft
  - bram
  - phase1
module: sync_fifo
status: reference
---

# Phase 1 Notes: Circular Buffer MSB & 2-Stage FWFT over BRAM

Reference: [[TODO_phase1]] (Chapter 1 — M1.1 `sync_fifo`)

---

## 1. Circular Buffer & Why We Need an Extra MSB

A FIFO of depth $D = 2^N$ uses a flat memory array indexed by $N$ address bits (`0` to `2^N - 1`). When a pointer reaches the top (`2^N - 1`) and increments, it wraps back around to `0` — forming a **circular buffer** (ring buffer).

### The Ambiguity Problem with $N$-Bit Pointers
Suppose `DEPTH = 8` ($N = 3$ address bits, `000` to `111`):
1. **At reset (Empty):** `wr_ptr = 000`, `rd_ptr = 000` $\rightarrow$ `wr_ptr == rd_ptr`.
2. **After 8 writes, 0 reads (Full):** `wr_ptr` wraps all the way around back to `000`, while `rd_ptr` is still `000` $\rightarrow$ `wr_ptr == rd_ptr`.

With only $N$ bits, **Empty and Full look identical** (`000 == 000`).

### The $(N+1)$-Bit Solution (Extra "Lap" MSB)
Make both pointers **$N+1$ bits wide** (`ptr(N downto 0)`):
- **Lower $N$ bits `ptr(N-1 downto 0)`:** Used to index the BRAM.
- **Extra MSB `ptr(N)`:** Tracks which *lap* around the ring buffer the pointer is on.

<svg viewBox="0 0 780 240" style="max-width:100%;height:auto;display:block;margin:12px auto;" xmlns="http://www.w3.org/2000/svg">
  <rect x="2" y="2" width="776" height="236" rx="10" fill="#0f172a" stroke="#334155" stroke-width="1.5"/>
  <text x="20" y="28" fill="#6ee7b7" font-family="ui-sans-serif,system-ui,sans-serif" font-size="13" font-weight="700">Circular Buffer Pointer Geometry (Example: DEPTH = 8, N = 3, Pointers = 4 bits [3:0])</text>

  <!-- Pointer bit layout -->
  <rect x="30" y="50" width="110" height="44" rx="6" fill="#451a03" stroke="#f59e0b" stroke-width="1.5"/>
  <text x="85" y="70" text-anchor="middle" fill="#fde68a" font-family="ui-monospace,monospace" font-size="12" font-weight="700">ptr[N]</text>
  <text x="85" y="86" text-anchor="middle" fill="#fcd34d" font-family="ui-monospace,monospace" font-size="9">Lap / Wrap Bit</text>

  <rect x="148" y="50" width="210" height="44" rx="6" fill="#172554" stroke="#3b82f6" stroke-width="1.5"/>
  <text x="253" y="70" text-anchor="middle" fill="#93c5fd" font-family="ui-monospace,monospace" font-size="12" font-weight="700">ptr[N-1 : 0]</text>
  <text x="253" y="86" text-anchor="middle" fill="#cbd5e1" font-family="ui-monospace,monospace" font-size="9">BRAM Address (0 .. DEPTH-1)</text>

  <!-- Empty box -->
  <rect x="30" y="118" width="330" height="96" rx="6" fill="#1e293b" stroke="#38bdf8" stroke-width="1.5"/>
  <text x="46" y="140" fill="#7dd3fc" font-family="ui-monospace,monospace" font-size="12" font-weight="700">EMPTY Condition</text>
  <text x="46" y="162" fill="#e2e8f0" font-family="ui-monospace,monospace" font-size="11">wr_ptr == rd_ptr  (all N+1 bits match)</text>
  <text x="46" y="182" fill="#94a3b8" font-family="ui-monospace,monospace" font-size="10">Example: wr = 0_010, rd = 0_010</text>
  <text x="46" y="198" fill="#94a3b8" font-family="ui-monospace,monospace" font-size="10">Both on lap 0, same address (count = 0)</text>

  <!-- Full box -->
  <rect x="390" y="118" width="360" height="96" rx="6" fill="#1e293b" stroke="#f43f5e" stroke-width="1.5"/>
  <text x="406" y="140" fill="#fda4af" font-family="ui-monospace,monospace" font-size="12" font-weight="700">FULL Condition</text>
  <text x="406" y="162" fill="#e2e8f0" font-family="ui-monospace,monospace" font-size="11">wr_ptr[N] /= rd_ptr[N] AND</text>
  <text x="406" y="178" fill="#e2e8f0" font-family="ui-monospace,monospace" font-size="11">wr_ptr[N-1:0] == rd_ptr[N-1:0]</text>
  <text x="406" y="198" fill="#94a3b8" font-family="ui-monospace,monospace" font-size="10">Example: wr = 1_010, rd = 0_010 (count = 8)</text>

  <!-- Count formula -->
  <rect x="390" y="50" width="360" height="44" rx="6" fill="#064e3b" stroke="#10b981" stroke-width="1.5"/>
  <text x="570" y="70" text-anchor="middle" fill="#6ee7b7" font-family="ui-monospace,monospace" font-size="11" font-weight="700">Occupancy: count = unsigned(wr_ptr) - unsigned(rd_ptr)</text>
  <text x="570" y="86" text-anchor="middle" fill="#a7f3d0" font-family="ui-monospace,monospace" font-size="9">Width: N+1 bits (represents 0 .. DEPTH inclusive)</text>
</svg>

> [!TIP] Why this matters for Chapter 2 (`async_fifo`)
> In a single-clock FIFO you *could* use a separate `count` register instead, but using `(N+1)`-bit pointers teaches the exact wrap-around math required when `wr_ptr` and `rd_ptr` cross clock domains as Gray code in Chapter 2.

---

## 2. Why BRAM + FWFT Needs a 2-Stage Output Pipeline (Option A)

### The Core Problem: BRAM Has 1-Cycle Read Latency
Unlike LUTRAM (which can read combinationally in 0 cycles), **Simple Dual-Port (SDP) Block RAM** (`RAMB18E2`/`RAMB36E2`) has a **synchronous read**:
- You present `rd_addr` before rising clock edge $T$.
- `ram_q` outputs the stored data **after** rising clock edge $T$ (available during cycle $T+1$).

If you want **FWFT (First-Word Fall-Through)** — meaning `rd_data` is *already valid* whenever `empty = '0'`, and `rd_en = '1'` pops it immediately — you have to hide that 1-cycle BRAM read latency from the downstream consumer.

### Why a Single Register Isn't Enough
If you only put a single register after BRAM and only read BRAM when `rd_en = '1'`:
- **Bubble problem:** When `rd_en` pops the current word, you wouldn't have the next word from BRAM until 1 cycle later, forcing a 1-cycle stall (`empty` or wait) between every read.
- **Stall problem:** If you prefetch speculatively into BRAM's output register while the consumer is *not* reading (`rd_en = '0'`), you must make sure the next BRAM read doesn't overwrite the word sitting in `ram_q`.

### Option A: The 2-Stage FWFT Prefetch Pipeline
The cleanest solution uses **two pipeline stages** in front of the consumer, where **Stage 1 is the BRAM's own registered output (`ram_q`)** and **Stage 2 is the FWFT output register (`out_data`)**:

<svg viewBox="0 0 800 260" style="max-width:100%;height:auto;display:block;margin:12px auto;" xmlns="http://www.w3.org/2000/svg">
  <defs>
    <marker id="arr-fwft" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="6" markerHeight="6" orient="auto-start-reverse">
      <path d="M 0 1 L 10 5 L 0 9 z" fill="#94a3b8"/>
    </marker>
    <marker id="arr-fwft-grn" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="6" markerHeight="6" orient="auto-start-reverse">
      <path d="M 0 1 L 10 5 L 0 9 z" fill="#34d399"/>
    </marker>
  </defs>
  <rect x="2" y="2" width="796" height="256" rx="10" fill="#0f172a" stroke="#334155" stroke-width="1.5"/>
  <text x="20" y="26" fill="#e2e8f0" font-family="ui-sans-serif,system-ui,sans-serif" font-size="13" font-weight="700">Option A: 2-Stage FWFT Prefetch Pipeline (Zero-Bubble Back-to-Back Reads)</text>

  <!-- BRAM Array -->
  <rect x="24" y="54" width="175" height="96" rx="6" fill="#064e3b" stroke="#10b981" stroke-width="1.5"/>
  <text x="111" y="78" text-anchor="middle" fill="#6ee7b7" font-family="ui-monospace,monospace" font-size="11" font-weight="700">SDP BRAM Array</text>
  <text x="111" y="98" text-anchor="middle" fill="#cbd5e1" font-family="ui-monospace,monospace" font-size="10">mem(0 .. DEPTH-1)</text>
  <text x="111" y="116" text-anchor="middle" fill="#a7f3d0" font-family="ui-monospace,monospace" font-size="9">wr_ptr vs rd_ptr</text>
  <text x="111" y="132" text-anchor="middle" fill="#94a3b8" font-family="ui-monospace,monospace" font-size="9">empty_ram = (wr == rd)</text>

  <!-- Stage 1: ram_q -->
  <rect x="245" y="54" width="190" height="96" rx="6" fill="#1e293b" stroke="#38bdf8" stroke-width="1.5"/>
  <text x="340" y="76" text-anchor="middle" fill="#7dd3fc" font-family="ui-monospace,monospace" font-size="11" font-weight="700">Stage 1: BRAM Reg</text>
  <text x="340" y="96" text-anchor="middle" fill="#e2e8f0" font-family="ui-monospace,monospace" font-size="10">ram_q + ram_valid</text>
  <text x="340" y="116" text-anchor="middle" fill="#94a3b8" font-family="ui-monospace,monospace" font-size="9">Loads on rd_en_ram='1'</text>
  <text x="340" y="132" text-anchor="middle" fill="#94a3b8" font-family="ui-monospace,monospace" font-size="9">Holds value if stalled</text>

  <!-- Stage 2: out_data -->
  <rect x="485" y="54" width="190" height="96" rx="6" fill="#1e293b" stroke="#a855f7" stroke-width="1.5"/>
  <text x="580" y="76" text-anchor="middle" fill="#d8b4fe" font-family="ui-monospace,monospace" font-size="11" font-weight="700">Stage 2: FWFT Out</text>
  <text x="580" y="96" text-anchor="middle" fill="#e2e8f0" font-family="ui-monospace,monospace" font-size="10">out_data + out_valid</text>
  <text x="580" y="116" text-anchor="middle" fill="#94a3b8" font-family="ui-monospace,monospace" font-size="9">Loads on will_consume_ram</text>
  <text x="580" y="132" text-anchor="middle" fill="#cbd5e1" font-family="ui-monospace,monospace" font-size="9">empty = NOT out_valid</text>

  <!-- Outputs -->
  <text x="735" y="88" text-anchor="middle" fill="#6ee7b7" font-family="ui-monospace,monospace" font-size="11" font-weight="700">rd_data</text>
  <text x="735" y="116" text-anchor="middle" fill="#fbbf24" font-family="ui-monospace,monospace" font-size="11" font-weight="700">empty</text>

  <!-- Arrows -->
  <line x1="199" y1="102" x2="243" y2="102" stroke="#94a3b8" stroke-width="1.5" marker-end="url(#arr-fwft)"/>
  <line x1="435" y1="102" x2="483" y2="102" stroke="#34d399" stroke-width="1.5" marker-end="url(#arr-fwft-grn)"/>
  <line x1="675" y1="84" x2="703" y2="84" stroke="#34d399" stroke-width="1.5" marker-end="url(#arr-fwft-grn)"/>
  <line x1="675" y1="112" x2="703" y2="112" stroke="#94a3b8" stroke-width="1.5" marker-end="url(#arr-fwft)"/>

  <!-- Control equations box -->
  <rect x="24" y="170" width="752" height="70" rx="6" fill="#172554" stroke="#3b82f6" stroke-width="1.5"/>
  <text x="40" y="192" fill="#93c5fd" font-family="ui-monospace,monospace" font-size="11" font-weight="700">Handshake Equations (Purely Combinational Control):</text>
  <text x="40" y="212" fill="#e2e8f0" font-family="ui-monospace,monospace" font-size="10">will_consume_ram &lt;= ram_valid and ((not out_valid) or rd_en);   -- Stage 2 can accept Stage 1</text>
  <text x="40" y="229" fill="#e2e8f0" font-family="ui-monospace,monospace" font-size="10">rd_en_ram        &lt;= (not empty_ram) and ((not ram_valid) or will_consume_ram); -- Stage 1 can pull from BRAM</text>
</svg>

---

## 3. Step-by-Step Walkthrough of the 2-Stage Pipeline

The key insight is **autonomous prefetching**: Stage 1 and Stage 2 pull words forward automatically whenever there is space ahead of them, independent of whether `rd_en` is asserted yet.

### The Two Control Signals
1. **`will_consume_ram`** — *"Can Stage 2 (`out_data`) accept a word from Stage 1 (`ram_q`) on this clock edge?"*
   - Yes if Stage 1 actually has a word (`ram_valid = '1'`), **AND** either Stage 2 is currently empty (`out_valid = '0'`) or the consumer is popping Stage 2 right now (`rd_en = '1'`).
2. **`rd_en_ram`** — *"Should BRAM read the next word into Stage 1 (`ram_q`) and increment `rd_ptr` on this clock edge?"*
   - Yes if BRAM has at least one unread word (`empty_ram = '0'`), **AND** either Stage 1 is currently empty (`ram_valid = '0'`) or Stage 1 is being handed off to Stage 2 on this exact clock edge (`will_consume_ram = '1'`).

### Cycle-by-Cycle Example (Write `A, B, C`, Pause, Then Read)

| Cycle | Action | `empty_ram` | `rd_en_ram` | Stage 1 (`ram_q`, `ram_valid`) | `will_consume_ram` | Stage 2 (`rd_data`, `out_valid`) | `empty` |
|---|---|---|---|---|---|---|---|
| **0** | Reset | `1` | `0` | `-, 0` | `0` | `-, 0` | `1` |
| **1** | `wr_en=1` (`A`) | `1` | `0` | `-, 0` | `0` | `-, 0` | `1` |
| **2** | `wr_en=1` (`B`) | `0` | `1` (reads `A`) | `-, 0` | `0` | `-, 0` | `1` |
| **3** | `wr_en=1` (`C`) | `0` | `1` (reads `B`) | **`A`, `1`** | `1` | `-, 0` | `1` |
| **4** | `rd_en=0` (idle) | `0` | `0` (**stalled!**) | **`B`, `1`** | `0` | **`A`, `1`** | **`0`** |
| **5** | `rd_en=1` (pop `A`) | `0` | `1` (reads `C`) | **`B`, `1`** | `1` | **`A`, `1`** | **`0`** |
| **6** | `rd_en=1` (pop `B`) | `1` | `0` | **`C`, `1`** | `1` | **`B`, `1`** | **`0`** |
| **7** | `rd_en=1` (pop `C`) | `1` | `0` | `-, 0` | `0` | **`C`, `1`** | **`0`** |
| **8** | Done | `1` | `0` | `-, 0` | `0` | `-, 0` | **`1`** |

### Why This Works So Well
- **Zero bubbles:** In cycles 5, 6, and 7, `rd_en = '1'` pops `A`, `B`, `C` on consecutive clock cycles with zero wait states.
- **Safe stalls:** In cycle 4, `rd_en = '0'`. Stage 2 holds `A`, Stage 1 holds `B` (because `rd_en_ram = '0'` disables BRAM read), and `C` stays safely in BRAM.
- **True BRAM inference:** The BRAM array `mem` has **no reset**, 1 synchronous write port, and 1 synchronous read port with clock-enable `rd_en_ram` — matching `RAMB18E2`/`RAMB36E2` hardware directly.

> [!NOTE] Note on `full` and `count`
> - **Conservative `full`:** Using `wr_ptr` vs `rd_ptr` directly for `full` means the BRAM never overflows, and the 2-stage output acts as a small prefetch buffer.
> - **Exact `count`:** Total words visible inside the FIFO = `(wr_ptr - rd_ptr) + ram_valid + out_valid` (or just `wr_ptr - rd_ptr` if `count` tracks BRAM occupancy; keep `count` consistent with your testbench reference model!).
