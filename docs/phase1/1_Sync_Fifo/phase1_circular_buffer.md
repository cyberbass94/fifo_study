---
date: 2027-01-01
tags:
  - digital-design
  - fifo
  - circular-buffer
  - phase1
module: sync_fifo
status: reference
---

# Chapter: Circular Buffers & Extra-MSB Pointer Math

Reference: [[TODO_phase1]] (Chapter 1 — M1.1 `sync_fifo`) | Companions: [[phase1_fwft]], [[phase1_bram_inference]] | Code: `phase1/sync_fifo.vhd`

---

## 1. The Big Picture: Why Hardware FIFOs Never Shift Data

In software, a naive queue might pop the front element and shift every remaining item down by 1 slot. On an FPGA, shifting 1,024 words in a single clock cycle would require massive muxes and routing.

Instead, hardware keeps every stored word **completely stationary** inside Block RAM (`0 .. DEPTH - 1`) and moves just **two pointers**:
- **`wr_ptr`**: where the next incoming word will be written.
- **`rd_ptr`**: where the next outgoing word will be read.

When either pointer reaches `DEPTH - 1` and increments, it **wraps back to `0`**, turning a flat RAM array into a **ring (circular buffer)**.

<svg viewBox="0 0 800 310" style="max-width:100%;height:auto;display:block;margin:12px auto;" xmlns="http://www.w3.org/2000/svg">
  <defs>
    <marker id="arr-cb" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="6" markerHeight="6" orient="auto-start-reverse">
      <path d="M 0 1 L 10 5 L 0 9 z" fill="#94a3b8"/>
    </marker>
  </defs>
  <rect x="2" y="2" width="796" height="306" rx="10" fill="#0f172a" stroke="#334155" stroke-width="1.5"/>
  <text x="20" y="28" fill="#6ee7b7" font-family="ui-sans-serif,system-ui,sans-serif" font-size="13" font-weight="700">Circular Buffer Ring (DEPTH = 8, N = 3 addr bits, 4-bit pointers [3:0])</text>

  <circle cx="195" cy="172" r="92" fill="none" stroke="#334155" stroke-width="2" stroke-dasharray="5 4"/>
  <text x="195" y="168" text-anchor="middle" fill="#cbd5e1" font-family="ui-monospace,monospace" font-size="11" font-weight="700">BRAM Ring</text>
  <text x="195" y="184" text-anchor="middle" fill="#94a3b8" font-family="ui-monospace,monospace" font-size="9">addr = ptr[2:0]</text>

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

  <text x="92" y="68" text-anchor="middle" fill="#fbbf24" font-family="ui-monospace,monospace" font-size="9">7 → 0 toggles MSB!</text>

  <rect x="370" y="56" width="404" height="72" rx="6" fill="#1e293b" stroke="#38bdf8" stroke-width="1.5"/>
  <text x="386" y="78" fill="#7dd3fc" font-family="ui-monospace,monospace" font-size="11" font-weight="700">Case 1: EMPTY (e.g. both at slot 2, same lap)</text>
  <text x="386" y="98" fill="#e2e8f0" font-family="ui-monospace,monospace" font-size="10">wr_ptr = 0_010  |  rd_ptr = 0_010</text>
  <text x="386" y="115" fill="#94a3b8" font-family="ui-monospace,monospace" font-size="10">wr_ptr == rd_ptr  →  empty_ram = '1', count = 0</text>

  <rect x="370" y="140" width="404" height="72" rx="6" fill="#1e293b" stroke="#f43f5e" stroke-width="1.5"/>
  <text x="386" y="162" fill="#fda4af" font-family="ui-monospace,monospace" font-size="11" font-weight="700">Case 2: FULL (wr_ptr lapped rd_ptr by 1 full ring)</text>
  <text x="386" y="182" fill="#e2e8f0" font-family="ui-monospace,monospace" font-size="10">wr_ptr = 1_010  |  rd_ptr = 0_010</text>
  <text x="386" y="199" fill="#94a3b8" font-family="ui-monospace,monospace" font-size="10">MSBs differ (1 /= 0) &amp; addr matches (010 == 010) → full_ram = '1'</text>

  <rect x="370" y="224" width="404" height="66" rx="6" fill="#064e3b" stroke="#10b981" stroke-width="1.5"/>
  <text x="386" y="246" fill="#6ee7b7" font-family="ui-monospace,monospace" font-size="11" font-weight="700">Case 3: Occupancy via Unsigned Subtraction</text>
  <text x="386" y="266" fill="#e2e8f0" font-family="ui-monospace,monospace" font-size="10">mem_count = unsigned(wr_ptr) - unsigned(rd_ptr)</text>
  <text x="386" y="281" fill="#a7f3d0" font-family="ui-monospace,monospace" font-size="9">Works automatically even when wr_ptr wraps past 1_111 → 0_000!</text>
</svg>

---

## 2. Step-by-Step Flow (With VHDL Snippets)

### Step 1 — The Wrap-Around Trap (Why `N` Bits Fail)
Assume `DEPTH = 8` ($N = 3$ address bits, `000` to `111`). If your pointers are only **3 bits** wide:
- **After reset (Empty):** `wr_ptr = 000`, `rd_ptr = 000` → equal!
- **After 8 writes, 0 reads (Full):** `wr_ptr` wraps `000 → ... → 111 → 000`, while `rd_ptr = 000` → **still equal!**

With only $N$ bits, **Empty and Full look identical**.

### Step 2 — Add One Extra MSB ("Lap Bit")
Declare both pointers as **`ADDR_BITS downto 0`** ($N+1$ bits total):
- **Lower $N$ bits `ptr(N-1 downto 0)`** → physical BRAM address (`0 .. DEPTH-1`).
- **Top bit `ptr(N)`** → **lap bit** (toggles every time the pointer wraps from `7` back to `0`).

