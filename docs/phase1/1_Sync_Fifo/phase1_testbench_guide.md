---
date: 2027-01-01
tags:
  - digital-design
  - vhd
  - testbench
  - ghdl
  - gtkwave
  - phase1
module: tb_sync_fifo
status: reference
---

# Chapter: Writing VHDL Testbenches from Scratch (Golden Rules, Flow & Worked Example)

Reference: [[TODO_phase1]] (Chapter 1 — `sync_fifo`) | [[phase1_fwft]] | Worked Example: `phase1/tb_sync_fifo.vhd`

---

## 1. The Big Picture: What Is a Testbench?

When you write RTL (like `sync_fifo.vhd`), you are describing hardware that will eventually live on your FPGA. A **testbench** is different: it is **never synthesized** to the FPGA. It is a virtual lab bench written in VHDL that wraps around your **DUT (Design Under Test)**, supplies power/clock/reset/inputs, watches the outputs, and automatically shouts if anything goes wrong.

<svg viewBox="0 0 800 220" style="max-width:100%;height:auto;display:block;margin:12px auto;" xmlns="http://www.w3.org/2000/svg">
  <defs>
    <marker id="arr-tb" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="6" markerHeight="6" orient="auto-start-reverse">
      <path d="M 0 1 L 10 5 L 0 9 z" fill="#94a3b8"/>
    </marker>
    <marker id="arr-tbg" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="6" markerHeight="6" orient="auto-start-reverse">
      <path d="M 0 1 L 10 5 L 0 9 z" fill="#34d399"/>
    </marker>
  </defs>
  <rect x="2" y="2" width="796" height="216" rx="10" fill="#0f172a" stroke="#334155" stroke-width="1.5"/>
  <text x="20" y="26" fill="#7dd3fc" font-family="ui-sans-serif,system-ui,sans-serif" font-size="13" font-weight="700">Anatomy of a Self-Checking VHDL Testbench (tb_sync_fifo)</text>
  <rect x="24" y="42" width="752" height="156" rx="8" fill="none" stroke="#475569" stroke-width="1.5" stroke-dasharray="6 4"/>
  <text x="38" y="60" fill="#94a3b8" font-family="ui-monospace,monospace" font-size="10">entity tb_sync_fifo (empty — no external pins)</text>
  <rect x="44" y="76" width="145" height="52" rx="6" fill="#1e293b" stroke="#f59e0b" stroke-width="1.5"/>
  <text x="116" y="99" text-anchor="middle" fill="#fde68a" font-family="ui-monospace,monospace" font-size="10" font-weight="700">clk_proc</text>
  <text x="116" y="116" text-anchor="middle" fill="#cbd5e1" font-family="ui-monospace,monospace" font-size="9">100 MHz (10 ns)</text>
  <rect x="44" y="138" width="190" height="46" rx="6" fill="#172554" stroke="#38bdf8" stroke-width="1.5"/>
  <text x="139" y="159" text-anchor="middle" fill="#7dd3fc" font-family="ui-monospace,monospace" font-size="10" font-weight="700">stim_proc + assert</text>
  <text x="139" y="174" text-anchor="middle" fill="#cbd5e1" font-family="ui-monospace,monospace" font-size="9">srst, wr_en, wr_data, rd_en</text>
  <rect x="300" y="76" width="190" height="108" rx="6" fill="#064e3b" stroke="#10b981" stroke-width="1.5"/>
  <text x="395" y="106" text-anchor="middle" fill="#6ee7b7" font-family="ui-monospace,monospace" font-size="12" font-weight="700">DUT: sync_fifo</text>
  <text x="395" y="126" text-anchor="middle" fill="#cbd5e1" font-family="ui-monospace,monospace" font-size="9">DATA_WIDTH=8, DEPTH=8</text>
  <text x="395" y="144" text-anchor="middle" fill="#a7f3d0" font-family="ui-monospace,monospace" font-size="9">entity work.sync_fifo</text>
  <text x="395" y="162" text-anchor="middle" fill="#94a3b8" font-family="ui-monospace,monospace" font-size="9">out: rd_data, empty, full, count</text>
  <rect x="556" y="76" width="200" height="52" rx="6" fill="#3b0764" stroke="#a855f7" stroke-width="1.5"/>
  <text x="656" y="99" text-anchor="middle" fill="#d8b4fe" font-family="ui-monospace,monospace" font-size="10" font-weight="700">Golden Model (exp_q)</text>
  <text x="656" y="116" text-anchor="middle" fill="#cbd5e1" font-family="ui-monospace,monospace" font-size="9">expected == rd_data ?</text>
  <rect x="556" y="138" width="200" height="46" rx="6" fill="#1e293b" stroke="#64748b" stroke-width="1.5"/>
  <text x="656" y="159" text-anchor="middle" fill="#e2e8f0" font-family="ui-monospace,monospace" font-size="10" font-weight="700">tb_sync_fifo.ghw</text>
  <text x="656" y="174" text-anchor="middle" fill="#94a3b8" font-family="ui-monospace,monospace" font-size="9">GTKWave / VaporView</text>
  <line x1="189" y1="102" x2="298" y2="102" stroke="#94a3b8" stroke-width="1.5" marker-end="url(#arr-tb)"/>
  <line x1="234" y1="160" x2="298" y2="160" stroke="#94a3b8" stroke-width="1.5" marker-end="url(#arr-tb)"/>
  <line x1="490" y1="102" x2="554" y2="102" stroke="#34d399" stroke-width="1.5" marker-end="url(#arr-tbg)"/>
  <line x1="490" y1="160" x2="554" y2="160" stroke="#94a3b8" stroke-width="1.5" marker-end="url(#arr-tb)"/>
