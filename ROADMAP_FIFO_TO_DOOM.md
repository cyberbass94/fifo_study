# FIFO to DOOM: Digital Design & Computer Architecture on AMD Kria KR260

*From First-Principles Clock Domain Crossing to a Pipelined RISC-V SoC Running Bare-Metal DOOM*

---

## 1. Project Vision & Philosophy

Modern embedded software engineers frequently treat hardware as a black box: memory is an infinite flat array, caches are invisible, and bus transactions happen magically. This project inverts that paradigm. 

The goal of this repository is to systematically master digital design and computer architecture from first principles, culminating in a custom **RV32IM RISC-V microprocessor synthesized on the AMD Kria KR260 Robotics Starter Kit (Zynq UltraScale+ xck26 MPSoC)** capable of running **bare-metal DOOM**.

```mermaid
flowchart LR
    A["Phase 1: FIFOs & CDC"] --> B["Phase 2: AXI4-Lite UART"]
    B --> C["Phase 3: RV32IM CPU Core"]
    C --> D["Phase 4: Caches & Memory"]
    D --> E["Phase 5: Video & Peripherals"]
    E --> F["Phase 6: Bare-Metal DOOM"]
```

### Why Start with FIFOs?
First-In First-Out (FIFO) buffers are the quintessential microarchitecture primitive. Mastering them forces the resolution of fundamental digital design challenges:
1. **Pipelining & Backpressure:** Flow control, skid buffers, and latency compensation.
2. **Clock Domain Crossing (CDC):** Metastability, MTBF, Gray-code pointer mathematics, and bus synchronization.
3. **Memory Primitives:** Dual-port SRAM inference vs. hard vendor primitives (Distributed LUTRAM vs. BRAM vs. UltraRAM).
4. **Verification Discipline:** Corner-case stress testing, race conditions, and self-checking testbenches.

---

## 2. Engineering Methodology & Coding Philosophy

To ensure deep learning and maintain high engineering standards, this project follows three strict development rules:

* **Behavioral-First Inference:** All logic, datapath, and memory structures are authored in clean, portable, vendor-neutral VHDL. Synthesis tools (Vivado) infer BRAM or Distributed RAM automatically. Hard vendor primitives are consulted strictly as post-implementation references.
* **Independent Implementation:** Specifications, interface contracts, and edge cases are established upfront; RTL, testbenches, and drivers are built and verified from scratch.
* **Test-Driven Verification:** No module is synthesized until its self-checking testbench passes rigorous randomized burst testing and corner-case stress sweeps.

---

## 3. Hardware Platform: AMD Kria KR260

* **Device:** AMD Zynq UltraScale+ MPSoC (`xck26-sfvc784-2LV-c`)
* **Programmable Logic (PL):** 256K System Logic Cells, 144 Block RAMs (36 Kb each), 64 UltraRAMs (288 Kb each), 1,248 DSP48E2 slices.
* **Processing System (PS):** Quad-core ARM Cortex-A53, Dual-core ARM Cortex-R5F, 4 GB 64-bit DDR4 memory controller.
* **Target Toolchain:** Vivado 2024.2+ / GHDL / Cocotb.

---

## 4. Phase 0: Hardware Baseline & Read-Only Reference Code

The initial repository contains structural explorations of UltraScale+ primitives. These serve as a **read-only hardware reference** when optimizing timing and area in later phases:

* `ramb18e2_fifo_standard.vhd`: UltraScale+ `RAMB18E2` primitive instantiation using dedicated vertical cascade paths (`CASDIN`/`CASDOUT`, `CASDOMUX`) in 18-bit mode.
* `dual_port_ram_w32_d2048.vhd`: Cascaded 4-BRAM array achieving $2048 \times 32$-bit dual-port memory via width and depth expansion.
* `bit2gray.vhd`: Parameterized combinatorial Binary-to-Gray converter.
* `fifo_w32_d2048.vhd`: Asynchronous dual-clock FIFO core with 2-stage synchronizers and `ASYNC_REG` attributes.
* `axi4s_fifo_w32_d2048.vhd`: AXI4-Stream handshake wrapper with early First-Word Fall-Through (FWFT) state logic.

---

## 5. Phase 1: First-Principles FIFO & CDC Curriculum

```mermaid
flowchart TD
    M1["1.1 Behavioral Synchronous FIFO"] --> M2["1.2 FWFT & Skid Buffering"]
    M2 --> M3["1.3 Asynchronous Dual-Clock FIFO"]
    M3 --> M4["1.4 Self-Checking Verification Suite"]
    M4 --> M5["1.5 Silicon Primitive Mapping & XDC Timing"]
```

