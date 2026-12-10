# Scientific Computing and Simulation for Ecology and Evolution

Coursework repository for the 2026 Scientific Computing in Ecology & Evolution module (Imperial College London).

## Structure
- `code/` – R scripts (run with the project root as the working directory)
- `results/` – generated figures and output files
- `sandbox/` – scratch/testing area
- `notes/` – lecture notes

## Part 1 code at a glance
Full description of every script and output: [`code/Part1_README.md`](code/Part1_README.md). HPC how-to: [`notes/Part1_HPC_workflow.md`](notes/Part1_HPC_workflow.md).

**Rebuild the Part 1 figure** (laptop, from the project root): `Rscript code/part1_run_all.R` → `results/part1_figure.pdf`

| Script | What it does |
|---|---|
| `code/Demographic.R` | Deterministic and stochastic model functions (provided, bugs fixed) |
| `code/demographic_parameters.R` | Default matrices, clutch distribution, `state_initialise_adult()` |
| `code/test_demographic.R` | 10 unit tests for the model |
| `code/part1_panel_a.R` | Panel a: 24-month runs from 100 and 10 adults → `results/part1_panel_a.rda` |
| `code/part1_submit.sh` | HPC: submits the 20 simulation jobs + the combine job (`bash`, on the HPC) |
| `code/part1_hpc.sh` | PBS array job script (20 jobs) |
| `code/part1_hpc.R` | One HPC job: seed = job number, 40 sims × 4 sizes × 120 months → `results/part1_hpc/part1_hpc_<i>.rda` |
| `code/part1_combine.sh` | PBS job run after all 20 succeed: tidies logs, runs panel b and the figure |
| `code/part1_panel_b.R` | Pools the 20 HPC files → P(extinction) + 95% CI → `results/part1_panel_b_summary.rda` |
| `code/part1_plot_functions.R` | Shared plotting functions for panels a and b |
| `code/part1_figure.R` | Final two-panel figure → `results/part1_figure.pdf` |
| `code/part1_run_all.R` | Runs panel a → panel b → figure in order (laptop) |

## Coursework overview
| Part | Task | Report | HPC? |
|---|---|---|---|
| 1 | Stochastic vs deterministic demographic population model | 1 two-panel figure, 100-word caption, ≤150 words | Yes (panel b) |
| 2 | Neutral model of an ecological community (own code, runs in ≤1 min) | 1 two-panel figure, 100-word caption, ≤150 words | No |
| 3 | Microproject: individual-based model of community assembly | ≤1000 words, conceptual diagram + multi-panel figure | Yes |

## Three-week plan
Timetabled sessions are from the module schedule; targets are my own plan and will be revised (changes are explained in the diary).

### Week 8 (16–20 Nov) – Part 1
| Date | Sessions | Target |
|---|---|---|
| Mon 16/11 | Lectures: introduction, matrix population models; distributed computing; coding skills | Set up repo, lecture notes, read `Demographic.R` |
| Tue 17/11 | – | First diary entry, find default parameters, fix bugs in `Demographic.R` |
| Wed 18/11 | Drop-in; lectures: applications of matrix models, neutral theory | Tests for the model; panel a (local run) |
| Thu 19/11 | Drop-in; lecture: applications of neutral theory; lab | Panel b script tested locally (seeds, RDA output) |
| Fri 20/11 | – | Submit Part 1 HPC array job (20 jobs × 40 sims per size) |

### Week 9 (23–27 Nov) – Part 1 finish, Part 2, Part 3 idea
| Date | Sessions | Target |
|---|---|---|
| Mon 23/11 | Drop-in; lecture: microproject intro; lab; project ideas brainstorm | Analyse HPC results, panel b; start Part 2 functions |
| Tue 24/11 | – | Part 2: neutral step / generation / octave functions + tests |
| Wed 25/11 | – | Part 2 figure, check it runs in <1 min with varied parameters |
| Thu 26/11 | Drop-in; lecture: coalescence; peer feedback | Part 3 literature review and question; Part 2 stretch (coalescence)? |
| Fri 27/11 | Drop-in; lecture: database and web app; lab | Part 3 model design + conceptual diagram |

### Week 10 (30 Nov – 4 Dec) – Part 3 and write-up
| Date | Sessions | Target |
|---|---|---|
| Mon 30/11 | Drop-in; peer feedback; lab | Part 3 model coded and tested locally |
| Tue 01/12 | – | Part 3 HPC runs |
| Wed 02/12 | – | Analyse Part 3, plan next iteration |
| Thu 03/12 | Lab | Part 3 figure; write report |
| Fri 04/12 | Lab | Final checks (repo runs from root, .e/.o files pushed, PDF submitted) |

## Development diary
Entries are added in chronological order and pushed immediately; earlier entries are never edited (changes of view get a new entry).

### 2026-11-17 11:15 – Getting started with Part 1

**What I did so far.** Yesterday (16/11) I attended the introduction and matrix population model lectures, set up this repository and wrote lecture notes (`notes/`). I read through the provided `code/Demographic.R` to understand how the model works.

**How the model works.** The population is split into life stages; in every matrix, columns are the current stage and rows the next stage. The deterministic model multiplies the state vector by the projection matrix each step. The stochastic model splits the projection matrix into a growth matrix (survival/maturation, applied with a multinomial draw per stage, death = 1 − column sum) and a reproduction matrix (each adult reproduces with probability *rate / mean clutch size*, then a clutch size is drawn from a clutch distribution). This keeps the stochastic mean equal to the deterministic model.

**Problems found in the code.**
- `survival_maturation()` calls `sum_vect()`, which is not defined, so the stochastic model crashes.
- `multinomial()` uses `rmultinom(n = 11, ...)` but only uses the first draw (`n = 1` is enough, and extra draws waste random numbers).
- `multinomial()` only prints a warning if probabilities sum to >1 instead of stopping.
- The final `if` block in `stochastic_simulation()` does nothing.
- No default parameters (projection/growth/reproduction matrices, clutch distribution) are in the file.

**Plan.**
1. Find the default parameters for the provided code.
2. Fix the bugs above and write tests: deterministic step matches a hand-calculated matrix multiplication; `multinomial()` returns whole numbers summing to ≤ the pool; fixed seed gives identical stochastic output; the mean of many stochastic runs is close to the deterministic run.
3. Panel a locally: 24 steps, 100 vs 10 adults, deterministic (solid) and stochastic (dashed) on a log scale.
4. Panel b: a script using `PBS_ARRAY_INDEX` as the seed, running 40 simulations per initial size (3, 10, 30, 100) for 120 steps, saving to RDA. Test locally before HPC.

**Predictions.**
- Stochastic runs will scatter around the deterministic line, with more relative spread for 10 adults than for 100.
- Some runs starting from 10 adults may go extinct even if the deterministic model grows.
- Extinction probability will decrease as initial population size increases (highest for 3, close to 0 for 100).