</svg>

Every testbench follows the exact same **5-part skeleton**:
1. **Empty entity** (no external ports).
2. **Local signals + constants** (mirroring every port and generic of your DUT).
3. **DUT instantiation** (`entity work.<module>`).
4. **Clock generator** (with a clean stop condition).
5. **Stimulus & self-checking process** (drives inputs, waits for clock edges, verifies outputs with `assert`).

---

## 2. Step-by-Step Flow (With Code Snippets)

### Step 1 — Empty Entity & Local Signals
A testbench sits at the very top of the simulation hierarchy, so nothing outside connects to it. Its `entity` is always empty.

```vhdl
entity tb_sync_fifo is
end tb_sync_fifo;
```

Inside the `architecture`, define your parameters as `constant`s and declare one local `signal` for each port on the DUT. **Rule of thumb:** initialize every *input* signal you drive (`:= '0'` or `(others => '0')`) so your simulation starts cleanly instead of with `'U'` (uninitialized). Leave DUT *output* signals uninitialized so you immediately see if the DUT forgets to drive one.

```vhdl
architecture sim of tb_sync_fifo is
  constant DATA_WIDTH : integer := 8;
  constant DEPTH      : integer := 8;
  constant COUNT_W    : integer := integer(ceil(log2(real(DEPTH)))) + 1;
  constant CLK_PERIOD : time    := 10 ns; -- 100 MHz

  signal clk      : std_logic := '0';
  signal srst     : std_logic := '0';
  signal wr_en    : std_logic := '0';
  signal wr_data  : std_logic_vector(DATA_WIDTH - 1 downto 0) := (others => '0');
  signal full     : std_logic;            -- driven by DUT (leave uninitialized)
  signal rd_en    : std_logic := '0';
  signal rd_data  : std_logic_vector(DATA_WIDTH - 1 downto 0); -- driven by DUT
  signal empty    : std_logic;            -- driven by DUT
  signal count    : std_logic_vector(COUNT_W - 1 downto 0);    -- driven by DUT

  signal sim_done : boolean := false;     -- stops the clock cleanly when tests finish
```