### 1.1 Behavioral Synchronous FIFO (`sync_fifo.vhd`)
* **Objective:** Clean single-clock FIFO with zero CDC distractions.
* **Memory Architecture:** Inferable dual-port RAM:
  ```vhdl
  type mem_t is array (0 to 2**ADDR_WIDTH - 1) of std_logic_vector(DATA_WIDTH - 1 downto 0);
  signal mem : mem_t;
  ```
* **Pointer Arithmetic:** Power-of-2 depth with natural modulo integer wrapping.
* **Tracking & Flags:**
  * Synchronous `count` register (increments on write, decrements on read, holds on simultaneous read+write).
  * Status flags: `empty`, `full`, `almost_empty`, `almost_full`.
* **Corner-Case Behavior:** Collision handling for simultaneous write and read when full or empty.

### 1.2 First-Word Fall-Through (FWFT) & Skid Buffering (`sync_fifo_fwft.vhd`, `skid_buffer.vhd`)
* **Objective:** Eliminate synchronous SRAM 1-cycle read latency for streaming interfaces.
* **FWFT Engine:** Prefetch the head of the queue into an output register as soon as the memory is non-empty.
* **Skid Buffer (Register Slice):** Implement a 2-stage ping-pong register slice that fully decouples `TREADY` and `TVALID` paths, breaking long combinatorial timing paths while delivering 100% throughput with zero bubble cycles.

### 1.3 Asynchronous Dual-Clock FIFO (`async_fifo.vhd`)
* **Objective:** Safe, robust communication across independent, asynchronous clock domains.
* **The Glitch Hazard:** Why multi-bit binary counters must never cross clock boundaries (e.g., $7 \to 8$ toggles all bits; intermediate states cause spurious transitions).
* **$(N+1)$-bit Gray Pointer Architecture:**
  * For depth $2^N$, pointers are $(N+1)$ bits.
  * Bit $[N]$ serves as the **Lap / Wrap Bit**.
  * Gray conversion ensures only a single bit changes per transaction ($G_i = B_i \oplus B_{i+1}$).
* **Full & Empty Conditions in Gray Domain:**
  * **Empty:** $\text{rd\_ptr\_gray} == \text{wr\_ptr\_gray\_sync}$
  * **Full:** Lower bits match, MSB and 2nd MSB are inverted:
    $$\text{wr\_ptr}(N) \neq \text{rd\_ptr\_sync}(N) \land \text{wr\_ptr}(N-1) \neq \text{rd\_ptr\_sync}(N-1) \land \text{wr\_ptr}[N-2:0] == \text{rd\_ptr\_sync}[N-2:0]$$
* **Pessimistic Safety:** The write domain sees a delayed read pointer (safe against overflow); the read domain sees a delayed write pointer (safe against underflow).

### 1.4 Automated Self-Checking Verification (`tb_fifo.vhd`)
* **Objective:** Comprehensive automated test suite without manual waveform inspection.
* **Testbench Architecture:**
  * Randomized transaction generator with bursty write/read intervals.
  * Scoreboard model (golden FIFO queue) verifying data ordering and integrity.
  * Frequency ratio stress sweeps: Fast Write / Slow Read (200 MHz vs. 10 MHz) and Slow Write / Fast Read (10 MHz vs. 200 MHz).
  * Asynchronous reset stress testing during active traffic.

