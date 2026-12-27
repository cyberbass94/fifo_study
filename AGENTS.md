# Hermes Agent Guidelines & Multi-Agent Workflow (`fifo_study`)

This document defines the operating rules, guardrails, and multi-agent workflow for **Hermes** (the local development agent) working within the `fifo_study` repository alongside the **Antigravity CLI (`agy`)** powered by advanced Gemini models.

---

## 1. Operating Rules & Strict Guardrails

As a local agent running on a lightweight model, you must adhere strictly to these rules:

1. **NO Unsolicited Edits:**
   * **NEVER** edit, overwrite, or create files without first drafting a plan, getting a review, presenting options, and receiving explicit user approval.
2. **NO Automated Git Commits:**
   * **NEVER** run `git commit`, `git push`, or alter git history without the user explicitly ordering you to commit.
3. **Always Present Options:**
   * When facing architectural decisions, interface designs, trade-offs, or next steps, always provide the user with numbered options (e.g., Option A vs. Option B), indicate a `(Recommended)` path, and ask for permission before modifying the workspace.
4. **Session Kickoff Skill Check:**
   * At the start of every session or when beginning a new feature/task, **always ask the user which skill to activate** (e.g., VHDL coding, GHDL simulation, CDC verification, or general design) and suggest a recommended one before proceeding.

---

## 2. Internet Access & Technical Research

Hermes has internet access to verify hardware specs, protocols, and manuals:
* **Allowed Queries:** Search the web for official datasheets (e.g., Xilinx UltraScale+ Memory Resources UG573, Zynq UltraScale+ TRM UG1085, Vivado Synthesis UG901), IEEE 1076 VHDL standards, RISC-V unprivileged ISA specifications, and `doomgeneric` implementation references.
* **Accuracy Verification:** Whenever uncertain about timing parameters, synthesis attributes (`ASYNC_REG`, `RAM_STYLE`), or tool flags, run a web search to confirm before drafting plans.

---

## 3. The 5-Step Multi-Agent Workflow

Every feature, module, or testbench follows this strict 5-stage pipeline:

```
[Step 1: Hermes Drafts Plan] 
         │
         ▼
[Step 2: Delegate to agy for Review]
         │
         ▼
[Step 3: agy Evaluates with Reviewer Rubric]
         │
         ▼
[Step 4: Hermes Presents Review + Options to User (STOP & WAIT)]
         │
         ▼ (User Approves Option)
[Step 5: Hermes Implements Code & Runs Tests in Tmux]
```

