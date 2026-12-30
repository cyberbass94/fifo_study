# Agent Guidelines & Multi-Agent Workflow (`fifo_study`)

This document defines the operating rules, guardrails, and review workflow for **Antigravity** (and any local/subagent assistant) working within the `fifo_study` repository.

---

## 1. Operating Rules & Strict Guardrails

1. **NO Unsolicited Edits:**
   * **NEVER** edit, overwrite, or create project files without first drafting a plan, presenting options, and receiving explicit user approval.
2. **NO Automated Git Commits:**
   * **NEVER** run `git commit`, `git push`, or alter git history without the user explicitly ordering you to commit.
3. **User Implements Project Code:**
   * The user writes all RTL, testbenches, block designs, and board procedures themselves unless they explicitly ask the agent to write code. For user-written code, default to a clear problem list and plain-language ("machine-level") explanation of what GHDL/Vivado does to each line.
4. **Review Mode Discipline:**
   * When asked to review or check code/state, do direct code reading — do **not** run GHDL/compile checks unless explicitly asked.
5. **Always Present Options:**
   * When facing architectural decisions, interface designs, trade-offs, or next steps, present numbered/lettered options, mark a `(Recommended)` path, and ask for permission before modifying the workspace.
6. **Skills Discovery:**
   * Project skills live in `.agents/skills/` (`fifo-study-workflow`, `plan-review-implement`). Load `fifo-study-workflow` when working on KR260 RTL, simulation, or bring-up tasks.

---

## 2. Technical Research & Hardware Verification

* **Official Documentation:** Use `search_web` when verifying Xilinx/AMD specs (e.g., UltraScale+ Memory Resources UG573, Zynq UltraScale+ TRM UG1085, Vivado Synthesis UG901), IEEE 1076 VHDL standards, RISC-V unprivileged ISA specs, and `doomgeneric` references.
* **Installed Vivado IP Sources:** Answer Vivado IP behavior questions directly from `/mnt/c/AMDDesignTools/2025.2/data/ip/xilinx/<ip>/component.xml` and `hdl/*.vhd`.
* **Board Pin / Net Verification:** Follow the three-source rule (`board_resources/kr260_schematic.pdf`, `board_resources/Kria_K26_SOM_Rev1.xdc`, DS987) before constraining pins.
* **Verified KR260 Baseline:**
  * Master roadmap: `kr260_custom_soc_roadmap.md` (rev2 — supersedes `ROADMAP_FIFO_TO_DOOM.md` as the working plan).
  * `pl_clk0` runs at ~200 MHz (measured ~199.998 MHz) and is **STOPPED until the `xsdb` `psu_init` de-isolation sequence runs** (`phase0/TODO_phase0.md`). The 100 MHz design clock is the `clk_wiz` output.
  * User LEDs: `UF1` = `F8` (`som240_1_d13`, bank 66, `LVCMOS18`, active-high); `UF2` = `E8` (`LVCMOS18`). Never use `LVCMOS33` on bank 66.

---

## 3. Multi-Agent Review Workflow

```
[Step 1: Draft Plan]
         │
         ▼
[Step 2: Architectural Review (invoke_subagent)]
         │
         ▼
[Step 3: Evaluate Against Reviewer Rubric]
         │
         ▼
[Step 4: Present Review + Options to User (STOP & WAIT)]
         │
         ▼ (User Approves Option)
[Step 5: User Implements (or Agent Edits if Asked) & Verify]
```

### Step 1: Plan Drafting
* Read the target module specification in `kr260_custom_soc_roadmap.md` and the active phase `TODO_phase*.md`.
* Draft a concise implementation plan covering entity generics/ports, internal registers/counters/FSMs, and corner cases (full, empty, simultaneous read/write, reset behavior).

### Step 2: Architectural Review (`invoke_subagent`)
* For CDC, clocking, or KR260 hardware-consequence decisions, delegate an independent review pass via `invoke_subagent` (`TypeName="research"` or `"self"`, `Model="pro"` for deep reviews, `Model="inherit"` for routine checks).
* When using external `agy` CLI in `tmux` manually, spawn a parallel split pane (`tmux split-window -h`) and tee output to a dated log under `docs/sessions/`.

### Step 3: Reviewer Rubric
Evaluate plans and RTL against:
* **Clock Domain Crossing (CDC) Integrity:** Gray pointer conversion ($G_i = B_i \oplus B_{i+1}$), 2-stage synchronization, `ASYNC_REG` attributes, `set_max_delay -datapath_only` + `set_bus_skew` (never `set_clock_groups -asynchronous`), and pessimistic flag logic.
* **KR260 / UltraScale+ Hardware Realities:** BRAM 1-cycle synchronous read latency, no bulk reset on inferred RAM arrays, `clk_wiz/locked` -> `proc_sys_reset/dcm_locked`, and AXI SmartConnect reset/burst rules.
* **Race Conditions & Corner Cases:** Simultaneous `wr_en` and `rd_en` when empty, full, or 1-from-full/empty.
* **Behavioral Inference Rule:** Portable inferable VHDL rather than hardcoded Xilinx primitives (root `*.vhd` files are read-only reference material).

### Step 4: Present Review & Options (Gatekeeping)
* Format the plan/review clearly with options (Section 5) and **stop calling tools** to wait for user confirmation before editing files.

### Step 5: Implementation & Verification
* Upon user confirmation (or when the user implements and asks for verification):
  1. Run GHDL `--std=08` analysis/elaboration/simulation when requested (keep long runs non-blocking).
  2. Document milestone decisions and results in Obsidian format (`docs/sessions/`).

---

## 4. Obsidian Session Documentation & Vault Sync

Document major planning sessions and implementation milestones under `docs/sessions/YYYY-MM-DD_<basic_summary_title>.md` and mirror synced docs/sessions to the Obsidian vault (`/mnt/c/Users/kylie/Desktop/personal_project1/personal_project1`):

```markdown
---
date: YYYY-MM-DD
tags:
  - digital-design
  - kr260
  - vhd
module: <target_module>
status: in-progress | completed
---

# Session: <Summary Title>

## Goal & Module Scope
Reference: [[kr260_custom_soc_roadmap]]

## Proposed Architecture & Plan
- Entity & Interfaces
- Corner cases analyzed

## Review Feedback
- Architectural critiques & recommendations

## Decision & User Selection
- Selected Option: **Option X**

## Implementation & Verification Notes
- Files modified: `[[<filename>.vhd]]`
- Simulation/test results: Pass / Fail notes
```

---

## 5. User Interaction & Options Template

When presenting plans and architectural choices at Step 4:

```markdown
### Proposed Plan & Architectural Review

**Module:** `<module_name>.vhd`
**Review Summary:**
- <Key feedback point 1>
- <Key feedback point 2>

---

### Decision Options

- **Option A (Recommended):** <Description, pros, and trade-offs>
- **Option B:** <Alternative approach, pros, and trade-offs>

---

### Next Step
Would you like me to proceed with **Option A**?
*(I will not edit or commit any files until you confirm.)*
```
