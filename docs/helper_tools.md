# Helper Tools & Extensions — fifo_study / KR260

Audited 2026-12-05 on this machine (WSL2 Ubuntu 26.04, 12 cores / 15 GB RAM,
Windows host with AMD Design Tools). Legend: ✅ installed & verified ·
📦 install recommended · ⏳ later phase · ⛔ deliberately skipped.

## 1. Already installed (verified)

| Tool | Where | Notes |
|---|---|---|
| ✅ agy CLI 1.5.24 | WSL (`/snap/bin/agy`) | Antigravity reviews; run in dedicated tmux window per AGENTS.md |
| ✅ tmux | WSL | Required by AGENTS.md for agy + long sims |
| ✅ git | WSL | Repo at `~/repos/fifo_study` |
| ✅ Vivado 2025.2 + Vitis | Windows `/mnt/c/AMDDesignTools/2025.2/` | `hw_server`, `xsdb`, Vitis all live here; 2025.2 supports VHDL-2008 + K26/KR260 |
| ✅ Obsidian journal | `docs/sessions/` | Session notes per AGENTS.md §5 |

## 2. Install in WSL now (apt — candidates verified present)

```bash
sudo apt install make ghdl-gcc gtkwave
```

| Tool | apt candidate | Why |
|---|---|---|
| 📦 make 4.4.1 | `make` | Plan's `make sim` template is the run-script pattern for all TBs |
| 📦 ghdl-gcc 5.0.1 | `ghdl-gcc` | Primary VHDL sim; `--std=08` (plan item V7); emits GHW waveforms |
| 📦 gtkwave 3.3.126 | `gtkwave` | Waveform viewer; runs under WSLg on Windows 11 |
| 📦 yosys (optional) | `yosys` | Quick synth sanity + TerosHDL schematic/FSM backend |

## 3. RISC-V toolchain (Phase 3 / week-1 item V6)

| Tool | How | Notes |
|---|---|---|
| ⏳ riscv32-unknown-elf-gcc | riscv-collab release tarball (preferred) or `apt gcc-riscv64-unknown-elf` with `-march=rv32ima -mabi=ilp32` | Plan V6 prefers the tarball for clean rv32ima/ilp32 |
| ⏳ spike (riscv-isa-sim) | CMake build | Proves the ELF/tohost harness before GHDL runs (D1/V6) |
| ⏳ riscv-tests | git clone | Pin the revision (D1); stock `rv32ui`/`rv32um` suites |

## 4. Editor / IDE extensions (VS Code — official Marketplace; user switched from Antigravity IDE 2026-12-05)

| Extension | Marketplace ID | What it gives you | Priority |
|---|---|---|---|
| 📦 **TerosHDL** | `teros-technology.teroshdl` | The big one for VHDL: GHDL analyze/elab/run integration, state-machine viewer, VHDL documentation generator, snippets, waveform launch (GTKWave/VaporView) | High — install first |
| 📦 **VaporView** | `lramseyer.vaporview` | Waveforms inside the editor; native VCD/FST/GHW (GHW = GHDL's native dump format); pairs with TerosHDL "Open Waveform" | High |
| 📦 **Surfer** | — (standalone app / web) | Modern waveform viewer (VCD/FST/GHW, fast on big dumps); web version at app.surfer-project.org; also client-server (`surver`) for remote dumps | Medium |
| ⛔→optional **Antigravity for VS Code** | search "Google Antigravity" (publisher: Google) | Only if you want the agy agent panel inside VS Code; the agy CLI in tmux already covers reviews per AGENTS.md | Optional |

Note: with VS Code everything installs from the official Marketplace — no Open VSX caveats.

## 5. Board side (Windows — already installed, no extra tools needed)

- Vivado `hw_server` → Program Device (Phase 0 / V4 gate)
- Vitis `xsdb` → `psu_init.tcl`, `mrd`/`mwr` (magic reg @ `0x8000_0000`), `dow` (ELF/WAD into DDR)
- ⛔ `usbipd` NOT needed — plan §9 keeps JTAG fully on Windows.

## 6. Deliberately skipped (with reasons)

- ⛔ **Verilator** — plan V7: its VHDL front end is not production-grade; GHDL is primary.
- ⛔ **cocotb / VUnit** — GHDL self-checking TBs per plan §6 contract are sufficient; revisit only if TB complexity explodes.
- ⛔ **PetaLinux** — rejected as platform (plan §9 decision 1); at most the `xmutil load-bit` last-resort loader (V4 fallback c).

## Suggested first actions

1. `sudo apt install make ghdl-gcc gtkwave` (unblocks M1.1/M1.2 sim proofs).
2. Install TerosHDL + VaporView in VS Code (Marketplace); point TerosHDL's simulator at `ghdl`.
3. Phase 0 on Windows: Vivado blink+ILA+magic-register project, then the
   `xsdb` loop (V4) — record the init checklist per M0.1.