### Step 2 — Instantiate the DUT (Direct Entity Instantiation)
In VHDL-2008, prefer **direct entity instantiation** (`entity work.sync_fifo`) instead of old-school `component` declarations. If you ever change a port name or width in `sync_fifo.vhd`, you only maintain it in one place, and GHDL catches mismatches immediately.

```vhdl
  dut : entity work.sync_fifo
    generic map (
      DATA_WIDTH => DATA_WIDTH,
      DEPTH      => DEPTH
    )
    port map (
      clk     => clk,
      srst    => srst,
      wr_en   => wr_en,
      wr_data => wr_data,
      full    => full,
      rd_en   => rd_en,
      rd_data => rd_data,
      empty   => empty,
      count   => count
    );
```

### Step 3 — Generate the Clock (And Stop It Cleanly)
A clock toggles every half-period (`CLK_PERIOD / 2`).

**Golden Rule:** Never write an infinite clock (`clk <= not clk after 5 ns;`) without a stop mechanism. If you do, GHDL runs forever until you manually kill it or pass `--stop-time`. Instead, guard the loop with `sim_done`:

```vhdl
  clk_proc : process
  begin
    while not sim_done loop
      clk <= '0';
      wait for CLK_PERIOD / 2;
      clk <= '1';
      wait for CLK_PERIOD / 2;
    end loop;
    wait; -- pause forever so this process never restarts
  end process;
```

At the very end of your stimulus process, write:
```vhdl
  sim_done <= true;
  wait;
```
GHDL sees there are no more scheduled events and exits immediately with status `0`.

### Step 4 — The `tick` Helper (Avoiding Delta-Cycle Bugs)
This is the **#1 mistake** people make when returning to VHDL testbenches:

> **Bad:**
> ```vhdl
> wait until rising_edge(clk);
> assert empty = '0' ...   -- WRONG! Flip-flops haven't updated yet at this exact delta cycle!
> ```

When `rising_edge(clk)` fires, the simulator wakes up *both* your DUT's clocked processes and your testbench at the exact same simulation timestamp (`t`). The DUT's flip-flops update a **delta cycle later** — so reading `empty` immediately returns the *old* value from before the edge!

**Golden Rule:** Write a tiny `tick` procedure that waits for the rising edge **and then waits a small settle time (`1 ns`)** so every flip-flop and combinational signal (`empty`, `full`, `count`) has settled completely before you check it:

```vhdl
  procedure tick is
  begin
    wait until rising_edge(clk);
    wait for 1 ns;
  end procedure;
```
*(Bonus: driving inputs right after `tick` also guarantees clean setup time before the *next* rising edge — no weird zero-time races in the waveform!)*

### Step 5 — Write Self-Checking Tests (`assert`, Not Just Eyeballing Waveforms)
Waveforms (GTKWave) are for **debugging** when something fails. Your testbench should tell you `PASS` or `FAIL` automatically using `assert`.

```vhdl
  assert empty = '1'
    report "TEST 1 FAIL: expected empty='1' after reset" severity error;
  assert full = '0'
    report "TEST 1 FAIL: expected full='0' after reset" severity error;
  assert unsigned(count) = 0
    report "TEST 1 FAIL: expected count=0 after reset" severity error;
  report "TEST 1 PASS: reset state OK" severity note;
```

How `assert` works:
- It checks the boolean expression (`empty = '1'`).
- If **true**: nothing happens (silent pass).
- If **false**: it prints the `report` string with the given `severity` (`note`, `warning`, `error`, or `failure`).

### Step 6 — Directed Tests: Start Simple, Build Up
Before doing fancy random testing, write small, readable **directed tests** in order:

