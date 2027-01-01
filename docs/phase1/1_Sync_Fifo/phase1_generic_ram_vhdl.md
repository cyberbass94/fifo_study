---
date: 2027-01-01
tags:
  - digital-design
  - vhd
  - ram
  - bram
  - phase1
module: sync_fifo
status: reference
---

# Chapter: Declaring Generic RAM in 2 Lines of VHDL (Instead of `RAMB18E2`)

Reference: [[TODO_phase1]] | Companions: [[phase1_bram_inference]], [[phase1_fwft]] | Code: `phase1/sync_fifo.vhd` (lines 48–49)

---

## 1. The 2 Lines That Build Your Entire RAM

In `phase1/sync_fifo.vhd` (lines 48–49), we did **not** instantiate a Xilinx `RAMB18E2` primitive — we just wrote:

```vhdl
type mem_t is array (0 to DEPTH - 1) of std_logic_vector(DATA_WIDTH - 1 downto 0);
signal mem : mem_t;
```

- **Line 1 (`type mem_t ...`):** Defines a custom *type* — a table of `DEPTH` rows (`0` to `DEPTH - 1`), where each row is `DATA_WIDTH` bits wide (`DATA_WIDTH - 1 downto 0`).
- **Line 2 (`signal mem : mem_t;`):** Creates one actual memory array signal of that type.

<svg viewBox="0 0 760 210" style="max-width:100%;height:auto;display:block;margin:12px auto;" xmlns="http://www.w3.org/2000/svg">
  <rect x="2" y="2" width="756" height="206" rx="10" fill="#0f172a" stroke="#334155" stroke-width="1.5"/>
  <text x="20" y="26" fill="#7dd3fc" font-family="ui-sans-serif,system-ui,sans-serif" font-size="13" font-weight="700">What Those 2 Lines Create (Example: DEPTH = 8, DATA_WIDTH = 8)</text>

  <!-- Column header -->
  <text x="260" y="52" text-anchor="middle" fill="#94a3b8" font-family="ui-monospace,monospace" font-size="10">DATA_WIDTH - 1 downto 0  (bits [7:0])</text>

  <!-- Rows -->
  <g font-family="ui-monospace,monospace" font-size="10">
    <text x="86" y="76" text-anchor="end" fill="#cbd5e1">mem(0)</text>
    <rect x="100" y="62" width="320" height="20" rx="2" fill="#172554" stroke="#38bdf8"/>
    <text x="260" y="76" text-anchor="middle" fill="#7dd3fc">row 0 — 8 bits</text>

    <text x="86" y="100" text-anchor="end" fill="#cbd5e1">mem(1)</text>
    <rect x="100" y="86" width="320" height="20" rx="2" fill="#1e293b" stroke="#64748b"/>
    <text x="260" y="100" text-anchor="middle" fill="#cbd5e1">row 1 — 8 bits</text>

    <text x="86" y="128" text-anchor="end" fill="#94a3b8">...</text>
    <text x="260" y="128" text-anchor="middle" fill="#94a3b8">⋮   (DEPTH rows total)</text>

    <text x="86" y="156" text-anchor="end" fill="#cbd5e1">mem(DEPTH-1)</text>
    <rect x="100" y="142" width="320" height="20" rx="2" fill="#064e3b" stroke="#10b981"/>
    <text x="260" y="156" text-anchor="middle" fill="#6ee7b7">row 7 — 8 bits</text>
  </g>

  <!-- Side annotation box -->
  <rect x="460" y="62" width="276" height="100" rx="6" fill="#1e293b" stroke="#f59e0b" stroke-width="1.5"/>
  <text x="476" y="86" fill="#fde68a" font-family="ui-monospace,monospace" font-size="11" font-weight="700">How You Access a Row</text>
  <text x="476" y="109" fill="#e2e8f0" font-family="ui-monospace,monospace" font-size="10">Write: mem(to_integer(wr_addr)) &lt;= wr_data;</text>
  <text x="476" y="129" fill="#e2e8f0" font-family="ui-monospace,monospace" font-size="10">Read:  ram_q &lt;= mem(to_integer(rd_addr));</text>
  <text x="476" y="149" fill="#94a3b8" font-family="ui-monospace,monospace" font-size="9">to_integer() converts unsigned → index</text>

  <text x="380" y="190" text-anchor="middle" fill="#94a3b8" font-family="ui-monospace,monospace" font-size="9">One array declaration — works in GHDL with zero Xilinx libraries, and Vivado infers BRAM/LUTRAM automatically</text>
</svg>

---

## 2. Side-by-Side: Generic 2-Line Array vs. Manual `RAMB18E2`

> **Instead of manually instantiating Xilinx `RAMB18E2`:**
> ```vhdl
> -- Requires: library UNISIM; use UNISIM.VCOMPONENTS.all;
> -- Won't run in GHDL without compiling Xilinx's proprietary library!
> u_bram : RAMB18E2
>   generic map (
>     READ_WIDTH_A  => 0, WRITE_WIDTH_A => 9,
>     READ_WIDTH_B  => 9, WRITE_WIDTH_B => 0,
>     -- ...dozens more UltraScale+-only attributes...
>   )
>   port map (
>     CLKARDCLK => clk, CLKBRDRCLK => clk,
>     ADDRARDADDR => ..., DINADIN => ..., DOUTBDOUT => ...
>     -- ...dozens more pin tie-offs...
>   );
> ```
>
> **We just write 2 lines of pure VHDL (`sync_fifo.vhd` lines 48–49):**
> ```vhdl
> type mem_t is array (0 to DEPTH - 1) of std_logic_vector(DATA_WIDTH - 1 downto 0);
> signal mem : mem_t;
> ```

---

## 3. How to Read & Write It (So Vivado Infers BRAM)

Put **both** the write and the read inside `rising_edge(clk)` — and do **not** reset `mem` or `ram_q`:

```vhdl
-- Write (Port A)
if rising_edge(clk) then
  if wr_en = '1' and full_ram = '0' then
    mem(to_integer(wr_addr)) <= wr_data;
  end if;
end if;

-- Read (Port B — 1-cycle synchronous read)
if rising_edge(clk) then
  if ram_rd_en = '1' then
    ram_q <= mem(to_integer(rd_addr));
  end if;
end if;
```

- **In GHDL:** Runs immediately as a plain array with the exact 1-cycle synchronous read latency.
- **In Vivado:** Maps those same 2 lines to `RAMB18E2`/`RAMB36E2` (or LUTRAM if tiny — see [[phase1_bram_inference]]).
- **Portability:** Change `DEPTH` or `DATA_WIDTH` in one place; works on any FPGA vendor with zero primitive changes.

---

## 4. Quick Checklist

- [ ] Declare `type mem_t is array (0 to DEPTH - 1) of std_logic_vector(DATA_WIDTH - 1 downto 0);` and `signal mem : mem_t;`.
- [ ] Index with `to_integer(wr_addr)` / `to_integer(rd_addr)` (never pass `unsigned` directly as an array index).
- [ ] Keep both write and read inside `rising_edge(clk)` with **no reset** on `mem` or `ram_q`.
- [ ] Only drop down to manual `RAMB18E2` if you specifically need an exotic hardware feature synthesis refuses to infer.
