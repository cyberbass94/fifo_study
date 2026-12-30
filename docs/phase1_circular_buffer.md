---
date: 2026-12-30
tags:
  - digital-design
  - fifo
  - circular-buffer
  - phase1
module: sync_fifo
status: reference
---

# Phase 1 Notes: Circular Buffer & Extra-MSB Address Handling

Reference: [[TODO_phase1]] (Chapter 1 — M1.1 `sync_fifo`) | Companion: [[phase1_fwft]]

---

## 1. Why Hardware FIFOs Use Circular Buffers

In software, a naive queue might shift every element down by one slot on a pop. In FPGA hardware, shifting $1024$ words in one clock cycle would require massive muxes and routing.

Instead, hardware keeps the data **stationary** in Block RAM (`0 .. DEPTH-1`) and moves two pointers:
- **`wr_ptr`**: where the next incoming word will be written.
- **`rd_ptr`**: where the next outgoing word will be read.

When either pointer reaches the last address (`DEPTH - 1`) and increments, it **wraps back to `0`**, turning a flat RAM into a **ring (circular buffer)**.

---

## 2. The Wrap-Around Ambiguity (`N`-Bit Pointers)

Assume `DEPTH = 8` ($N = 3$ address bits, `000` through `111`). If `wr_ptr` and `rd_ptr` are only **3 bits** wide:
1. **Empty:** At reset, `wr_ptr = 000` and `rd_ptr = 000`. They are equal (`wr_ptr == rd_ptr`).
2. **Full:** Write 8 words without reading. `wr_ptr` steps `000 → 001 → ... → 111 → 000` (wraps around). Now `wr_ptr = 000` and `rd_ptr = 000`. They are **still equal** (`wr_ptr == rd_ptr`)!

With only $N$ bits, **Empty and Full are indistinguishable**.

---

## 3. The Extra-MSB ("Lap Bit") Fix (`N+1` Bits)

Make both pointers **$N+1$ bits wide** (`ADDR_BITS downto 0`):
- **Lower $N$ bits `ptr(N-1 downto 0)`** $\rightarrow$ physical BRAM address (`0 .. DEPTH-1`).
- **Top bit `ptr(N)` (MSB)** $\rightarrow$ **lap bit** (toggles every time the pointer wraps past `DEPTH - 1` back to `0`).

<svg viewBox="0 0 800 310" style="max-width:100%;height:auto;display:block;margin:12px auto;" xmlns="http://www.w3.org/2000/svg">
  <defs>
    <marker id="arr-cb" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="6" markerHeight="6" orient="auto-start-reverse">
      <path d="M 0 1 L 10 5 L 0 9 z" fill="#94a3b8"/>
    </marker>
  </defs>
  <rect x="2" y="2" width="796" height="306" rx="10" fill="#0f172a" stroke="#334155" stroke-width="1.5"/>
  <text x="20" y="28" fill="#6ee7b7" font-family="ui-sans-serif,system-ui,sans-serif" font-size="13" font-weight="700">Circular Buffer Ring (DEPTH = 8, N = 3 addr bits, 4-bit pointers [3:0])</text>

  <!-- Ring circle -->
  <circle cx="195" cy="172" r="92" fill="none" stroke="#334155" stroke-width="2" stroke-dasharray="5 4"/>
  <text x="195" y="168" text-anchor="middle" fill="#cbd5e1" font-family="ui-monospace,monospace" font-size="11" font-weight="700">BRAM Ring</text>
  <text x="195" y="184" text-anchor="middle" fill="#94a3b8" font-family="ui-monospace,monospace" font-size="9">addr = ptr[2:0]</text>

  <!-- 8 slots around the ring -->
  <rect x="171" y="58" width="48" height="24" rx="4" fill="#1e293b" stroke="#38bdf8" stroke-width="1.5"/>
  <text x="195" y="74" text-anchor="middle" fill="#7dd3fc" font-family="ui-monospace,monospace" font-size="10" font-weight="700">0 (000)</text>

  <rect x="246" y="88" width="48" height="24" rx="4" fill="#1e293b" stroke="#64748b" stroke-width="1.2"/>
  <text x="270" y="104" text-anchor="middle" fill="#e2e8f0" font-family="ui-monospace,monospace" font-size="10">1 (001)</text>

  <rect x="276" y="160" width="48" height="24" rx="4" fill="#1e293b" stroke="#f59e0b" stroke-width="1.5"/>
  <text x="300" y="176" text-anchor="middle" fill="#fde68a" font-family="ui-monospace,monospace" font-size="10" font-weight="700">2 (010)</text>

  <rect x="246" y="232" width="48" height="24" rx="4" fill="#1e293b" stroke="#64748b" stroke-width="1.2"/>
  <text x="270" y="248" text-anchor="middle" fill="#e2e8f0" font-family="ui-monospace,monospace" font-size="10">3 (011)</text>

  <rect x="171" y="262" width="48" height="24" rx="4" fill="#1e293b" stroke="#64748b" stroke-width="1.2"/>
  <text x="195" y="278" text-anchor="middle" fill="#e2e8f0" font-family="ui-monospace,monospace" font-size="10">4 (100)</text>

  <rect x="96" y="232" width="48" height="24" rx="4" fill="#1e293b" stroke="#64748b" stroke-width="1.2"/>
  <text x="120" y="248" text-anchor="middle" fill="#e2e8f0" font-family="ui-monospace,monospace" font-size="10">5 (101)</text>

  <rect x="66" y="160" width="48" height="24" rx="4" fill="#1e293b" stroke="#64748b" stroke-width="1.2"/>
  <text x="90" y="176" text-anchor="middle" fill="#e2e8f0" font-family="ui-monospace,monospace" font-size="10">6 (110)</text>

  <rect x="96" y="88" width="48" height="24" rx="4" fill="#1e293b" stroke="#64748b" stroke-width="1.2"/>
  <text x="120" y="104" text-anchor="middle" fill="#e2e8f0" font-family="ui-monospace,monospace" font-size="10">7 (111)</text>

  <!-- Lap wrap callout -->
  <text x="92" y="68" text-anchor="middle" fill="#fbbf24" font-family="ui-monospace,monospace" font-size="9">7 → 0 toggles MSB!</text>

  <!-- Right-side comparison cards -->
  <rect x="370" y="56" width="404" height="72" rx="6" fill="#1e293b" stroke="#38bdf8" stroke-width="1.5"/>
  <text x="386" y="78" fill="#7dd3fc" font-family="ui-monospace,monospace" font-size="11" font-weight="700">Case 1: EMPTY (e.g. both at slot 2, same lap)</text>
  <text x="386" y="98" fill="#e2e8f0" font-family="ui-monospace,monospace" font-size="10">wr_ptr = 0_010  |  rd_ptr = 0_010</text>
  <text x="386" y="115" fill="#94a3b8" font-family="ui-monospace,monospace" font-size="10">wr_ptr == rd_ptr  →  empty = '1', count = 0</text>

  <rect x="370" y="140" width="404" height="72" rx="6" fill="#1e293b" stroke="#f43f5e" stroke-width="1.5"/>
  <text x="386" y="162" fill="#fda4af" font-family="ui-monospace,monospace" font-size="11" font-weight="700">Case 2: FULL (wr_ptr lapped rd_ptr by 1 full ring)</text>
  <text x="386" y="182" fill="#e2e8f0" font-family="ui-monospace,monospace" font-size="10">wr_ptr = 1_010  |  rd_ptr = 0_010</text>
  <text x="386" y="199" fill="#94a3b8" font-family="ui-monospace,monospace" font-size="10">MSBs differ (1 /= 0) &amp; addr matches (010 == 010) → full = '1'</text>

  <rect x="370" y="224" width="404" height="66" rx="6" fill="#064e3b" stroke="#10b981" stroke-width="1.5"/>
  <text x="386" y="246" fill="#6ee7b7" font-family="ui-monospace,monospace" font-size="11" font-weight="700">Case 3: Occupancy via Unsigned Subtraction</text>
  <text x="386" y="266" fill="#e2e8f0" font-family="ui-monospace,monospace" font-size="10">count = unsigned(wr_ptr) - unsigned(rd_ptr)</text>
  <text x="386" y="281" fill="#a7f3d0" font-family="ui-monospace,monospace" font-size="9">Works automatically even when wr_ptr wraps past 1_111 → 0_000!</text>