**AI use.** I used Claude Code to turn the lecture slides into structured notes, explain eigenvalues/eigenvectors with a worked example, add documentation comments to each function in `Demographic.R`, and help spot bugs in the code. I checked its worked examples by running them in R. I want to write the fixes and tests myself with AI help, rather than having it write them for me.

### 2026-11-19 15:14 – Bug fixes, default parameters and unit tests for Part 1

**What I did since the last entry.** Lectures on 18/11 (applications of matrix models, neutral theory) and today (applications of neutral theory); lecture notes in `notes/Populations.md` and `notes/Communities.md`. For Part 1 I fixed the bugs listed on 17/11, added a parameters file and wrote unit tests. I also wrote study notes on how the model works (`notes/Part1_Demographic_model.md`, with figures made by `notes/images/make_part1_figures.R`).

**Bug fixes in `code/Demographic.R`.**
- `multinomial()` now calls `stop()` if the probabilities sum to more than 1 (it used to print a warning and carry on).
- `rmultinom(n = 11, ...)` changed to `n = 1`, because only the first draw was used.
- `survival_maturation()`: replaced the undefined `sum_vect()` with `new_state <- new_state + individuals_count`. The stochastic model no longer crashes.
- Removed the `if` block at the end of `stochastic_simulation()`, which did nothing.

**Default parameters (`code/demographic_parameters.R`).
- Growth matrix (columns = from, rows = to):
  - stage 1: stay 0.1, move on 0.5
  - stage 2: stay 0.4, move on 0.4
  - stage 3: stay 0.7, move on 0.25
  - adults: stay 0.4

  Death is 1 − column sum: 0.4, 0.2, 0.05 and 0.6. The worksheet's printed matrix says 0.2 at [4,3], but its R code uses 0.25. I used 0.25.
- Reproduction matrix: 2.6 babies per adult per month (entry [1,4]).
- Projection matrix = growth + reproduction. Its dominant eigenvalue is ≈ 1.039, so the deterministic population should grow by about 3.9% a month in the long run.
- Clutch distribution for sizes 1–9: 0.06, 0.08, 0.13, 0.15, 0.16, 0.18, 0.15, 0.06, 0.03. The mean clutch is 4.89, so in the stochastic model each adult breeds with probability 2.6 / 4.89 ≈ 0.532.
- `state_initialise_adult(num_stages, initial_size)` puts all individuals in the adult stage, as Part 1 requires.

**Tests (`code/test_demographic.R`, testthat).** Each test has a comment saying what it checks and why. The model is random, so the tests check things that must always hold, reproducibility with a fixed seed, and that averages match the deterministic model:
1. Parameters are valid: growth matrix columns sum to ≤ 1, the clutch distribution sums to 1, and the recruitment probability is ≤ 1.
2. `state_initialise_adult(4, 100)` gives (0, 0, 0, 100).
3. One deterministic step from 100 adults gives (260, 0, 0, 40), matching the hand calculation.
4. A 24-step deterministic run returns 25 values, starting at 100, with 300 at time 1.
5. `multinomial()` gives whole, non-negative numbers that never add up to more than the pool, over 200 runs. It also handles a pool of 0 and probabilities (1, 0), and errors when the probabilities sum to more than 1.
6. `survival_maturation()` never creates individuals: total ≤ 40 when starting from 10 per stage, over 200 runs.
7. `random_draw()` only returns clutch sizes 1–9.
8. The same seed gives identical stochastic runs. This matters for HPC seeds.
9. Extinction is permanent: once a run hits 0 it stays at 0 (100 runs from 3 adults).
10. The mean of 2000 stochastic runs is within 5% of the deterministic run, for 5 months from 100 adults.

Output of `Rscript code/test_demographic.R` (run from the project root), all 10 tests passing:
```
Test passed with 3 successes 😸.
Test passed with 2 successes 🌈.
Test passed with 1 success 🥳.
Test passed with 3 successes 🎉.
Test passed with 603 successes 🥇.
Test passed with 400 successes 😀.
Test passed with 1 success 🥇.
Test passed with 2 successes 🎉.
Test passed with 38 successes 🌈.
Test passed with 1 success 🌈.
```
The success counts are the number of `expect_*()` checks inside each test. For example, test 5 is 3 checks × 200 runs plus 3 special cases = 603. Test 9 has a variable count because it only checks runs that went extinct: 38 of the 100 runs from 3 adults did.

**Quick check run.** From 100 adults over 24 months (seed 1):
- deterministic: 100, 300, 276, 230, 195, … 449, 466
- stochastic: 100, 295, 264, 204, 178, … 294, 350

Both have the same shape: a jump as the adults breed, a dip as the babies die and the adults age out, then growth. The stochastic run wanders around the deterministic one, as predicted on 17/11.

**Problem.** Running `source("code/test_demographic.R")` in RStudio first failed with `cannot open file 'code/Demographic.R'`, because RStudio's working directory wasn't the project root. I added `SCSE.Rproj` so that opening the project in RStudio sets the working directory to the root. This is what the brief requires anyway.

**Change to the plan.** I'm about a day behind: panel a was planned for 18/11. Fixing the bugs, finding the parameters and understanding the model properly took longer than expected. Next: write the panel a script (local), then the panel b HPC script, testing it locally before submitting. The predictions from 17/11 still stand.

**AI use.** I used Claude Code to:
- find the 2024 parameters in the MQB repo and explain where 4.89 and the 53% come from
- help write the fixes and the tests, and add a "what/why" comment to each test
- explain the stochastic model with worked examples and figures
- turn lecture slides 3–5 into notes

I ran the tests and the example simulations myself to check the results. Useful prompts: "explain each test as a comment as it comes"; "where is the 53% coming from?".

### 2026-11-23 15:34 – Part 1 panel a, HPC run and final figure

**What I did since the last entry.** On 19/11 I wrote and tested the panel a script (`code/part1_panel_a.R`) and the panel b HPC scripts (`code/part1_hpc.sh`, `code/part1_hpc.R`), plus the script that analyses their output (`code/part1_panel_b.R`). I tested them locally first: with no `PBS_ARRAY_INDEX` set, `part1_hpc.R` runs as job 1 and saves to `sandbox/part1_hpc_test/`, so test output never mixes with real results. Today (23/11) I ran the simulations on the Imperial HPC (CX3), analysed them and made the final two-panel figure.

**Panel a.** 24 months from 100 adults (red) and 10 adults (blue): one deterministic run (solid) and 5 stochastic runs (dashed) for each, seed 2026, log y axis. As predicted on 17/11, the stochastic runs scatter around the deterministic line, with much more relative spread from 10 adults. One run from 10 adults fell to a single individual by month 24.