1. **Reset state (`TEST 1`):** Hold `srst <= '1'` for 2 cycles, release `srst <= '0'`, check `empty = '1'`, `full = '0'`, `count = 0`.
2. **Basic write & FWFT wakeup (`TEST 2`):**
   Write `x"A1"`, `x"B2"`, `x"C3"`. Because `sync_fifo.vhd` is **2-stage FWFT**, `x"A1"` leaves `mem` on edge 2 (into `ram_q`) and arrives in `s1_q` on edge 3 — so `empty` drops to `'0'` and `rd_data` is already `x"A1"` **before** `rd_en` is ever asserted!
   ```vhdl
   wr_en <= '1';
   wr_data <= x"A1"; tick; -- edge 1: A1 written to mem(0)
   wr_data <= x"B2"; tick; -- edge 2: B2 written; A1 prefetched to ram_q
   wr_data <= x"C3"; tick; -- edge 3: C3 written; A1 moves to s1_q; B2 to ram_q
   wr_en <= '0';

   assert empty = '0' and unsigned(count) = 3 and rd_data = x"A1"
     report "TEST 2 FAIL: FWFT head word wrong" severity error;
   ```
3. **Stall / Hold (`TEST 3`):** Keep `rd_en = '0'` for 2 cycles and assert `empty`, `rd_data`, and `count` did not move. This proves `ram_valid` and `out_valid` aren't accidentally cleared when idle.
4. **Zero-bubble drain (`TEST 4`):** Hold `rd_en <= '1'` and assert `A1`, `B2`, `C3` appear on **3 consecutive rising edges**, then `empty = '1'` and `count = 0`.
5. **Read-while-empty guard (`TEST 5`):** Pulse `rd_en <= '1'` when `empty = '1'`. Confirm `empty` stays `'1'` and `count` stays `0`.

### Step 7 — The Golden Reference Model (`exp_q`)
Hardcoding checks works for 3 words, but breaks down when you fill and drain the whole FIFO. The industry pattern is a **golden reference model**: a simple software-style array inside the testbench that represents what an *ideal* FIFO must output.

```vhdl
  type queue_t is array (0 to DEPTH + 3) of std_logic_vector(DATA_WIDTH - 1 downto 0);
  variable exp_q    : queue_t := (others => (others => '0'));
  variable q_count  : integer := 0;
  variable q_rd_idx : integer := 0;
```

- **Fill phase:** Push bytes `0x10, 0x11, 0x12, ...` into both the DUT and `exp_q` until `full = '1'`.
  *(Notice `16#10#` — that's VHDL's based-literal syntax: `<base>#<value>#`, so `16#10#` = hex `0x10` = decimal `16`.)*
  ```vhdl
  while full = '0' loop
    wr_en   <= '1';
    wr_data <= std_logic_vector(to_unsigned(16#10# + q_count, DATA_WIDTH));
    exp_q(q_count) := std_logic_vector(to_unsigned(16#10# + q_count, DATA_WIDTH));
    q_count := q_count + 1;
    tick;
  end loop;
  ```
- **Write-while-full guard:** Try writing `x"FF"` while `full = '1'`, and assert `full` stays `'1'` and `count` does not change.
- **Drain & scoreboard check:** Pop every word from the DUT and assert it matches `exp_q(q_rd_idx)`:
  ```vhdl
  rd_en <= '1';
  while q_rd_idx < q_count loop
    assert empty = '0'
      report "TEST 6 FAIL: FIFO went empty early" severity error;
    assert rd_data = exp_q(q_rd_idx)
      report "TEST 6 FAIL: data mismatch at word " & integer'image(q_rd_idx) severity error;
    q_rd_idx := q_rd_idx + 1;
    tick;
  end loop;
  rd_en <= '0';
  ```

*(Notice `q_count` is `10` for `DEPTH = 8` — because 8 words sit in `mem`, 1 in `ram_q`, and 1 in `s1_q`!)*

---

## 3. Expected Waveform (Tests 2–4)