```vhdl
constant ADDR_BITS : integer := integer(ceil(log2(real(DEPTH))));

signal wr_ptr, rd_ptr   : unsigned(ADDR_BITS downto 0);     -- N+1 bits (lap MSB + address)
signal wr_addr, rd_addr : unsigned(ADDR_BITS - 1 downto 0); -- N bits (BRAM address only)
```

### Step 3 — Slice the Addresses & Compute Flags
Because `empty_ram` and `full_ram` are **combinational** checks (not flip-flops), name them without `_reg`:

```vhdl
-- 1. Physical BRAM addresses (lower N bits only)
wr_addr <= wr_ptr(ADDR_BITS - 1 downto 0);
rd_addr <= rd_ptr(ADDR_BITS - 1 downto 0);

-- 2. Empty: all N+1 bits match (same lap, same slot)
empty_ram <= '1' when (wr_ptr = rd_ptr) else '0';

-- 3. Full: MSBs differ (1 full lap ahead), lower address bits match
full_ram  <= '1' when (wr_ptr /= rd_ptr) and (wr_addr = rd_addr) else '0';
```

> [!TIP] Why `(wr_ptr /= rd_ptr) and (wr_addr = rd_addr)` works
> If the lower `N` bits match (`wr_addr = rd_addr`), the only way the full `(N+1)`-bit pointers can still be unequal (`wr_ptr /= rd_ptr`) is if their **MSB lap bits differ**.

### Step 4 — Increment Safely (Natural Unsigned Wrap-Around)
You never need a manual `if wr_ptr = DEPTH - 1 then wr_ptr <= 0` comparator when `DEPTH` is a power of 2 — an `unsigned` vector wraps cleanly on overflow.

```vhdl
-- Write side: only advance when NOT full
if (wr_en = '1' and full_ram = '0') then
  wr_ptr <= wr_ptr + 1;
  mem(to_integer(wr_addr)) <= wr_data;
end if;

-- Read side: advance immediately when reading from mem (NOT when popping s1_q!)
if (ram_rd_en = '1') then
  rd_ptr <= rd_ptr + 1;
  ram_q  <= mem(to_integer(rd_addr));
end if;
```

### Step 5 — Occupancy Count (Even Across Wrap-Around!)
```vhdl
total := wr_ptr - rd_ptr;                   -- words still inside mem
if ram_valid = '1' then total := total + 1; end if; -- + Stage 1 (if FWFT)
if out_valid = '1' then total := total + 1; end if; -- + Stage 2 (if 2-stage FWFT)
count <= std_logic_vector(total);
```

---

## 3. Walkthrough: Why `wr_ptr - rd_ptr` Works Across Wrap-Around

Because `wr_ptr` and `rd_ptr` are $(N+1)$-bit `unsigned` numbers, subtraction automatically uses **modulo-$2^{N+1}$** arithmetic:

| Step | Event | `wr_ptr` (4-bit) | `rd_ptr` (4-bit) | `wr_ptr - rd_ptr` | `empty_ram` | `full_ram` |
|---|---|---|---|---|---|---|
| 0 | Reset | `0_000` (0) | `0_000` (0) | `0000` (**0**) | `'1'` | `'0'` |
| 1 | Write 8 words | `1_000` (8) | `0_000` (0) | `1000` (**8**) | `'0'` | `'1'` |
| 2 | Read 5 words | `1_000` (8) | `0_101` (5) | `0011` (**3**) | `'0'` | `'0'` |
| 3 | Write 5 more | `1_101` (13) | `0_101` (5) | `1000` (**8**) | `'0'` | `'1'` |
| 4 | Read 8, write 4 (wraps `1_111 → 0_000`) | `0_001` (1) | `1_101` (13) | `0100` (**4**) | `'0'` | `'0'` |

Look at Step 4: `0001 - 1101` wraps naturally to **`0100` (4)** — zero special-case `if/else` logic required!

---

## 4. Key Q&A / Why Power-of-2 `DEPTH` Matters

1. **Why not just use a separate `count` register instead of extra-MSB pointers?**
   For a single-clock FIFO (`sync_fifo`), a counter works too. Using extra-MSB pointers now teaches the exact indexing geometry required in **Chapter 2 (`async_fifo`)**, where a single `count` cannot cross clock domains safely.
2. **Why must `DEPTH` be a power of 2?**
   - **Zero-cost wrap-around:** Unsigned counters naturally roll over at $2^N = \text{DEPTH}$ without comparator logic.
   - **Gray-code compatibility (Chapter 2):** Converting binary pointers to Gray code only preserves the **1-bit-change property** across the wrap boundary (`DEPTH - 1 → 0`) when `DEPTH` is a power of 2.
3. **Why must `rd_ptr` increment on `ram_rd_en` instead of `rd_en` (in FWFT mode)?**
   Because `rd_ptr` is the read address for **`mem`**. Words sitting in `ram_q` / `s1_q` have already left `mem` and are tracked by `ram_valid` / `out_valid` (see [[phase1_fwft]]).

---

## 5. Checklist

- [ ] `DEPTH` is a power of 2 (`4, 8, 16, ...`).
- [ ] `wr_ptr` and `rd_ptr` are `ADDR_BITS downto 0` ($N+1$ bits).
- [ ] `wr_addr` and `rd_addr` slice only the lower $N$ bits (`ADDR_BITS - 1 downto 0`).
- [ ] `empty_ram` checks full `(N+1)`-bit equality; `full_ram` checks MSB differs + lower bits equal.
- [ ] Combinational flags are named without `_reg`.
- [ ] `count` adds `ram_valid` (+ `out_valid` for 2-stage FWFT) to `wr_ptr - rd_ptr`.