**HPC run (job 3055970).**
- Array job of 20 jobs (`#PBS -J 1-20`). Each job uses its job number as its seed and runs 40 simulations × 4 initial sizes (3, 10, 30, 100 adults) × 120 months, so there are 800 simulations per size in total.
- All 20 `.e` files are empty, and each job took 13–25 s.
- The `.o`/`.e` files are in `results/part1_hpc/logs/`, and the raw results are in `results/part1_hpc/part1_hpc_<i>.rda`.

**Panel b results** (P(extinction) after 120 months, exact 95% binomial CI):

| Initial adults | Extinct / 800 | P(extinction) | 95% CI |
|---|---|---|---|
| 3 | 325 | 0.406 | 0.372–0.441 |
| 10 | 50 | 0.063 | 0.047–0.082 |
| 30 | 1 | 0.001 | 0.000–0.007 |
| 100 | 0 | 0.000 | 0.000–0.005 |

The 17/11 predictions held: extinction risk falls steeply with initial size, it's highest for 3 adults and essentially 0 for 100. Some runs from 10 adults went extinct even though the deterministic model grows (λ ≈ 1.039). Extinction risk drops by roughly an order of magnitude between 3 and 10 adults, which fits demographic stochasticity mattering mainly in small populations.

**Reproducibility check.** I reran job 7 on the laptop (`PBS_ARRAY_INDEX=7`) and compared it with the HPC file. The `extinct` table was identical (`identical()` = TRUE), so the seeds work as intended.

**Final figure.** `code/part1_figure.R` puts panels a and b side by side in `results/part1_figure.pdf`, with bold a/b labels. The plotting functions are now in `code/part1_plot_functions.R`, so the preview PDFs and the final figure are drawn by the same code. I first removed the panel titles, because captions usually do that job in papers, then put them back. I still need to decide on this for the final report. I also widened panel b's x range and tidied the panel a legend, because value labels were being cut off. `code/part1_run_all.R` rebuilds panel a → panel b → figure with one command.

**Automating the HPC side for Part 3.** `code/part1_submit.sh` submits the 20 jobs and then `code/part1_combine.sh` with `qsub -W depend=afterok:<array ID>`. PBS holds the combine job until all 20 jobs have succeeded, then the combine job tidies the logs and makes panel b and the figure. So far this has only been dry-run tested with a fake `qsub` on the laptop. I'll test it for real in Part 3. Every script is described in `code/Part1_README.md`, and the HPC workflow is in `notes/Part1_HPC_workflow.md`.

**Problems.**
- `part1_panel_b.R` stopped with `No part1_hpc_<i>.rda files found`, because the HPC hadn't run yet. The scripts weren't on GitHub either, because they were never committed.
- `git clone` on the HPC failed with `Permission denied (publickey)`. The SSH key on my GitHub account was my laptop's. I made a separate key on the HPC with `ssh-keygen` and added it to GitHub.
- The terminal stopped accepting input after `module avail` (a pager or frozen session). I opened a new terminal and logged in again.
- Plain `qstat` lists every user's jobs, so I use `qstat -u nee26 -t` instead. I also checked `results/` before any job had finished, so I learned to wait for status `X`.
- I first ran HPC commands on the laptop by mistake. I now check the prompt before typing.

**Change to the plan.** The HPC submission was planned for Fri 20/11 and happened on Mon 23/11, so I'm about 3 days behind the original plan for Part 1. Part 1 now only needs the caption and the 150 words. Next: Part 2 functions (planned for 24/11).

**AI use.** I used Claude Code to:
- explain the HPC workflow step by step: SSH keys, git between laptop and HPC, `qsub`/`qstat`, array jobs and `afterok` dependencies
- debug the problems above
- combine the panels into one figure and fix the clipped labels
- write the run-all and submit/combine scripts, the HPC notes and the script overview

I ran every command on the HPC myself and checked the results (`.e` files, the numbers, the rendered figure). Useful prompts: "explain to me how this code is running from top to bottom"; "how does the overall HPC know when the jobs are done?".

### 2026-11-29 18:50 – Part 1 tweaks, coalescence lecture, Part 2 design and first functions

**What I did since the last entry.**
- **Part 1 (23/11):**
    - Panel b's y axis now runs from 0 to 0.5 instead of 0 to 1. The highest upper CI is 0.44, so nothing is cut off.
    - I removed the "800 stochastic simulations per initial size" subtitle. The number of simulations has to go in the caption instead.
    - Only the plot had changed, so I redrew it from the saved results without rerunning the HPC.
- **Working directory problem (Part 1).** Sourcing `code/part1_run_all.R` from R gave `Found 0 HPC result files`, even though all 20 files were there. My R session's working directory wasn't the project root, so the relative path `results/part1_hpc` pointed at the wrong folder. Every Part 1 script (and the Part 2 script) now moves to the project root itself, so it can be run from any directory. I tested this by running the scripts from `/`.
- **Lecture 7, coalescence (26/11):** notes with worked examples and figures in `notes/Coalescence.md`. It took me several attempts to understand. What finally worked was a 4-individual example read forwards and then backwards. Key points for Part 2:
    - Coalescence produces an *equilibrium snapshot* without a burn-in, so it could make panel b (the stretch goal) but not panel a.
    - It gives a check: the expected equilibrium richness for J = 100, ν = 0.1 is about 25.9.
- **Part 2 planning (27/11):** compiled everything relevant from the brief and lectures into `notes/Part2_Neutral_model.md`, with 17 design questions to answer before coding.

**Part 2 design decisions** (questions 1–11; reasoning in section 8b of `notes/Part2_Neutral_model.md`):

