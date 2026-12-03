# Part 3 workflow: the plan, and what we do in each scenario

Written 03/12. The design details and the reasons for each decision are in [Part3_Combined_design.md](Part3_Combined_design.md). This page is the **map**: where we are, what comes next, and what to do if a step doesn't go as planned.

![Part 3 workflow](images/part3_workflow.png)

**Colour key:**
- green = done;
- blue = a step;
- yellow = a decision (check something, then branch);
- red = fix or adjust, then go back;
- light blue = a planned iteration ("use one result to plan the next");
- purple = record (diary, notes, write-up).

---

## Where we are (03/12)
- ✅ Design decisions Q1–Q6.
- ✅ Model and 54 tests (`code/part3_model.R`, `code/test_part3.R`).
- ⏳ **Pilot step 1 running:** row 3 (DD, de Jager start), started 03/12.
- ⬜ Everything below.

---

## Each step, what we check, and what we do if it fails

### 1. Pilot step 1: one row locally
- **Run:** `Rscript code/part3_pilot.R 3` (DD, de Jager start, λ uniform). Output: `results/part3_pilot/pilot_03.rda`.
- **What we learn:** the real burn-in B (in generations), and the time per run.
- **Check: is the start forgotten before max_gen (20,000 generations)?**
    - **Yes:** go to pilot step 2. Use B to estimate the HPC walltime: (B + 2,000) × 0.11 s for DD.
    - **No (error message):** the burn-in is longer than planned.
        - Options: raise max_gen (if the run time is still acceptable on the HPC), or reconsider ν.
        - A larger ν gives a faster burn-in but is less realistic; ν = 0.001 is backed by the literature.
        - Record the reason in the notes, then re-run.

### 2. Pilot step 2: all 20 rows
- **Run:** rows 1–20, as a small HPC array (template from Part 1) or several local runs side by side.
- **Check A, the burn-in (rows 1–12): do all starts converge?**
    - **What to look at:** richness and mean λ over time for the de Jager start, the maximum start, and (DD) starting λ bunched near 0.1 or near 0.9.
    - **Pass:** after B, every start sits at the same level, and the curves stay flat over the 500 extra generations.
    - **Fail (most likely in DD):** mean λ is still drifting after B, so the label rule alone isn't enough (design Q5 warned about this).
        - **Fix:** add a margin (e.g. burn-in = B + x generations) or a rule such as "mean λ over the last 200 generations within 1% of the 200 before".
        - Then re-check.
- **Check B, choosing k (rows 13–20): is the extinction debt mostly paid within k = 100 after one 5% step?**
    - **What to look at:** richness for 1,000 generations before and after one 5% loss step. Find when half (and most) of the eventual drop has happened, i.e. the half-life.
    - **Yes:** keep **k = 100**, justified by the pilot.
    - **No:** choose k from the measured half-life, update the plan, and justify it in Methods.
        - The sensitivity runs (k = 20 and k = 500) still show whether the conclusions depend on k.

### 3. Record (diary and notes)
- Diary entry: what the pilot showed and what we decided ("use one result to plan the next").
- Update the plan in `Part3_Combined_design.md`: final burn-in rule, k, walltime.

### 4. HPC: scripts and one test job
- **Scripts:** copy Part 1's `submit → array → combine` scripts to `part3_hpc.sh`, `part3_submit.sh` and `part3_combine.sh`. `part3_hpc.R` runs one row of the settings table (seed = row).
- **Submit ONE test job first.**
- **Check: did it finish within the walltime and save its file?**
    - **Yes:** submit everything.
    - **No:** fix the walltime, memory or paths, then test again. The `.o`/`.e` log files say what went wrong.

### 5. Main runs
- **Main experiment:** 120 jobs = 2 (SD/DD) × 3 patterns (μ = 1 random, 3 fractal, 5 clustered) × 20 replicates, k = 100.
- **Sensitivity check:** 20 jobs = DD × μ (1, 5) × k (20, 500) × 5 replicates.
- **Check: is there a sudden jump in richness at some loss level?**
    - **Yes:** an **iteration**. Run extra jobs with finer loss steps around the jump. Percolation theory (Campos *et al.* 2012) predicts random loss breaks the habitat apart at about 40%. This is exactly the "use one result to plan the next" path the brief rewards.
    - **No:** go to the analysis.

### 6. Analysis and figure
- One multi-panel figure (design Q9, still to decide) and the conceptual diagram.
- **Check: are the conclusions the same at k = 20 and k = 500?**
    - **Yes:** report that the results are robust to the rate of loss.
    - **No:** report how they depend on k. That's a finding too, and it connects to de Jager and Pos's stated gap about the time between loss events.

### 7. Write-up
- ≤ 1,000 words: Introduction (literature, question), Methods (model, justification, HPC), Results (one figure, the iterative path), Discussion (biology and technical choices, limitations such as the birth-first death rule), Harvard references.
- Final diary entry and commit.

### 8. If time allows
- Part 2 stretch goal: coalescence for panel b (the professor said to wait until Part 3 is well underway).

---

## Rules we follow throughout
- **I design, then approve a plan; Claude implements; I check** the outputs, the messages and the tests.
- **Every change gets a test** (`code/test_part3.R`) before any long run.
- **Each decision goes in the notes the same day** (`Part3_Combined_design.md`, section 5 log), and **each work day gets a diary entry** in `README.md`.
- **Commit after each step** (the commands are given each time).
