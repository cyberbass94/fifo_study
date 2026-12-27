# FIFO to DOOM — Step 1 Plan: Phase 1 Foundation

## Objective
Establish working baseline for Phase 1 (FIFOs & CDC) by completing Milestone 1.1 and preparing for downstream milestones.

---

## Deliverables

| Item | Description | Priority |
|------|-------------|----------|
| **sync_fifo.vhd** | Behavioral synchronous FIFO core with dual-port RAM, count register, empty/full flags | P0 |
| **tb_sync_fifo.vhd** | Testbench covering normal ops + corner cases (simultaneous R/W) | P0 |
| **phase1_readout.md** | Summary of existing reference files + synthesis notes | P1 |

---

## Scope Boundaries

### IN SCOPE (Step 1)
- Behavioral synchronous FIFO in VHDL (single-clock domain, no CDC yet)
- Memory inferred via `type mem_t` array declaration
- Power-of-2 depth with modulo integer wrapping for pointers
- Count register: increments on write, decrements on read
- Status flags: `empty`, `full`, `almost_empty`, `almost_full`
- Corner-case handling: collision when full/empty + simultaneous R/W

### OUT OF SCOPE (Step 1)
- FWFT/skid buffer (Milestone 1.2)
- Asynchronous dual-clock FIFO (Milestone 1.3)
- Testbench automation framework (simple manual testbench only)
- Vivado synthesis or XDC constraints (postpone to 1.5)

---

## File Locations

All new code goes to: `/home/kylie/repos/fifo_study/phase1_implementation/`

Existing reference files (read-only):
- `ramb18e2_fifo_standard.vhd`
- `dual_port_ram_w32_d2048.vhd`
- `bit2gray.vhd`
- `fifo_w32_d2048.vhd`
- `axi4s_fifo_w32_d2048.vhd`

---

## Technical Specifications (sync_fifo.vhd)

### Module Interface
```vhdl
entity sync_fifo is
    generic (
        DATA_WIDTH  : integer := 32; -- data width in bits
        ADDR_WIDTH  : integer := 11; -- FIFO depth = 2**ADDR_WIDTH
        RESET_SYNC  : string := "ACTIVE_HIGH"
    );
    port (
        clk         : in  std_logic;
        rst         : in  std_logic;
        wr_en       : in  std_logic;
        rd_en       : in  std_logic;
        wr_data     : in  std_logic_vector(DATA_WIDTH-1 downto 0);
        rd_data     : out std_logic_vector(DATA_WIDTH-1 downto 0);
        empty       : out std_logic;
        full         : out std_logic;
        almost_empty : out std_logic;
        almost_full  : out std_logic
    );
end entity;
```

### Memory Architecture
```vhdl
type mem_t is array (0 to 2**ADDR_WIDTH - 1) of std_logic_vector(DATA_WIDTH - 1 downto 0);
signal mem : mem_t;
```

### Pointer Arithmetic
- Power-of-2 depth with natural modulo integer wrapping
- Write pointer `wr_ptr` increments on each write
- Read pointer `rd_ptr` increments on each read
- Count register tracks concurrent items (increments on W, decrements on R)

### Status Flags
| Flag | Condition |
|------|----------|
| `empty` | `rd_ptr == wr_ptr` and count == 0 |
| `full` | count >= threshold (e.g., depth - 16) |
| `almost_empty` | count <= threshold (e.g., 4) |
| `almost_full` | count >= depth - threshold |

### Corner Cases
- Collision handling for simultaneous write and read when FIFO is full or empty
- Reset behavior: synchronous active-high reset, hold count on simultaneous R/W

---

## Testbench Requirements (tb_sync_fifo.vhd)

### Test Coverage
1. **Basic Operations**
   - Empty -> Push -> Pop sequence
   - Full -> Stop Write behavior verification
   - Almost empty/almost_full flag transitions

2. **Corner Cases**
   - Simultaneous write when full (should not overflow)
   - Simultaneous read when empty (count should not go negative)
   - Rapid alternation between push/pop operations

3. **Flag Verification**
   - Verify all 4 status flags during transitions
   - Check flag stability at steady states

### Testbench Architecture
- Single-clock domain simulation (`CLK_PERIOD = 10ns`)
- Manual stimulus via testbench clock process + control signals
- Scoreboard model (golden FIFO queue) for data integrity

---

## Reference Documentation (phase1_readout.md)

### Must Include
1. Summary of each existing reference file in `/home/kylie/repos/fifo_study/`
2. Key architectural decisions from Phase 1 roadmap
3. Synthesis strategy notes (BRAM vs Distributed RAM inference)
4. Timing constraint requirements for CDC (even if deferred to 1.5)
5. Platform specifics: Zynq UltraScale+ xck26 memory resources

---

## Success Criteria
- [ ] `sync_fifo.vhd` compiles cleanly in GHDL/Vivado
- [ ] Testbench demonstrates basic operations + corner cases without errors
- [ ] All 4 status flags verified with known transitions
- [ ] Documentation covers reference code and synthesis strategy
- [ ] Design ready for review before proceeding to 1.2 (FWFT)

---

## Next Steps After Step 1
- Milestone 1.2: First-Word Fall-Through & Skid Buffer
- Milestone 1.3: Asynchronous Dual-Clock FIFO
- Milestone 1.4: Automated Verification Suite
- Milestone 1.5: Primitive Comparison & Vivado XDC Constraints