### 1.5 Silicon Primitive Mapping & XDC Timing Constraints
* **Objective:** Bridge behavioral code to UltraScale+ silicon reality.
* Compare behavioral synthesis results with [ramb18e2_fifo_standard.vhd](file:///home/kylie/repos/fifo_study/ramb18e2_fifo_standard.vhd).
* Define essential Vivado CDC timing constraints:
  ```tcl
  set_max_delay -from [get_cells wr_ptr_gray_reg*] -to [get_cells wr_ptr_gray_cdc1*] -datapath_only [get_property PERIOD [get_clocks clk_rd]]
  set_bus_skew  -from [get_cells wr_ptr_gray_reg*] -to [get_cells wr_ptr_gray_cdc1*] 1.500
  ```

---

## 6. Phase 2: AXI4-Lite UART Controller with Hardware FIFOs

The bridge between isolated FIFO cores and a full processor is an **AXI4-Lite UART Controller**. This core serves as the serial debug console and keyboard input device for the future RISC-V SoC.

```
                  AXI4-Lite Bus
                        │
       ┌────────────────┴────────────────┐
       ▼                                 ▼
┌──────────────┐                  ┌──────────────┐
│  Registers   │                  │  Registers   │
│ (BAUD, CTRL) │                  │ (STAT, INTR) │
└──────┬───────┘                  └──────┬───────┘
       │                                 ▲
       ▼                                 │
┌──────────────┐                  ┌──────────────┐
│  TX FIFO     │                  │  RX FIFO     │
│ (Phase 1)    │                  │ (Phase 1)    │
└──────┬───────┘                  └──────▲───────┘
       ▼                                 │
┌──────────────┐                  ┌──────────────┐
│  TX FSM      │                  │  RX FSM      │
│  Serializer  │                  │  16x Oversamp│
└──────┬───────┘                  └──────▲───────┘
       │                                 │
       ▼                                 │
   UART_TXD                          UART_RXD
```

### Module Specifications:
1. **Baud Rate Generator:** Fractional/integer divider generating 16× oversampling ticks for standards up to 921,600 baud.
2. **RX Receiver:** 16× oversampling FSM with 3-sample majority voting on middle samples (7, 8, 9) for line-noise rejection; writes to the RX FIFO.
3. **TX Transmitter:** Pulls data from the TX FIFO and frames START, 8 DATA bits, and STOP bit.
4. **AXI4-Lite Register Interface:**
   * `0x00` - `DATA_REG`: Write $\to$ TX FIFO; Read $\to$ RX FIFO.
   * `0x04` - `STATUS_REG`: TX Full/Empty, RX Full/Empty, Watermark levels.
   * `0x08` - `CTRL_REG`: FIFO software resets, loopback mode, interrupt enables.
   * `0x0C` - `BAUD_DIV_REG`: Clock divider register.
5. **Hardware Validation on KR260:** Connect to PMOD/Raspberry Pi header, verify bidirectional transfers via USB-UART FTDI cable.

---

## 7. Phase 3: RV32IM CPU & SoC Architecture

```mermaid
flowchart TD
    M1["3.1 RV32I Base Pipeline Core"] --> M2["3.2 RV32M Hardware Mul/Div Extension"]
    M2 --> M3["3.3 L1 I-Cache & AXI4 Burst Line-Fill Master"]
    M3 --> M4["3.4 Video Display Subsystem (Pmod VGA or DPDMA)"]
    M4 --> M5["3.5 Peripherals (Timer, Phase 2 UART, Interrupts)"]
    M5 --> M6["3.6 Bare-Metal doomgeneric Software Port"]
```

### 3.1 RV32I Base Integer Pipeline Core
* **Architecture:** Classic 5-stage RISC pipeline (**IF $\to$ ID $\to$ EX $\to$ MEM $\to$ WB**).
* **Datapath:** 32-bit Program Counter, 32-register Register File ($x_0 = 0$), ALU, Immediate Generator, Control Decoder.
* **Hazard & Forwarding Unit:**
  * Full data forwarding (EX/MEM and MEM/WB $\to$ EX).
  * Load-use hazard detection (single-cycle bubble insertion).
  * Branch resolution in EX stage with pipeline squash on mispredict.
* **Verification:** Run the official RISC-V architectural compliance test suite (`riscv-tests`).

### 3.2 RV32M Extension (Hardware Multiply & Divide)
* DOOM relies heavily on 16.16 fixed-point math (`fixed_t`) for rendering and physics; software multiplication/division would degrade framerates below 1 FPS.
* **Implementation:**
  * Map `MUL`, `MULH`, `MULHU`, `MULHSU` to UltraScale+ **DSP48E2** slices (1- or 2-cycle latency).
  * Implement iterative restoring/non-restoring or radix-4 divider for `DIV`, `DIVU`, `REM`, `REMU`.

### 3.3 DDR4 Memory Latency & L1 Instruction Caching

> [!WARNING]
> ### The DDR4 Interconnect Latency Penalty
> Connecting an uncached, single-beat AXI4-Lite master directly to the Zynq MPSoC `S_AXI_HP0_FPD` slave port encounters the AXI Interconnect, QoS scheduler, and DDR4 controller. 
> 
> A single-beat read incurs **30 to 50+ clock cycles of latency**. Without caching, instruction fetch stalls balloon the CPU's CPI from $\sim 1.2$ to $>40$, crippling DOOM.

#### Architectural Solution:
1. **Direct-Mapped L1 Instruction Cache (I-Cache):**
   * Size: 4 KB (or 8 KB), implemented in internal BRAM.
   * Line Size: 16 bytes (4 words) or 32 bytes (8 words).
   * 1-cycle hit latency to sustain 1 CPI instruction fetch.
2. **AXI4 Burst Line-Fill Engine:**
   * On a cache miss, issue an **INCR AXI4 burst read** (`ARLEN = 3` or `7`, 32-bit width) across `S_AXI_HP0_FPD`.
   * Sequential burst beats amortize memory latency over the entire cache line.
3. **Data Memory Path:**
   * Uncached AXI read/write channel for loads and stores (or simple write-through cache) to maintain straightforward coherency.

### 3.4 Video Display Subsystem (KR260 Hardware Realities)

> [!NOTE]
> ### KR260 DisplayPort Routing
> On the Kria KR260, the onboard DisplayPort connector is wired directly to the **Processing System (PS) GTR transceivers**, not to Programmable Logic (PL) I/O pins. To address this, two concrete hardware paths are defined:

#### Path A: Pure PL Video via Digilent Pmod VGA
* **Hardware:** Digilent Pmod VGA plugged into KR260 PMOD headers (J5/J6).
* **Architecture:**
  * 25.175 MHz pixel clock generator (640×480 @ 60 Hz standard).
  * CRT timing controller (`H_SYNC`, `V_SYNC`, `H_BLANK`, `V_BLANK`).
  * **Asynchronous Pixel Line FIFO:** Bridges the memory clock domain to the pixel clock domain.
  * Color Lookup Table (CLUT): 256 entries $\times$ 12-bit RGB converting DOOM's 8-bit palette indices to color.
  * Scan Doubler: Centers and upscales DOOM's native 320×200 resolution into 640×400 active video.

#### Path B: Shared DDR4 Framebuffer + PS DisplayPort DMA (DPDMA)
* **Hardware:** Onboard KR260 DisplayPort connector.
* **Architecture:**
  * CPU writes its $320 \times 200$ framebuffer into a reserved region in shared DDR4 memory.
  * A lightweight PS standalone firmware routine configures the Zynq MPSoC **DisplayPort Controller (DPDMA)** to scan out this memory region over the GTR transceivers at 60 Hz.

### 3.5 System Peripherals
1. **Timer (CLINT):** 64-bit microsecond counter. DOOM drives game mechanics at 35 Hz (`TICRATE = 35`).
2. **UART Console:** (Phase 2 core) Serial output for diagnostics and serial keyboard input.
3. **Interrupt Controller:** Simple prioritized interrupt controller for timer ticks and UART events.

---

## 8. Phase 4: Software Stack & Porting `doomgeneric`

DOOM will run **bare-metal** without an operating system:

1. **Toolchain:** `riscv32-unknown-elf-gcc`.
2. **Minimal C Runtime:** Custom `crt0.s` (sets stack pointer `sp`, zeroes `.bss`, jumps to `main`) and a lean `libc` stub.
3. **`doomgeneric` Porting Layer:**
   Implement the 5 core hardware callbacks:
   * `DG_Init()`: Initialize framebuffer address, timer, and UART registers.
   * `DG_DrawFrame()`: Blit the 320×200 8-bit framebuffer to hardware video display memory.
   * `DG_SleepMs(uint32_t ms)`: Spin-wait using the 64-bit hardware timer.
   * `DG_GetTicksMs()`: Query the hardware timer in milliseconds.
   * `DG_GetKey(int *pressed, unsigned char *key)`: Read scancodes from the Phase 2 UART RX FIFO.

---

## 9. Progress Tracking Checklist

### Phase 1: FIFOs & CDC
- [ ] 1.1 Pure Behavioral Synchronous FIFO (`sync_fifo.vhd`)
- [ ] 1.2 First-Word Fall-Through & Skid Buffer (`sync_fifo_fwft.vhd`, `skid_buffer.vhd`)
- [ ] 1.3 Asynchronous Dual-Clock FIFO (`async_fifo.vhd`)
- [ ] 1.4 Automated Verification Suite (`tb_fifo.vhd`)
- [ ] 1.5 Primitive Comparison & Vivado XDC Constraints

### Phase 2: AXI4-Lite UART Controller
- [ ] 2.1 Baud Rate Generator & 16x Oversampling RX FSM
- [ ] 2.2 Serializer TX FSM with Hardware FIFO
- [ ] 2.3 AXI4-Lite Register Slave Interface
- [ ] 2.4 Hardware Verification on KR260 via USB-UART

### Phase 3: RV32IM CPU & SoC
- [ ] 3.1 Single-Cycle RV32I Core & Architectural Tests
- [ ] 3.2 5-Stage Pipelined RV32I Core with Hazard Forwarding
- [ ] 3.3 RV32M DSP48E2 Multiply/Divide Unit
- [ ] 3.4 4 KB Direct-Mapped L1 I-Cache & AXI4 Burst Master
- [ ] 3.5 Interconnect to KR260 PS DDR4 (`S_AXI_HP0_FPD`)
- [ ] 3.6 Video Subsystem (Path A Pmod VGA or Path B PS DPDMA)
- [ ] 3.7 Timer & Interrupt Controller Integration

### Phase 4: Bare-Metal DOOM
- [ ] 4.1 Bare-metal C Runtime & Linker Script
- [ ] 4.2 UART `printf` Console & Input Bringup
- [ ] 4.3 Video Framebuffer Driver Verification
- [ ] 4.4 Port `doomgeneric` & Run DOOM at 35 FPS on KR260 Hardware
