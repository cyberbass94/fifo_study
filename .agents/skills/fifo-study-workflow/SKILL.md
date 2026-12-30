---
name: fifo-study-workflow
description: "Use when working on fifo_study KR260 FIFO, UART, AXI, video, or RISC-V RTL/bring-up tasks."
---

# fifo_study KR260 Workflow Helper (Antigravity)

Project: `sync_fifo` / `async_fifo` -> UART / AXI-Lite -> video IPs -> RV32I soft core -> `doomgeneric` on AMD Kria KR260 (K26 SOM, XCK26-SFVC784-2LV-C/I).

## Source of Truth
- **Master plan:** `kr260_custom_soc_roadmap.md` (repo root, rev2 — supersedes `ROADMAP_FIFO_TO_DOOM.md` as working plan; keep the old one for vision/methodology only).
- **Kickoff coding spec:** Section 6 of the roadmap (M1.2 `async_fifo`: entity, gray-pointer invariants, XDC recipe, TB contract).
- **Tool/extension status:** `docs/helper_tools.md`.
- **Session journal:** `docs/sessions/YYYY-MM-DD_<title>.md` (Obsidian frontmatter, `AGENTS.md` §5 format).
- **Obsidian vault sync:** Every new/updated markdown note in `docs/` or phase folders should mirror to `/mnt/c/Users/kylie/Desktop/personal_project1/personal_project1` (`docs/` -> `fifo_study/`, `docs/sessions/` -> `fifo_study/sessions/`, top-level folders mirror by path). User reads and edits notes in Obsidian; check for vault-side edits before reporting sync state. Every markdown doc written for the user must be Obsidian-styled (YAML frontmatter `date`/`tags`/`module`/`status`, `[[wikilinks]]`, `- [ ]` checkboxes, tables for verified facts, inline `<svg>` XML diagrams where helpful).
- **Board-doc research:** `references/board-docs-research.md` (schematic/datasheet lookups, pin verification, PDF recipes).
- **BD/bring-up pitfalls:** `references/vivado-bd-bringup-pitfalls.md` (reset tree, MMCM pre-lock, XDC pins, ILA triggering, wrapper ownership, `xsdb` de-isolation).

## Hard Rules (from AGENTS.md)
- **No unsolicited edits or git commits:** Never edit, overwrite, or create files without explicit user approval; never run `git commit` or `git push` unless explicitly ordered. Always present options with a `(Recommended)` pick.
- **User implements project code themselves:** The user writes RTL, testbenches, block designs, and board procedures themselves — the agent advises, explains, and reviews, and only writes code when explicitly asked. For user-written code, default to a clear problem list / explanation rather than offering to rewrite it unless asked.
- **Architectural / CDC reviews:** Use Antigravity's `invoke_subagent` (`TypeName="research"` or `"self"`, `Model="pro"` for deep/CDC/hardware-consequence reviews, `Model="inherit"` for routine checks) against the Reviewer Rubric in `AGENTS.md` — no need to spawn external `tmux` + `agy` CLI panes.
- **Explaining problems/review findings:** Produce plain-language, machine-level explanations: what GHDL/Vivado literally does to each line, what hardware it builds, jargon defined on first use, and concrete consequences.
- **Review mode:** When asked to review/check code or state, do direct code reading — do **not** run GHDL/compile checks unless explicitly asked.
- **Vivado IP behavior questions:** Answer from installed Vivado sources at `/mnt/c/AMDDesignTools/2025.2/data/ip/xilinx/<ip>/component.xml` and `hdl/*.vhd` (parameter defaults, port semantics).
- **Clock fact (verified 2026-12-27 after Phase 0 HW proof):** Raw PS `pl_clk0` runs at ~200 MHz (measured ~199.998 MHz) and is **STOPPED until the `xsdb` `psu_init` sequence runs**. The **100 MHz design clock is the `clk_wiz` divided output** — all divider/blink/timing math uses the `clk_wiz` output, never raw `pl_clk0`.
- **Session continuity:** When pausing mid-decision, write `docs/sessions/YYYY-MM-DD_<title>.md` with a "Next session: resume here" section. When answering "where was I?", cross-check file mtimes (`ls -lt`), `git status`, and recent session notes.

## Key Technical Pins
- **CDC constraints:** `set_max_delay -datapath_only` + `set_bus_skew` per crossing; NEVER combine with `set_clock_groups -asynchronous` (silently kills the skew bound). `ASYNC_REG` on 2-FF synchronizer pairs.
- **Video:** PL drives PS DP TX via native `dp_live_video_in_*`; DPDMA is fallback only. No PetaLinux as platform (R5#0 bare-metal stub).
- **AXI:** `S_AXI_HP0_FPD` non-coherent (PL->DDR); `M_AXI_HPM0_LPD` @ `0x8000_0000` (PS->PL regs).
- **KR260 user LEDs (verified in `phase0/TODO_phase0.md`):** UF1=`HPA14_P` -> pkg `F8`, bank 66 (`som240_1_d13`), active-high, drives DS7; UF2=`HPA14_N` -> `E8` -> DS8. Bank 66 `VCCO_HPA` is 1.0–1.8 V -> `IOSTANDARD` must be `LVCMOS18`, never `LVCMOS33` (which applies to PMOD/HDIO banks 43–45 only). PL programming via on-board FTDI USB JTAG/UART at CC J4 (micro-B).
- **Framebuffer:** Default `320x200 CMAP256` (`640x480 RGB565` doesn't fit K26 BRAM double-buffered).
- **RISC-V ISA:** Minimal `Zicsr` + trap subset so stock `riscv-tests` run (`rv32i_zicsr`).
- **Simulation:** GHDL `--std=08` primary sim; Verilator VHDL front end deliberately skipped.

## Environment
- **WSL2 Ubuntu 26.04:** `make`, `ghdl` (5.0.1), `gtkwave`, `git`, `tmux` installed. Vivado 2025.2 + Vitis on Windows at `/mnt/c/AMDDesignTools/2025.2/` (`hw_server`/`xsdb`/Vitis run there; no `usbipd`).
- **Pending tools (Phase 3/V6):** RISC-V `gcc` + `spike` + `riscv-tests`.
- **Filesystem:** Keep design tree on Linux FS, never under `/mnt/c`.
- **Editor:** VS Code via Remote-WSL (`~/.vscode-server/extensions`: TerosHDL, VaporView). VHDL format-on-save via TerosHDL configured in `.vscode/settings.json`.
- **PDF/board-doc research:** Use `/usr/bin/python3` (`pypdf` + `pymupdf` installed there). See `references/board-docs-research.md`.