| Question | Decision |
|---|---|
| Q1 new species labels | A counter `next_label` that only goes up, starting at J + 1. Rejected "biggest label + 1", because it can reuse an extinct species' label. |
| Q2 richness | The number of *different* labels. (I first said "how many are repeated", but that's abundance, not richness.) |
| Q3 choosing the parent | Pick a random **position** other than the dead one, not a random species label. Picking labels would make rare species reproduce too often. |
| Q4 odd J | J/2 steps rounded **up**. J must be ≥ 2. |
| Q5 panel a recording | Record generation 0 and every generation after it, so T + 1 values (201, not 200). |
| Q6 burn-in | In progress. Must grow with J and as ν shrinks. I first suggested θ, but θ measures diversity, not time, and gets the ν direction backwards. To be set from panel a experiments. |
| Q7 snapshots | Not every step, because neighbouring snapshots are near-copies (autocorrelation). Choose a gap in generations and a number of snapshots. |
| Q8 averaging octaves | Pad shorter octave vectors with zeros at the end before adding. Plain `+` in R recycles the shorter vector and gives wrong numbers. |
| Q9 panel b start | Carry on from panel a's runs instead of starting again. Their generations count towards the burn-in. |
| Q10 1-minute limit | Cost grows like J² (10× J means 100× time). Predict, then adapt: cut the number of snapshots first, based on a step budget rather than measured seconds, so the figure is identical on any computer. |
| Q11 seed | `set.seed()` once at the top, never inside a function. |

**Code written** (`code/part2_neutral_model.R`): a flat set of small functions, with none defined inside another.
- `init_community_max`, `init_community_min`
- `species_richness`, `species_abundance`, `octaves`
- `neutral_step`: one death and one birth, returning the community and `next_label` together in a list
- `neutral_generation`: ceiling(J/2) steps
- `neutral_time_series`: **in progress**

Checks are in `code/test_part2.R` (each prints PASS/FAIL, expected and got). 30 checks passed before I started `neutral_time_series`.

**Problems.**
- **Bug in `neutral_step`:** I picked the parent from 1 to J instead of 1 to J − 1. Then the "skip the dead position" shift could produce position J + 1, which doesn't exist, so `NA` labels appeared and spread until the whole community was `NA`. A 20-step trace showed it; the 5000-step "no NA" check now guards against it.
- **Pasting console examples into functions.** I put the try-it examples and the checks inside my functions. Code after `return()` never runs. In one case I ended up with a function defined inside another, so `neutral_generation` returned a function instead of a community. Lesson: try things in the console, and put only the final function in the file.
- **Using `J` inside a function that has no `J` input.** R silently used the `J = 100` from the parameter block, which would break for other community sizes. Inside a function, only use the names from its `function(...)` line.
- **Syntax in general.** I found R syntax hard to follow (arguments vs variables, lists, `$`). Line-by-line traces with real numbers helped most.

**Change to the plan.** The Part 2 figure was planned for 25/11, so I'm still about 4 days behind. Next:
1. Finish `neutral_time_series`.
2. Plot the two richness curves to choose the burn-in (Q6).
3. Write the equilibrium octaves and `sum_vect`, then the figure.

**AI use.** I used Claude Code to:
- explain Lecture 7 (notes, figures, worked examples) and compile the Part 2 notes;
- give feedback on my answers to the design questions;
- give me fill-in-the-blank templates and hints for each function. I wrote the function bodies from these. For `neutral_time_series`, when I got stuck, it showed me the completed function with each line explained;
- find and explain my bugs, and delete leftover pasted examples from my functions;
- make the Part 1 scripts find the project root.

I asked it not to write the Part 2 model code for me. Useful prompts: "explain neutral generation to me a bit more"; "where are we defining generations?".

### 2026-11-30 17:10 – Part 2 panels a and b, and designing the burn-in

**What I did since the last entry.**
- **Finished `neutral_time_series`.** I fixed the three mistakes from 29/11 (`numeric(generations + 1)`, `seq_len(generations)`, `richness[g + 1]`).
- **Panel a:** `plot_panel_a` draws both richness curves with a title, plus a subtitle built from the real J and ν (so it updates if the parameters change). The script now saves `results/part2_neutral_model.pdf`.
- **Panel b functions:**
    - `sum_vect` adds octave vectors of different lengths;
    - `equilibrium_octaves`: burn-in, then repeat (gap generations, take an octave "photo", add it to the pile), then average;
    - `plot_panel_b` draws the paired bars.
- **Tests:** `code/test_part2.R` now has 40 checks, all passing.
- **Check against theory:** with the defaults, both starts settle around 26 species. The average equilibrium octaves sum to 25.85 species, against 25.9 predicted from coalescence theory.

**Burn-in: how my thinking developed.**
1. **Experiment.** I ran both starting communities for 500 generations at several J and ν and recorded when the richness curves met and settled:

| J | ν | Settled by eye (generations) |
|---|---|---|
| 100 | 0.1 | ~30 |
| 200 | 0.1 | ~35 |
| 400 | 0.1 | ~50 |
| 100 | 0.05 | ~50 |
| 100 | 0.02 | ~100 |

   ν had a much stronger effect than J, which isn't what "time to equilibrium ∝ J" (Lecture 7) suggests. My first rule was 4/ν + J/8 generations (about a 2× margin).
2. **Coalescence.** I wanted a more rigorous method. The start is *completely* forgotten once every lineage of today's individuals has ended in a speciation. With N lines left, the chance something happens to them in a step is p_N = (N/J)[ν + (1 − ν)(N − 1)/(J − 1)]. A run is J waits with mean 1/p_N steps each. The last line alone waits on average 2/ν generations, **independent of J**, which explains my experiment. Mean forgetting time for the defaults: 62 generations.
3. **Validation.** Forward simulations (counting until no starting species is left) and coalescence agreed: medians 59.5 vs 58.3 (J = 100, ν = 0.1), 94.0 vs 93.1 (ν = 0.05), 85.0 vs 82.8 (J = 400). The forward check took 2.5 minutes; the coalescence took under a second.
4. **Final design (to implement on 01/12).** Instead of a percentile, I'll measure the **exact** burn-in in the run itself: starting species have labels 1 … J and new species have labels above J, so the start is forgotten at the first generation where `all(community > J)`. B = the later of the two runs (seed 2026: 51 and 44, so B = 51). Panel b's photos start at B, even if that's inside panel a. The coalescence mean (5,000 runs, or 3 s at most) is drawn as a reference line. Coalescence can't give *this* run's burn-in, because it generates its own random history.

**Timing and budget.** One step takes about 19 µs on my laptop; the script currently takes about 1.3 s. I chose a **50 s total budget**, with panel b's photos taken until the time runs out. I discussed with the professor that it's acceptable for the number of photos (and so the figure) to vary slightly between runs. Error messages will be shown for ν = 0 (the start is never forgotten) and for runs that haven't forgotten their start before the time runs out. Messages will report the numbers used on every run.

**Problems.**
- I mixed up the snapshot gap with the octave bins, and the role of `seq_len()` (where values like `burn_in = 0` come from). Following the chain *parameter block → function call → function slot* fixed it.
- The `next_level` typo in `equilibrium_octaves`: R gives no error, but the counter silently becomes `NULL`.
- I put the loops one after another instead of one inside another. Following the curly brackets and indentation fixed it.
- The subtitle was typed in by hand ("J = 100, nu = 0.1"), so it would have been wrong for other parameters.

**Change to the plan.** Part 2 is behind the original plan (figure planned for 25/11). Next, on 01/12: implement the final burn-in design, the time budget and the messages; produce the two-panel figure; test the edge cases. The coalescence stretch goal is pending a question to the professor.

**AI use.** I designed the changes described above: the burn-in experiment and the choice to base the burn-in on coalescence and then on the exact forgetting time of the run; the 50 s time-based budget; photos starting straight after the burn-in; the error messages and reported numbers; and the reference line. Claude Code:
- explained the concepts (line-by-line traces with real numbers; the coalescence equations and the figures in `notes/images/coal_burnin.png`);
- ran the timing and validation analyses;
- gave me templates for the panel b functions, which I typed in and corrected;
- wrote the run section that saves the PDF, the subtitle fix and the new tests;
- proposed implementation details, which I approved.

Useful prompts: "give me the equations and fit numbers and scenarios into them"; "why 53? Take me through the burn-in first"; "can't we just calculate it for one run?".

### 2026-12-01 11:55 – Part 2: exact burn-in, time budget and the two-panel figure

**What I did.** I implemented the design from 30/11. `code/part2_neutral_model.R` now produces the full two-panel figure in about 49 s and reports the numbers it used:

```
Coalescence reference: mean forgetting time 62.2 generations (5000 runs, 0.48 s)
Burn-in (exact, this run): max start forgot at generation 100, min start at 66 -> B = 100
Panel b photos start at generation 100 (inside panel a, which runs to 200)
Panel b: 3429 snapshots (max start) and 3027 (min start), every 5 generations
Finished in 49.1 s. Saved results/part2_neutral_model.pdf
```

**How it works.**
- **Exact burn-in:** while panel a runs, each run checks every generation whether all species labels are newer than the start (`all(community >= first_new_label)`). The first generation where that's true is the run's forgetting time, and the community at that moment is saved. B = the later of the two runs. A run that hasn't forgotten by T carries on (`run_until_forgotten`).
- **Panel b:** both runs carry on from their saved states. The one that forgot earlier first catches up to B. Then each takes snapshots every 5 generations until its half of the remaining time is used.
- **Reference line:** `coalescence_time` adds up J random waits (equations 1–3 in my notes); `coalescence_reference` averages up to 5,000 runs or 3 s.
- **Figure:** panel a shows a dashed line at B (this run) and a dotted line at the coalescence mean. Panel b's subtitle gives the number of snapshots.

**Checks.**
- 66 tests pass in about 2 s. The test file sets `run_part2 <- FALSE`, so it loads the functions without running the 50 s simulation.
- Edge cases:

| Case | Result |
|---|---|
| T = 20 | B = 80, after panel a; photos start after it |
| J = 1,000, ν = 0.01 | B = 653, coalescence mean 626 |
| ν = 0 | error (the start is never forgotten) |
| ν = 0.0001 | "too extreme for the time limit" error after the time ran out |
| J = 2 | runs |
| J = 1 | error |

- Both sets of panel b bars are almost identical, so the starting community is forgotten.

**Problems.**
- With seed 2026, B came out as 100, not the 51 I measured on 30/11. The coalescence reference now runs before panel a and uses up random numbers first, so the forward runs follow a different history. Each seed is still one run; it just isn't the same run as on 30/11.
- One of the new tests was wrong: I expected the coalescence time with ν = 1 to be exactly 2 generations. A line only ends when its own individual is the newborn (chance N/J per step), so the mean is 2 × (1 + 1/2 + … + 1/J). The test now checks that, which is an independent check of the formula.
- Layout: the dashed line ran through the legend, the tallest bars hit the top of panel b, and the x-axis title overlapped the bar labels. All fixed.

**Next.**
- Send the coalescence question to the professor.
- Write the 100-word caption and the 150 words of interpretation (including the dashed and dotted lines).
- Then Part 3.

**AI use.** I designed these changes on 30/11 (see that entry) and approved the implementation plan today. Claude Code wrote the code from the plan (new functions, changes to my existing functions, the run section and the new tests), ran the edge-case checks and fixed the figure layout. I checked the messages, the figure and the test results.

### 2026-12-01 15:45 – Part 2: error bars, clearer labels, first look at Part 3

**What I did since this morning.**
- **Error bars on panel b.** Each bar now has ± 1 standard deviation across the snapshots (cut off at 0 so it can't go negative). `equilibrium_octaves` keeps a running total of the squared octave counts alongside the running total, so the SD comes out at the end without storing every snapshot.
    - **Why SD and not standard error:** snapshots only 5 generations apart are strongly correlated (most of the community is the same), so the SE (SD ÷ √n) would make the averages look far more precise than they are. The SD shows how much the distribution really varies from snapshot to snapshot, which is the thing panel b is about.
- **Clearer labels.** The subtitle "Total: … snapshots covering … generations" confused me, because it added the two runs together. The legend now gives each run on its own line: "Maximum initial richness (n snapshots, n × 5 generations)" and the same for the minimum start. The subtitle just says one snapshot every 5 generations after the burn-in (generation B).
- **Unequal snapshot counts.** The two runs get roughly 3,000–3,700 snapshots each, and not the same number, because each gets half of the remaining time and the two runs finish at different speeds. I decided **not** to force them to be equal: with thousands of snapshots each, the averages are already stable, and the legend states both numbers.
- **Tests:** 72 checks, all passing, including one showing that the running-total SD formula gives exactly the same answer as R's `sd()`.

**Where Part 2 stands.** The code and figure are done. Still to do: the 100-word caption and ≤ 150 words of interpretation (I'll write these myself), and the coalescence stretch goal, which depends on the professor's reply.

**Part 3: first look.** I listed the options from the brief's "inspiration" list (spatial structure; sizes or ages; dispersal or fecundity; nearly neutral; two habitats with specialists; host–parasite guilds; habitat loss and extinction debt; protracted or variable speciation) and what each would change in my Part 2 code. Nearly neutral, habitat loss and protracted speciation are the closest to my existing functions. I haven't chosen yet; next I need to read a paper for the question and find the slides from the 23/11 microproject lecture.

**AI use.** I asked for the error bars and decided on the wording of the labels and on not equalising the snapshot counts. Claude Code explained SD vs SE with my numbers, implemented the changes and the new tests, and summarised the Part 3 options from the brief. Useful prompt: "state the total number of generations per max and per min … will it be an issue that max and min don't run the exact same number of times?"

### 2026-12-02 17:45 – Professor's reply on coalescence; choosing the Part 3 topic
**Professor's reply** (to my 30/11 question):
1. The coalescence reference line **counts towards the Part 2 stretch goal**. The stretch goal is open-ended, so more could be done, but I shouldn't return to it until Part 3 is well underway.
2. What was originally intended: panel b from coalescence and panel a forward in time, so that larger parameter values can be simulated.
3. My understanding of coalescence is correct (he didn't check the equations themselves).

**Decision:** Part 2 stays as it is. The slide-58 coalescence version of panel b is parked (the plan is already in my notes). This is recorded in `notes/Part2_Neutral_model.md`, section 7.

**Part 3 topic: habitat loss and extinction dynamics** (option 7 in the brief). I chose it because it builds directly on my Part 2 model: losing habitat means a smaller community J.
- My starting paper is **de Jager and Pos (2026), *Ecosphere***: an individual-based model in which species differ in dispersal. When species differ, habitat loss costs far more species, and whether scattered (random) loss looks good or bad depends on *when* you count species.
- Claude Code couldn't open the paper (the publisher blocks automated access), so it used the public Crossref record to get the abstract and all 61 references. Once I downloaded the PDF through Imperial, it broke the paper down figure by figure in `notes/Part3_Habitat_loss.md`.
- **The key idea with my own numbers:** J = 100 → 50 should eventually take richness from E[S] ≈ 26 to ≈ 13 species, but not straight away. The species still to be lost are the **extinction debt**.
- **A gap the authors name themselves:** "time between habitat loss events, as well as the magnitude of habitat loss per event … further investigation is needed."

**References.** I now have more than the 10 needed: about 20 from the paper's reference list, plus 12 similar papers, each checked on Crossref (authors, journal, volume, DOI). The most relevant are Thompson, Chisholm and Rosindell (2019), Tilman *et al.* (1994), Halley and Iwasa (2011) and Halley, Sgardeli and Triantis (2014).

**Reflection.** I spent a while choosing the topic, but reading the main paper properly first means the question will come from a real gap rather than from what's easiest to code.

**AI use.** I chose the topic and the starting paper. Claude Code found and checked references, broke down the paper, and recorded the professor's answer in my notes. I'll check every reference against its abstract before citing it.

### 2026-12-03 17:25 – Part 3: reading, model design, code up to the pilot
**Reading.**
- Claude Code collected the abstracts of the 14 most relevant papers into `notes/Part3_Abstracts.md`, and I downloaded Thompson *et al.* (2019), Halley and Iwasa (2011) and **Campos *et al.* (2012, *Oikos*)**.
- Campos *et al.* is my Part 2 model on a grid where some squares are destroyed (percolation). At equilibrium, *more* fragmented landscapes hold *more* species, because isolated patches evolve their own species. But that takes about 1/ν generations, roughly a million for their ν. It says nothing about the short term, where de Jager and Pos find the opposite.
- Claude Code drew `notes/images/oikos_percolation.png`. At p = 0.5927, 111 separate clusters; with the same habitat left as compact holes, only 1.
- I also learned what **E[S]** means: the expected richness, Σ θ/(θ + k). For J = 100 and ν = 0.1 it's 25.89, which matches my Part 2 panel b (25.85).

**My question:** how does variation in dispersal ability between species (DD vs SD, from de Jager and Pos) affect which species survive, and how fast species are lost, when cells disappear in random, fractal or clustered patterns? It combines Campos' landscape with de Jager and Pos's dispersal, and my Part 2 engine.

**Design decisions** (each one discussed with numbers; log in `notes/Part3_Combined_design.md`, section 5):

| Question | My decision | Why |
|---|---|---|
| Size | 15 × 15 cells × 75 trees = 16,875 | de Jager's 400,000 is too slow in R |
| Update rule | **birth first** (a seed lands and replaces a tree) | I first chose death first (already coded), but the timing showed death first ≈ 17.7 s per generation vs 0.22 s, and birth first matches de Jager and Pos |
| Edges | closed | I guessed short dispersers suffer more at edges; the calculation showed the opposite (λ = 0.8 loses 29% of seeds on an edge cell, λ = 0.3 only 4.8%) |
| New species | ν = 0.001, arriving as immigrants in a random cell | literature: about 1 × 10⁻⁴ new species per recruit on Barro Colorado Island (Condit *et al.* 2012), ~10⁻³ (Jabot and Chave 2009), 0.0003 (de Jager and Pos) |
| Dispersal | SD: λ = 0.8; DD: λ ~ Uniform(0, 1) | as in de Jager and Pos |
| Habitat loss | 5% every k = 100 generations (11 or 12 cells), trees in destroyed cells die | gradual loss is the gap the authors name |
| Loss patterns | μ = 1, 3, 5 (random, fractal, clustered) from their eq. 2 | one function gives all three |
| Start | every cell holds species 1–75, one tree each | copied from de Jager and Pos |
| Burn-in | exact label rule from Part 2, checked in a pilot | in DD the rule is necessary but not proven sufficient |

**Ideas I dropped, and why:**
- **A cell disappearing when it holds too many species:** habitat loss is caused from outside, and destroying the richest cells would mix up the treatment with the response.
- **Sweeping k as a full factor:** 18 combinations would be too many to interpret in 1,000 words. Instead: k = 100, plus sensitivity runs at k = 20 and 500, as de Jager and Pos did.

**Code (I approved the implementation plan; Claude Code wrote it):**
- `code/part3_model.R` and `code/test_part3.R`, with **54 tests, all passing**. They include:
    - a one-cell version that reduces to Part 2: 26.12 species simulated vs 26.04 in theory;
    - kernel and edge-loss values matching the hand calculations;
    - clustered loss really clustering: 96% of new cells touch the hole for μ = 5, vs 53% for μ = 1.
- **Speed:** 0.06 s per generation (SD), 0.11 s (DD), about 2–4× faster than estimated.
- `code/part3_pilot.R`: 20 pilot runs, 12 to check the burn-in from different starts and 8 to justify k. **Row 3 is running now.**
- `notes/Part3_Workflow.md`: a flowchart of the plan, with what to do if each check fails.

**Problems and reflections.**
- I mixed up "SD vs DD" (dispersal) with "maximum vs minimum start" (the starting community). Separating them showed that two starts are useful for *checking the burn-in*, not for the main question.
- Two of my guesses were wrong (death first being easier; edges hurting short dispersers). Doing the numbers before coding saved me from building on them.
- The runs are long, so I tried to fix every detail before coding, as the brief advises.

**Next:**
- Read the pilot results and decide the burn-in rule and k.
- Write the HPC scripts and run a test job.
- Run the main 140 jobs.

**AI use.** I designed the question and made each decision above, after asking for the numbers behind each option. Claude Code:
- explained the papers and concepts;
- did the timing and edge calculations;
- searched for realistic ν values;
- wrote the plan, the model, the tests, the pilot script and the flowchart from my decisions.

Useful prompts: "is there any benefit for doing birth first"; "if you can find some literature that uses a realistic value please find it and cite it"; "would sweeping change the initial question we posed?".

### 2026-12-04 – Part 3: the burn-in problem, my question narrowed, and immigration from a pool 
**The pilot failed, and the reason was selection, not computing.**
- Pilot row 3 (DD, λ ~ U(0, 1), ν = 0.001) never forgot its start within 20,000 generations.
- A diagnostic showed **one start species (λ = 0.34) holding 62% of the forest**, with mean λ falling to 0.31.
- SD did finish: B = 13,207 generations. The run took 60,458 s of wall-clock time only because my laptop slept overnight. **Lesson:** keep the laptop awake for long local runs, or use the HPC.
- **Bug (Claude Code's error):** richness was counted on a matrix, so `unique()` counted rows, not species. Fixed with `as.vector()` plus 2 new tests. The tests had only passed because every cell was identical at generation 0.

**A smaller world didn't fix it.**
- 10 × 10 cells × 30 or 50 trees: SD forgot its start in 5,400–14,000 generations.
- 4 of 6 DD runs still didn't, and one species held 76–98% of trees.
- **Why:** in a closed world, shorter dispersal always wins, even with no habitat lost. λ = 0.6 lands 89% of its seeds on the grid vs 79% for λ = 1.0. With N·s ≈ 5,000 × 0.03 ≈ 150 ≫ 1, even a 3% advantage takes over.

**My question, narrowed** (restated in the design log):
- DD now has the **same mean λ as SD (0.8)**, so only the *variation* differs: narrow U(0.6, 1.0) and wide U(0.2, 1.4).
- With the old U(0, 1), DD wasted 13% of seeds at 30% loss vs SD's 23%, just because its average was lower. I couldn't have told average from variation.
- I also split the question into a **community** part (how many, how quickly) and a **species** part (do short or long dispersers survive?).

**Decisions:**
- **Closed edges, no torus:** a reserve surrounded by unsuitable land.
- **10 × 10 × 50 trees.**
- **HPC budget:** at most 100 jobs × 12 h for all of Part 3, so one job runs many simulations.

**Immigration from a regional pool (plan v4).**
- Narrowing the range to 0.6–1.0 still gave monodominance (83%, winner λ = 0.60).
- I considered a dispersal–fecundity trade-off (plan v3) but put it on hold and tested immigration instead.

| m | top species at B | % species left at 95% loss (SD / narrow / wide) | extinction debt |
|---|---|---|---|
| 0.01 | 6–27% | 18 / 10 / 5 | visible (5–6 species per step) |
| 0.1 | 1–2% | 25 / 19 / 10 | rescued by immigrants |
| 0.03 | 3–10% | 18 / 11 / 5 | visible in DD (2.5–3% per step) |

- **I chose m = 0.03:** no takeover, a fair SD vs narrow baseline (355 vs 340 species), and the debt still visible.
- **The pool is a neutral metacommunity:** θ = 50 and 100,000 trees, about 381 species. Arrival chance ∝ pool abundance × λ, and local ν was dropped. θ took me a while; the "tap" picture helped: θ/2 = 25 new species per generation, each lasting about 15 generations ≈ 380 species.
- **Implemented with 81 tests.** For example, 200 pools of 1,000 trees gave 152.5 species vs the theory's 152.7.
- **A full-model check showed one more failure:** a DD wide run where a start species (λ = 0.31) still held 28% of trees after 20,000 generations.

**Reflection.** Twice today my model collapsed to one species. Each time the numbers (seed landing shares, N·s) showed *why* before I changed anything. The key insight: the closed edges give short dispersers an advantage before any habitat is lost. Every fix had to keep my question about *variation* intact.

**AI use.** I made the decisions: narrow and wide ranges with equal means, closed edges, immigration instead of the trade-off, the neutral pool, m = 0.03. Claude Code ran the tests, did the seed-landing calculations, explained θ, implemented plan v4 and its tests, and found and fixed its own richness bug.
Useful prompts:
- "are we just testing the same dispersal abilities?"
- "develop more on 4?"
- "explain what theta is"

### 2026-12-07 – Part 3: start fix, pilot 2, HPC runs and the results 
**Start fix.** In DD, all 50 start species now get λ = 0.8 (`lambda_init = "mean"`).
- **The start is a computational device.** Each founder begins with 100 trees in every cell, so a founder with an extreme short λ became a permanent dominant. That was a priority effect created by the start, not by the question.
- **Re-check:** every run forgot its start in 218–421 generations (before: 2,353–9,677, and one failure), and the top species held 7–15% of trees.

**Pilot 2 (90 local runs, 0 burn-in failures).**
- **Part A, starts:** "mean", "uniform", "low", "high" and "max" starts reach the same community after B. Mean λ differs by ≤ 0.008 (narrow settles at 0.72, wide at 0.47). Richness differs by about 2 SE or less.
- **Part B, debt timing:** 87% of the debt is paid within 100 generations (half-life 7–21), so **I kept k = 100**.

**HPC (22 of my 100 jobs).**
- **Design:** 1,170 runs in 5 blocks: main (m = 0.03, k = 100, 50 replicates) and sensitivity m = 0.01 / 0.1 and k = 20 / 500 (20 replicates each). Paired seeds mean SD, narrow and wide share the same pool.
- **Jobs:** a test job (identical numbers to my laptop), then a 20-job array (about 1.5 h each, 4 h walltime) and a combine job.
- **Result: 1,170 of 1,170 runs, 0 failed.**
- I first ran the submit script from `~` instead of `~/SciComp`, and my terminal froze when the laptop slept. Neither affected the jobs.

**Results** (main block, mean of 50 runs; full checklist in `notes/Part3_Writeup_reference.md`:
- **How many:** at 95% habitat loss, 31–33% of species remain in SD, 21–23% in narrow DD and 11% in wide DD. Paired by seed, each difference is about 10 points, and every CI excludes 0.
- **How quickly:** about half the species are lost immediately at the steps in all three scenarios. The delayed losses within 100 generations are 17–20% (SD), 22–25% (narrow) and 36–38% (wide).
- **Short vs long:**
  - mean λ falls from 0.49 to 0.27 in wide (0.73 → 0.65 in narrow);
  - the few species never absent from B to the end (481 of 36,495) are the shortest dispersers in their run (rank 1: 27–39% survive; past rank 10: almost none);
  - the effect holds after adjusting for abundance.
- **Pattern barely matters** (≤ 2.4 points at 95%). For SD and narrow, clustered loss was even slightly worse at 50%, against my hypothesis H3.
- **Robustness:** SD > narrow > wide at every m and k. Immigration matters more than the pace of loss.

**Figure decisions:**
- Panels a–c became one panel, because the patterns overlap (that is itself the H3 result).
- Survival is plotted against λ **rank**, because equal-width λ bins hid that only the ~10 shortest dispersers survive.
- Immediate and delayed losses are shown side by side, not stacked. A log scale would have made the stacked bars unreadable.

**Reflection.** I planned the figure around the question before seeing the results, which made the analysis quick. I then changed three panels once the data showed what mattered. The surprise was how strongly the survivors are the extreme short dispersers. The other surprise was that the loss pattern hardly mattered in a world this small.

**AI use.** I decided the start fix, k = 100, the run design, the figure plan and the changes after seeing the results. Claude Code ran the pilots, wrote the HPC pipeline (on the Part 1 template), the analysis and figure scripts, and the results checklist. I ran every HPC command myself.
Useful prompts:

- "can we also log b so we can see the differences a bit clearer?"

### 2026-12-08 – Part 3 write-up: planning the Methods *
**Word budget.** Part 3 is 1,000 words including captions (references excluded). My write-up reference sheet planned ~200 / 300 / 250 / 250 for Introduction / Methods / Results / Discussion.

**Methods (~300 words).** Five short parts: model, scenarios, habitat loss, responses, computing. To fit:
- **one reason per choice**, tied to biology or computation (the brief asks for both);
- **parameter values moved into the conceptual diagram** instead of the text;
- **left out:** the 11 × 11 window detail, the pool-building rule, the start λ and max_gen (diagram labels or not needed).

**Pilots as the iterative path.** The two pilot sentences (m chosen after pilot 1's takeover, k = 100 from pilot 2's debt timing) show "findings from one simulation to help plan the next", which the brief rewards.

**AI use.** Helped coagulate all of the methods that have occured as detailed within this diaryu and all of the choices and why they were made, as I forgit a good amount of the trials that were run since they were so many. It also helped me cut down to 300 words for that section. 

### 2026-12-09 – Part 3 write-up: all sections, conceptual diagram, figure titles 
**Rules I set for the write-up.**
- **No first person** anywhere in the report.
- **Results text dropped.** The brief says "It is not necessary to write additional text outside the figure and caption", so Fig. 2's panel titles state each finding and its caption gives the numbers. This saved ~130 words for the Discussion.

**Word budget now:** Fig. 1 caption 19, Fig. 2 caption ~147, no Results text, Discussion ~350.

**Methods.**
- **Kernel equation:** written as P_j ∝ e^(−d_j/λ) plus "normalised over the 11 × 11 window, including destroyed and off-grid cells". The full normalised fraction is what the code does (`kernel_probs`), but the short form says the same thing in fewer words.
- **Rephrased** the pilot, responses and computing sentences.

**Introduction (214 → 160 words with references).**
- Corrected the extinction-debt definition to "species still present but committed to extinction" (Kuussaari *et al.*, 2009).
- Rewrote the gap sentence: de Jager and Pos (2026) removed habitat in a single event, so whether DD losses are immediate or a delayed debt was unknown. It now leads straight into Fig. 2b.

**Conceptual diagram (Fig. 1), new script `code/part3_concept.R`.**
- **Panel a, the model:** landscape and one cell, the birth / immigration / lost-seed rule, kernels for λ = 0.2 / 0.8 / 1.4, the three loss patterns.
- **Panel b, the workflow:** pilot 1 → m → pilot 2 → k → HPC → responses → answer.
- **Drawn with the model's own functions** (`kernel_probs`, `loss_order`), so the pictures match the simulation.
- **Loss maps use seed 1:** out of 15 seeds compared, it gives typical clumping for each μ. The first seed made fractal look more clumped than clustered.
- **Two versions:** landscape and portrait. I'm using the portrait one.

**Fig. 2.**
- **Two-line panel titles:** a question in bold ("How many? / How quickly? / Who takes over? / Who persists? / Who is present at the end?") with the finding underneath. Titles don't count as words.
- **Panel c legend** moved to the empty band between the narrow and wide lines; in the portrait version it was covering the narrow-DD line.
- **Caption rewritten** around results, including numbers for d–e.

**Discussion.** Restructured around:
1. **Why narrow and wide DD differ.** Same mean λ, but very different gaps in seed loss between short and long dispersers. A deterministic calculation with the model's functions gave the share of seeds lost:
   - **intact grid:** 11% (λ 0.6) vs 21% (λ 1.0), a 10-point gap, against 0.3% vs 27% for λ 0.2 vs 1.4, a 27-point gap;
   - **at 50% loss:** the gaps widen to 17 and 59 points.
   So narrow DD stays nearly neutral, while in wide DD the shortest dispersers exclude the rest.
2. **Why the loss pattern barely matters.** Random loss wastes more seeds (48% vs 35% at λ 0.8, 50% loss), yet clustered loss was slightly worse for SD and narrow DD. My explanation: two opposing effects. Clustered loss removes whole blocks of species' ranges; random loss wastes seeds. Untested, so worded as "likely".

**Fixes.** Two stale comments in `part3_model.R` said 75 trees per cell; the model uses `n_trees` = 50.

**Reflection.** Cutting the Results text and letting the figure carry the findings made the word limit manageable. The seed-loss calculation turned the narrow-vs-wide argument from a hand-wave into numbers.

**AI use.** I decided the structure, dropped the Results text, chose the title style, the portrait layout and the Discussion structure. Claude Code wrote `part3_concept.R`, changed the figure titles and legend, and ran the seed-loss calculation. Useful prompts:
- "is it worth including the large one?"
- "result section isn't absolutely necessary according to the assignment… can we add them to the caption of fig 2?"
- "it is important to explain why DD narrow vs wide differ logically and ecologically within our proposed system"

### 2026-12-10 – Report check against the rubric; Parts 1 and 2 write-up (draft: rewrite in my own words)
**Part 3 checked against the brief and rubric.** Word count after the fixes. Every number in the captions and Discussion was checked against `results/part3_table1.csv` and `part3_analysis.rda`. Errors found.

**References.**
- Zhou and Zhang (2008) was cited but missing from the list. Added; DOI checked.
- Claude Code advised deleting three uncited references (Brooks, Etienne, Fukami). That would have left 9, below the 10 in my notes. I caught it. Instead I cited Brooks *et al.* (1999) in the Introduction (time lag in bird extinctions) and Etienne (2005) for θ = 50 in the Methods, and dropped Fukami. 12 references, all cited.
- All 11 DOIs checked against Crossref. List unnumbered (Harvard), titles italic.

**Parts 1 and 2 write-up.** Captions (≤ 100 words) and explanations (≤ 150) drafted.
- **Part 1:** I wanted the explanation to cover the jump and drop at the start. My first idea was that nothing dies until the new generation is ready. That was wrong: 60 of the 100 adults die in month 1. The drop comes from no replacement: newborns need at least three months to become adults, so adults fall 100 → 40 → 16 → 6 while juveniles also die, and the total falls from 300 to 195 by month 4. Then the first cohort matures and growth settles at λ = 1.039.
- **Part 2:** dynamic equilibrium (~26 species) from both starts, rare species dominating (~10 singletons), then the coalescence work for the stretch goal (expected richness 25.9; mean forgetting time 62 generations; exact burn-in of 100 in this run).

**Figures.** PNG versions (300 dpi) of the Part 1 and 2 figures, horizontal and vertical, made from the existing PDFs. Rerunning the Part 2 script would change the snapshot counts (time budget), so the PNGs were rendered from the PDFs to match the captions exactly.

**Reflection.** The rubric check found real errors I hadn't seen (the replicate wording, figure citations that didn't match the panels). But it also made a mistake of its own with the references, which I only caught because I remembered my notes. Lesson: check AI advice against my own notes and the brief, not just against what sounds right.

**Next.** Last report fixes ("λ = 0.8" spacing, italic *et al.*), assemble Parts 1–3 into one PDF, submit, commit and push.

**AI use.** I decided the Discussion structure, which references to keep, the Part 1 explanation of the jump and drop, and which AI additions to remove. Claude Code checked the report against the rubric and the results files, verified the DOIs, restructured the Discussion so that it fit teh word count correctly, and verified the Parts 1 and 2 texts, and made the PNGs. Useful prompts:
- "check this, check it against the rubric, and judge it? do a word count and double check the references"
- "explaining that since there are only adults at the beginning there is no death until the new generation is ready … then the drop, then the steady growth"