</svg>

---

## 4. Exact VHDL Pointer & Flag Expressions

Assuming `ADDR_BITS := clog2(DEPTH)` and `wr_ptr, rd_ptr : unsigned(ADDR_BITS downto 0)`:

```vhdl
-- 1. Physical BRAM addresses (lower N bits only)
wr_addr <= wr_ptr(ADDR_BITS - 1 downto 0);
rd_addr <= rd_ptr(ADDR_BITS - 1 downto 0);

-- 2. Empty: all N+1 bits match
empty_ram <= '1' when wr_ptr = rd_ptr else '0';

-- 3. Full: MSB differs, lower N bits match
full <= '1' when (wr_ptr(ADDR_BITS) /= rd_ptr(ADDR_BITS)) and
                 (wr_ptr(ADDR_BITS - 1 downto 0) = rd_ptr(ADDR_BITS - 1 downto 0))
            else '0';

-- 4. Pointer increments (natural unsigned wrap-around)
-- On write (wr_en = '1' and full = '0'):
wr_ptr <= wr_ptr + 1;
-- On read:
rd_ptr <= rd_ptr + 1;

-- 5. Occupancy count (N+1 bits wide, 0 .. DEPTH)
ram_count <= wr_ptr - rd_ptr;
```

---

## 5. Why `wr_ptr - rd_ptr` Works Across Wrap-Around

Because `wr_ptr` and `rd_ptr` are $(N+1)$-bit `unsigned` numbers in modulo-$2^{N+1}$ arithmetic:
- Suppose `DEPTH = 8` (modulo $16$ arithmetic, 4-bit unsigned).
- `rd_ptr = 1_101` (13), and `wr_ptr` writes 4 words past it, wrapping `1_101 → 1_110 → 1_111 → 0_000 → 0_001` (1).
- Unsigned 4-bit subtraction: `0001 - 1101 = 0100` (**4**).
- No special wrap-around `if/else` is ever needed!

---

## 6. Why Power-of-2 `DEPTH` Is Required Here

1. **Zero-cost wrap-around:** An unsigned `(N+1)`-bit counter naturally wraps at $2^{N+1}$, and its lower $N$ bits naturally wrap at $2^N = \text{DEPTH}$ without any comparator.
2. **Gray-code compatibility (Chapter 2):** In `async_fifo`, converting `wr_ptr` and `rd_ptr` to Gray code only maintains the **single-bit-change property** across the `DEPTH-1 → 0` wrap boundary when `DEPTH` is a power of 2.