<svg viewBox="0 0 820 235" style="max-width:100%;height:auto;display:block;margin:12px auto;" xmlns="http://www.w3.org/2000/svg">
  <rect x="2" y="2" width="816" height="231" rx="10" fill="#0f172a" stroke="#334155" stroke-width="1.5"/>
  <text x="20" y="24" fill="#e2e8f0" font-family="ui-sans-serif,system-ui,sans-serif" font-size="12" font-weight="700">Expected Timing — Tests 2–4 (Write A1, B2, C3 → Stall 2 cycles → Zero-Bubble Pop)</text>
  <g fill="#94a3b8" font-family="ui-monospace,monospace" font-size="9" text-anchor="middle">
    <text x="155" y="44">C1</text><text x="235" y="44">C2</text><text x="315" y="44">C3</text>
    <text x="395" y="44">C4</text><text x="475" y="44">C5</text>
    <text x="555" y="44">C6</text><text x="635" y="44">C7</text><text x="715" y="44">C8</text>
    <text x="775" y="44">C9</text>
  </g>
  <g stroke="#1e293b" stroke-width="1" stroke-dasharray="3 3">
    <line x1="115" y1="48" x2="115" y2="208"/><line x1="195" y1="48" x2="195" y2="208"/>
    <line x1="275" y1="48" x2="275" y2="208"/><line x1="355" y1="48" x2="355" y2="208"/>
    <line x1="435" y1="48" x2="435" y2="208"/><line x1="515" y1="48" x2="515" y2="208"/>
    <line x1="595" y1="48" x2="595" y2="208"/><line x1="675" y1="48" x2="675" y2="208"/>
    <line x1="755" y1="48" x2="755" y2="208"/>
  </g>
  <g fill="#cbd5e1" font-family="ui-monospace,monospace" font-size="10">
    <text x="22" y="70">wr_en</text>
    <text x="22" y="100">wr_data</text>
    <text x="22" y="130">rd_en</text>
    <text x="22" y="160">empty</text>
    <text x="22" y="190">rd_data</text>
  </g>
  <polyline fill="none" stroke="#38bdf8" stroke-width="2"
    points="115,74 115,58 355,58 355,74 800,74"/>
  <g font-family="ui-monospace,monospace" font-size="10" text-anchor="middle">
    <rect x="115" y="86" width="80" height="20" rx="3" fill="#172554" stroke="#38bdf8"/>
    <text x="155" y="100" fill="#7dd3fc">A1</text>
    <rect x="195" y="86" width="80" height="20" rx="3" fill="#172554" stroke="#38bdf8"/>
    <text x="235" y="100" fill="#7dd3fc">B2</text>
    <rect x="275" y="86" width="80" height="20" rx="3" fill="#172554" stroke="#38bdf8"/>
    <text x="315" y="100" fill="#7dd3fc">C3</text>
  </g>
  <polyline fill="none" stroke="#a855f7" stroke-width="2"
    points="115,134 515,134 515,118 755,118 755,134 800,134"/>
  <polyline fill="none" stroke="#fbbf24" stroke-width="2"
    points="115,148 355,148 355,164 755,164 755,148 800,148"/>
  <g font-family="ui-monospace,monospace" font-size="10" text-anchor="middle">
    <rect x="355" y="176" width="240" height="20" rx="3" fill="#064e3b" stroke="#10b981"/>
    <text x="475" y="190" fill="#6ee7b7">A1 (ready before rd_en!)</text>
    <rect x="595" y="176" width="80" height="20" rx="3" fill="#064e3b" stroke="#10b981"/>
    <text x="635" y="190" fill="#6ee7b7">B2</text>
    <rect x="675" y="176" width="80" height="20" rx="3" fill="#064e3b" stroke="#10b981"/>
    <text x="715" y="190" fill="#6ee7b7">C3</text>
  </g>
  <text x="410" y="220" text-anchor="middle" fill="#94a3b8" font-family="ui-monospace,monospace" font-size="9">C1–C3 Write (2-cycle FWFT wakeup)  |  C4–C5 Stall (holds A1)  |  C6–C8 Back-to-back Pop (0 bubbles)  |  C9 Empty</text>