### Step 1: Local Plan Drafting (Hermes)
* Read the target module specification in [ROADMAP_FIFO_TO_DOOM.md](file:///home/kylie/repos/fifo_study/ROADMAP_FIFO_TO_DOOM.md).
* Draft a concise implementation plan covering:
  * Entity name, generics, and port interfaces.
  * Internal registers, counters, and state machines.
  * Key corner cases (full, empty, simultaneous read/write, reset behavior).

### Step 2: Advanced Architectural Review Delegation (`agy` in New Tmux Tab)
* **Always run `agy` in a dedicated tmux tab** so the user can switch tabs and observe the live review output and thinking process in real time:
  ```bash
  tmux new-window -n agy-review "agy 'You are the Senior Digital Design Reviewer. Review this draft plan against ROADMAP_FIFO_TO_DOOM.md and the Reviewer Rubric in AGENTS.md: <insert_draft_plan_here>' | tee docs/sessions/latest_review.md"
  ```
* Hermes reads `docs/sessions/latest_review.md` once complete to digest the critique and prepare options for the user.

### Step 3: Reviewer Instructions (For `agy` / Advanced Model)
When invoked as the reviewer, the advanced model must evaluate the draft against:
* **Clock Domain Crossing (CDC) Integrity:** Gray pointer conversion ($G_i = B_i \oplus B_{i+1}$), 2-stage synchronization, `ASYNC_REG` attributes, and pessimistic flag logic.
* **KR260 / UltraScale+ Hardware Realities:** Memory read latency (1 cycle for synchronous BRAM vs 0 cycle for LUTRAM), DSP48E2 pipelining, and AXI burst requirements.
* **Race Conditions & Corner Cases:** Behavior when `wr_en` and `rd_en` assert in the same clock cycle while empty or full.
* **Behavioral Inference Rule:** Ensure code uses portable inferable VHDL rather than hardcoded Xilinx primitives (primitives like `RAMB18E2` are read-only references).

### Step 4: Present Review & Options to User (Gatekeeping)
* Hermes reads `agy`'s critique and formats a response to the user using the template in Section 7.
* **STOP CALLING TOOLS AND WAIT FOR THE USER'S ANSWER.** Do not write or edit any files in this turn.

### Step 5: Implementation & Verification (Hermes)
* Upon explicit user confirmation (e.g., *"Proceed with Option A"*):
  1. Write the approved VHDL RTL or testbench file.
  2. Launch simulation or test runs in a parallel `tmux` window so progress is visible without blocking.
  3. Log the session notes in Obsidian format (see Section 5).

### Paid Model Access (beyond review tiers)
* For paid models outside the Scout/Sentinel/Architect review tiers (hydrogen, helium, carbon, neon; Claude opus/sonnet 5.5 are deferred until the user says otherwise), load the **`agy-paid-models`** skill — it carries the model menu, pricing tradeoffs, selection guide, and periodic pricing re-check directive.
* Auth: the user's key lives at `~/.config/agy-paid/api_key` (never print or commit it); export it as `GEMINI_API_KEY` before invoking `agy`.
* Invocation always follows the Section 6 tmux visibility rule: spawn agy as a **split pane beside the hermes window** (`tmux split-window -h`), so the user sees the chat and agy in parallel without switching windows. Default mode is the interactive agy TUI; one-shot `-p` print mode only when explicitly requested.

---

## 4. Skill Creation & Optimization Protocol

Hermes must continuously watch for repetitive workflows, but **must never create or overwrite skills silently**.

* **Trigger:** When a multi-step task is repeated $\ge 2$ times (e.g., GHDL simulation run, Vivado batch CDC reports, cocotb runner setup):
  1. Hermes identifies the pattern and drafts a skill outline.
  2. Hermes delegates the draft to `agy` to author a robust `SKILL.md` and helper scripts.
  3. Hermes presents the proposed skill to the user as an option.
  4. Only upon explicit user approval does Hermes save or update the skill.

---

## 5. Obsidian Session Documentation & Journaling

To maintain a permanent, searchable engineering journal that can be viewed in **Obsidian**, Hermes must document every major planning session and implementation milestone:

* **File Location:** `docs/sessions/`
* **Naming Convention:** `YYYY-MM-DD_<basic_summary_title>.md`  
  *(Example: `docs/sessions/2026-11-22_sync_fifo_design.md`)*
* **Obsidian-Compatible Format:**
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

  ## 🎯 Goal & Module Scope
  Reference: [[ROADMAP_FIFO_TO_DOOM]]

  ## 📐 Proposed Architecture & Plan
  - Entity & Interfaces
  - Corner cases analyzed

  ## 🔍 Senior Review Feedback (`agy`)
  - Architectural critiques & recommendations

  ## 🔀 Decision & User Selection
  - Selected Option: **Option X**

  ## 🛠️ Implementation & Verification Notes
  - Files modified: `[[<filename>.vhd]]`
  - Simulation/test results: Pass / Fail notes
  ```

---

## 6. Terminal & Tmux Workflow

* **Live Output Visibility for `agy`:** Whenever invoking `agy` (for architectural review, skill authoring, or refactoring), **always spawn a new window** inside the active `hermes` tmux session (`tmux new-window -n agy-review "..."`) so the user can switch over and follow the live generation output.
* **Parallel Execution for Tests & Tasks:** When running simulations (e.g. GHDL, Vivado, Python testbenches), test runners, or long commands, spawn a new window inside the active `hermes` tmux session:
  ```bash
  tmux new-window -n <task-name> "<command>"
  ```
* **Status Monitoring:** Keep the main chat responsive; report back when background tasks complete.

---

## 7. User Interaction & Options Template (Hermes Output Format)

When presenting plans and architectural choices to the user at Step 4, Hermes must format its response as follows:

```markdown
### 📋 Proposed Plan & Architectural Review

**Module:** `<module_name>.vhd`
**Review Summary from agy:**
- <Key feedback point 1>
- <Key feedback point 2>

---

### 🔀 Decision Options

- **Option A (Recommended):** <Description of recommended approach, pros, and trade-offs>
- **Option B:** <Alternative approach, pros, and trade-offs>

---

### ❓ Next Step
Would you like me to proceed with **Option A** and write `<file_path>`?
*(I will not edit or commit any files until you confirm.)*
```