</svg>

> [!TIP] Adding Your Own GTKWave Screenshots
> In Obsidian, paste any GTKWave screenshot directly below this note (`Ctrl+V` / `![[your_screenshot.png]]`) to keep a real capture alongside the diagram.

---

## 4. GHDL vs. Vivado: What Simulation Checks (and What It Doesn't)

A common question when learning FPGAs: *"How does GHDL know if Vivado will pick a BRAM or how fast the real wire delays are?"*

- **GHDL is a pure behavioral simulator.** It runs `mem` as a plain array in CPU RAM and only simulates **clock-cycle behavior** (0 ns gate/wire delay). Because your `mem` read and write sit inside `rising_edge(clk)`, GHDL already matches a real 1-cycle BRAM cycle-for-cycle.
- **Do NOT put `after 2 ns` inside synthesizable RTL.** Vivado ignores `after`, and guessed delays in GHDL don't automatically verify setup/hold timing.
- **Vivado Static Timing Analysis (STA)** checks the real **worst-case silicon corner** (slow process, hot temp, low voltage for setup `WNS ≥ 0`; fastest corner for hold `WHS ≥ 0`) across *every* path on the chip after place-and-route.

| Tool | What it proves |
|---|---|
| **GHDL** | Your **logic** is right (correct data and flags on every clock edge). |
| **Vivado Synthesis Report** | Your array mapped to **`RAMB18E2`/`RAMB36E2`** (not LUTRAM/FFs). |
| **Vivado STA (`WNS`/`WHS`)** | Real **BRAM + wire delays** fit inside your clock period. |

---

## 5. Running GHDL (Command-by-Command)

Always run inside `phase1/` so generated files (`.o`, `work-obj08.cf`, `.ghw`) stay next to the RTL:

```bash
cd phase1
ghdl -a --std=08 sync_fifo.vhd tb_sync_fifo.vhd
ghdl -e --std=08 tb_sync_fifo
ghdl -r --std=08 tb_sync_fifo --wave=tb_sync_fifo.ghw
gtkwave tb_sync_fifo.ghw
```

| Command | Stage | What it does |
|---|---|---|
| `ghdl -a --std=08 <files>` | **Analyze (compile)** | Checks syntax/types under VHDL-2008 and compiles each file into `.o` + `work-obj08.cf`. Order matters: `sync_fifo.vhd` **before** `tb_sync_fifo.vhd`. |
| `ghdl -e --std=08 tb_sync_fifo` | **Elaborate (link)** | Links `tb_sync_fifo` with `work.sync_fifo`, evaluates generics, wires ports, and builds the executable simulation binary. |
| `ghdl -r --std=08 tb_sync_fifo --wave=tb_sync_fifo.ghw` | **Run (simulate)** | Executes the simulation, prints every `report`/`assert` message, and saves all waveforms into `tb_sync_fifo.ghw`. |
| `gtkwave tb_sync_fifo.ghw` | **Inspect** | Opens the waveform viewer (or click `.ghw` in VS Code with VaporView). |

---

## 6. Quick Checklist for Every Future Testbench

- [ ] Empty `entity`, initialized input signals, uninitialized DUT outputs.
- [ ] `clk_proc` stopped cleanly by `sim_done <= true;`.
- [ ] `tick` helper (`wait until rising_edge(clk); wait for 1 ns;`).
- [ ] Reset test first (`empty`/`full`/`count` clean after `srst`).
- [ ] Corner cases: wakeup latency, stall/hold, back-to-back throughput, read-while-empty, write-while-full.
- [ ] Golden reference model (`exp_q`) for full fill/drain and random traffic.
- [ ] Next upgrades for `tb_sync_fifo.vhd`: simultaneous read+write, mid-traffic reset, `DEPTH=16/DATA_WIDTH=32`, and a `Makefile` `make sim` target (**P1-D4** in [[TODO_phase1]]).
