# Part 3: the whole system, and the workflow

Updated 04/12 (plan v4: immigration from a neutral metacommunity pool). This page is the **map** of Part 3: what we're asking, how the model world works, what one run does, how the computing is organised, what has happened so far, and what we do in each scenario.

The full reasoning behind every decision is logged in [Part3_Combined_design.md](Part3_Combined_design.md). The papers are broken down in [Part3_Habitat_loss.md](Part3_Habitat_loss.md) and [Part3_Campos2012.md](Part3_Campos2012.md).

**Contents:**
1. The question
2. The model world (figures 0–3)
3. One run, from start to finish (figure 4)
4. The experiment
5. The computing system (files, tests, HPC)
6. What has happened so far (figure 5)
7. The workflow and what we do in each scenario (figure 6)
8. Rules we follow

---

## 1. The question

> **How does variation in dispersal ability between species (DD vs SD) affect which species survive, and how fast species are lost, when cells of habitat disappear in a random, fractal or clustered pattern?**

**Where it comes from:**
- **de Jager and Pos (2026):** when species differ in dispersal (DD), habitat loss costs far more species than when all disperse the same (SD). They destroyed habitat **all at once** at each level. Their own stated gap: *"time between habitat loss events, as well as the magnitude of habitat loss per event … further investigation is thus needed."*
- **Campos *et al.* (2012):** in a neutral grid world, *how* habitat is destroyed (scattered vs compact) matters more than *how much*.
- **My Part 2 model:** zero-sum neutral dynamics, species labels, the exact burn-in, E[S].

**What's new in mine:** habitat is lost **gradually** (5% at a time), every species' **fate** is followed, and SD/DD is compared under three loss patterns.

**What the mechanism predicts** (from the dispersal kernel, section 2):
- A long disperser sends many seeds out of its home cell. Seeds that land in destroyed habitat (or off the grid) are lost.
- So **habitat loss should hit long dispersers hardest, especially when the loss is scattered (random)**, because then destroyed cells are next to everyone.

---

## 2. The model world

### 2.0 The whole model on one page

![Parameters](images/part3_parameters.png)
*Figure 0a. What each setting controls (red = the setting's name and current default value):*
1. *The regional pool: θ sets its diversity; pool_size sets its number of trees; pool_weight sets who arrives.*
2. *The closed 10 × 10 landscape, with 50 trees per cell.*
3. *The dispersal kernel: λ, and the 11 × 11 window.*
4. *One birth attempt, with immigration chance m.*
5. *The burn-in, using the Part 2 label rule.*
6. *Habitat loss: μ (pattern), step_pct, k and n_steps.*

![One simulated run](images/part3_simulation.png)
*Figure 0b. One real run of the model (seed 1, fractal loss μ = 3). Maps a–h show DD narrow at key moments, coloured by the mean λ of the trees in each cell; destroyed cells are dark grey.*
- *(i) Species richness through the whole run, for SD and DD with the same seed and the same pool abundances. Time is aligned on B (the start forgotten). The dotted line is the habitat remaining.*
- *(j) Mean λ in DD, and the share of trees still from the start species.*

**What Figure 0b shows:**
- **The burn-in.** Immigrants replace the start species within about 200 generations, except for a few short-dispersing start species. These hang on at around 10% of trees, so DD takes B = 2,353 generations to forget its start, against 343 for SD.
- **DD in intact habitat.** Mean λ settles at about 0.73, below the 0.83 of arriving immigrants, so the closed edges still favour short dispersers a little.
- **During the loss:**
  - richness falls step by step, and faster in DD than in SD;
  - mean λ falls further, to 0.65 at 95% loss;
  - the last surviving cells hold the shortest dispersers.

### 2a. Space: cells and trees

![The system](images/part3_system.png)
*Figure 1. (a) The landscape: 10 × 10 = 100 cells, shown here after 30% clustered loss. (b) Inside one cell: always exactly 50 trees; colour = species label. (c) The rules of one birth attempt.*

| Part | Value | Why |
|---|---|---|
| Grid | **10 × 10 cells** (small world, chosen 04/12; was 15 × 15) | shorter burn-in, cheaper runs; de Jager and Pos used 20 × 20 |
| Trees per cell | **50 → 5,000 trees** in total | zero-sum: a habitat cell always holds 50 |
| Edges | **closed:** seeds that go off the grid are lost | like a forest reserve surrounded by farmland |
| Destroyed cells | hold no trees, receive no seeds, never recover | habitat loss is permanent |

### 2b. What happens in one birth attempt
1. **Immigration (chance m = 0.03):** a species from the **regional pool** replaces a random tree in a random habitat cell.
    - **The pool is a neutral metacommunity.** It has θ = 50 (the Barro Colorado Island estimate: Hubbell 2001; Etienne 2005) and 100,000 trees, which gives about 381 species: a few common, many rare.
    - **Who arrives:** chance ∝ pool abundance × λ (de Jager and Pos weight immigrants by dispersal capacity).
    - **Pool species can return** after being lost from the landscape (rescue).
    - **No local speciation:** ν now lives inside the pool's θ. Plan v4, 04/12; history in the design notes.
    - **Why m = 0.03:** tested against 0.01 and 0.1 (section 6). It stops one species taking over while keeping the extinction debt visible. m ≈ 0.1 is the BCI estimate (Etienne 2005), so 0.01 and 0.1 are sensitivity scenarios.
2. **Otherwise, birth:** a random tree is the parent. Its seed lands in a cell drawn from its **dispersal kernel**, e^(−distance/λ), over the 11 × 11 window around the parent.
3. **Seed lost:** the target is destroyed or off the grid. Nothing changes, but the attempt still counts.
4. **Seed lands:** it replaces a random tree in the target cell. (It could be its own parent; then nothing changes.)
- **One generation** = (trees alive) / 2 attempts, as in Part 2. That's 2,500 when intact.

### 2c. Dispersal: SD vs DD

![Seed kernels](images/part3_seed_kernel.png)
*Figure 2. Where one parent's seeds land (X = parent's cell), in the 10 × 10 world. The shortest DD species (λ = 0.6) keeps 38% of its seeds at home; the longest (λ = 1.0) keeps 16%. The λ = 1.0 parent loses 31% of its seeds next to a destroyed block, and 34% on the edge of the grid.*

- **SD (same dispersal):** every species has λ = 0.8 (the median DD value in de Jager and Pos).
- **DD (different dispersal):** each species (start and pool) gets its own λ, drawn uniformly between **0.6 and 1.0** (the main scenario, same average as SD), or **0.2 and 1.4** ("wide": very short vs very long dispersers).

**Why it should matter:**

| λ | seeds staying home | seeds lost when 30% of cells are destroyed at random (≈ 0.30 × seeds leaving) |
|---|---|---|
| 0.3 | 84% | ≈ 5% |
| 0.8 | 23% | ≈ 23% |
| 1.0 | 16% | ≈ 25% |

### 2d. Habitat loss: how much, and in what pattern

![Loss patterns](images/part3_loss_patterns.png)
*Figure 3. The three loss patterns at 25%, 50% and 75% loss, from de Jager and Pos eq. 2. The first destroyed cell is random. Each next cell is chosen with weight ∝ Σ (distance to destroyed cells)^(−μ). Small μ: almost random. Large μ: the hole grows as one block.*

- **How much:** after step i, 5 × i cells have been lost (5 per step = exactly 5%). 19 steps reach 95%.
- **Patterns:** μ = 1 (random), μ = 3 (fractal), μ = 5 (clustered).
    - Check from the tests: in the first 20% of loss, 53% of new cells touch the hole for μ = 1, against 96% for μ = 5.
- **When a cell is destroyed:** all 50 of its trees die at once.
- **Expected threshold:** Campos *et al.* (2012) predict random loss breaks the habitat apart at about 40% (percolation, `images/oikos_percolation.png`). Our kernel reaches further than nearest neighbours, so the threshold will be blurred.

---

## 3. One run, from start to finish

![Run timeline](images/part3_run_timeline.png)
*Figure 4. One run: a burn-in in intact habitat, then 5% of cells lost every k = 100 generations (19 steps), then k more generations.*

1. **Start** (copied from de Jager and Pos): every cell holds species 1–50, one tree each. Each species gets a λ (SD 0.8; DD random). The pool is built first (labels 51 onwards).
2. **Burn-in** in intact habitat until the start is "forgotten" (every tree carries a pool label: the Part 2 rule), giving generation B. Tests: B = 268–4,270 generations.
3. **Snapshot at B:** for every species alive, record its λ, number of trees and number of cells. These are the species whose **fates** we follow.
4. **Loss phase:** every k = 100 generations, destroy the next 5% of cells. Do this 19 times, then run k more generations.
5. **Records:**
    - every generation: richness, species per cell, mean λ, % lost;
    - at every step: richness just before, immediately after, and k generations later (de Jager and Pos's two time points);
    - for every tracked species: its λ and pool abundance, the generation it was **first absent** from the landscape, and whether it is **present at the end** (pool species can come back).
- **k = 100** is provisional: the pilot checks how fast the extinction debt is paid after one step. Sensitivity runs at **k = 20 and k = 500** check that the conclusions don't depend on it.

---

## 4. The experiment

*To be finalised after pilot step 2. HPC budget: at most 100 jobs × 12 h in total, with many runs packed into each job.*

| Runs | Settings |
|---|---|
| Main | 3 dispersal scenarios (SD, DD narrow 0.6–1.0, DD wide 0.2–1.4) × 3 patterns (μ = 1, 3, 5) × replicates; m = 0.03, k = 100 |
| Sensitivity | m = 0.01 and 0.1; k = 20 and 500 (fewer replicates) |

A run takes about 2–6 minutes on the laptop, so even several hundred runs fit easily in the budget.

**Responses (what we compare):**
- richness against % lost: immediately after each step vs k generations later (the **extinction debt**);
- mean λ against % lost (do short dispersers take over?);
- **survival of each species against its λ and its pool abundance** (the "individual species" part of the question);
- all of the above for SD vs DD and for random, fractal and clustered loss.

---

## 5. The computing system

### 5a. Files
| File | What it does |
|---|---|
| `code/part3_model.R` | all model functions (grid, kernel, birth attempts, loss order, burn-in, loss phase, `run_one`). Defines functions only |
| `code/test_part3.R` | 81 checks; about 8 s; must all pass before any long run |
| `code/part3_pilot.R` | 20 pilot rows (burn-in checks + choosing k); one row per call |
| *(to write)* `code/part3_hpc.R`, `part3_hpc.sh`, `part3_submit.sh`, `part3_combine.sh` | copies of the Part 1 HPC template: a job array (≤ 100 jobs, several runs per job), then a combine job |
| *(to write)* `code/part3_analysis.R`, `code/part3_figure.R` | pool the 140 results; one multi-panel figure |

### 5b. What the tests guarantee (81 checks)
- **Geometry:** 121 moves in the window; the corner cell reaches only 36 cells on a 15 × 15 grid.
- **Kernel:** λ = 0.8 stays home 23.4%, 1 step 42.7%. Seeds lost on an edge cell 29.0%, in the corner 48.1%.
- **Zero-sum:** every habitat cell always full; destroyed cells empty, including when m = 1.
- **Labels:** every label is a start label or a pool label; the pool's λ values are stored correctly.
- **The pool:** 200 pools of 1,000 trees with θ = 50 give 152.5 species on average (Part 2's E[S] formula: 152.7) and 47.5 single-tree species (theory 47.7).
- **Arrivals:** 10× the pool abundance gives 9.6× the arrivals; λ 1.0 vs 0.6 gives 1.69× (expected 1.67). SD and DD with the same seed share pool abundances.
- **m = 1:** a cell fed only by immigrants has 31.83 species against the sampling expectation of 31.80.
- **Richness counts species, not cells** (the bug found on 04/12, now tested).
- **Loss schedule and patterns:** μ = 5 clusters, μ = 1 doesn't; the default world loses exactly 5 cells per step.
- **Reproducible:** the same seed gives an identical run.

### 5c. Speed
- Small world: about 2–6 minutes per full run (burn-in plus 2,000 loss generations) on the laptop. Generations get cheaper as habitat is lost.
- **Long runs must not be left on the laptop overnight:** it suspends (03/12). Use the HPC, or block sleep.

---

## 6. Findings so far, the issues, and how they were resolved (04/12)

Detailed logs and every number: [Part3_Combined_design.md](Part3_Combined_design.md), sections 5, 7, 8 and 9.

> **Resolved by plan v4 (04/12): immigration from a neutral metacommunity.**
> - **Choices:** m = 0.03, pool θ = 50, and arrivals ∝ abundance × λ. The trade-off below (6d) is on hold.
> - **No species takes over any more:** the top species has 3–10% of the trees.
> - **Every run forgets its start.**
> - **The result holds for every m tested:** SD keeps the most species, then DD narrow, then DD wide (at 95% loss, m = 0.03: 18%, 11% and 5% of species remain).
> - **What remains:** a mild edge advantage. Mean λ in DD narrow is 0.71–0.73 before loss, against 0.8 on average. That's why "narrow" is the main comparison and "wide" is the extreme scenario.
>
> Sections 6a–6f below are the history of how we got here.

![Pilot findings](images/part3_pilot_findings.png)
*Figure 5. First pilot (15 × 15 × 75 world, DD range 0–1). (a) DD: trees from the starting species stay at about 85% (neutral expectation falls towards 14%), and one species grows to 62% of the forest. (b) DD: mean λ settles at 0.31. (c) SD: species per cell settles within about 500 generations, but the start is only forgotten at B = 13,207. (d) Neutral forgetting time (Part 2 coalescence function) shrinks only slowly with world size; it can't go below about 2/ν = 2,000.*

![Edge issue](images/part3_edge_issue.png)
*Figure 5b. The core issue. (a) In the intact, closed 10 × 10 world, shorter dispersers land more of their seeds (89.0% at λ = 0.6, 79.1% at λ = 1.0), because seeds that leave the grid are lost. (b) So even with the narrow DD range, one species, always the shortest disperser allowed (λ = 0.60), ends up holding 74–98% of all trees. SD in the same world: 24–32%.*

### 6a. What we found

| # | Test | Result |
|---|---|---|
| 1 | SD, label burn-in, full world (16,875 trees) | start forgotten at **B = 13,207** generations: the Part 2 rule works |
| 2 | SD, label burn-in, small world (5,000 trees), 3 seeds | B = **5,394 – 14,021**; top species 24–32%; 28–40 species |
| 3 | SD richness over time | settles within **about 500 generations**, long before the start is forgotten |
| 4 | DD, range 0–1 (full and small worlds) | **monodominance:** one species holds **62–98%** of trees, λ ≈ 0.3. Start not forgotten in 5 of 7 runs |
| 5 | DD, narrow range 0.6–1.0, small world, 3 seeds | **still monodominant: 74–84%**. The winner always has **λ = 0.60** (the shortest allowed). Start forgotten in 2 of 3 runs (4,403 and 15,291) |
| 6 | Seeds landing on the grid, intact closed world | λ = 0.6: 89.0%; 0.8: 83.5%; 1.0: 79.1%. **Shorter is always better, even with no habitat loss** |
| 7 | Code | richness bug found and fixed; **64/64 tests pass** |

**Why narrowing the range didn't work:** selection beats chance when (number of trees) × (fitness advantage) ≫ 1. Here that's 5,000 × ~0.03 ≈ 150, so even a 3% advantage takes over the forest. A narrower range only changes *which* species wins (always the shortest disperser in the range), not *whether* one wins.

### 6b. The issues this creates for my question
1. **No species left to compare.** With one species holding about 80% of the trees, "which species survive" in DD is mostly about one species plus short-lived immigrants.
2. **The edge advantage is mixed up with the habitat-loss effect.** Short dispersers already win *before* any habitat is lost, so DD's response to habitat loss can't be put down to the loss itself.
3. **The DD burn-in is unreliable.** The label rule doesn't always finish when selection keeps a starting species dominant.
4. **It's the opposite of the main paper.** de Jager and Pos found long dispersers win in intact habitat. They had no edges (a torus) and re-introduced existing species, two things I have chosen not to do.

### 6c. What the literature says (direct quotations)
**Our monodominance is the expected outcome, not a bug:**
- Purves and Turnbull (2010): *"Communities featuring random interspecific variation in traits (iii) lose all but a few fortuitous species."* And: *"communities featuring small amounts of (i) or (ii) rapidly lose trait variation, becoming dominated by species with similar traits, and exhibit substantially lower species richness compared to the neutral case."*
- Zhou and Zhang (2008): *"even slight differences in fecundity can greatly reduce the time to extinction of competitors even when the community size is large and dispersal is spatially limited. In this case, species richness is dramatically reduced"*.

**How the main paper's set-up differs:**
- de Jager and Pos (2026), on space: *"a two-dimensional lattice of 20 × 20 cells with continuous boundaries (i.e., a torus, making each subcommunity the center of its own environment)"*.
- On immigration: *"individuals coming from a larger (hypothetical) metacommunity settled in the subcommunities, where the individual's species identity s was selected using weighted random sampling that depended on the species' dispersal capacity."*
- On the result: *"In DD simulations in the pristine environment, short-distance dispersing species are outcompeted by the long-distance dispersing species (Figure 2)"*.

**Evidence for a dispersal–fecundity (seed size–number) trade-off:**
- Muller-Landau (2010): *"Because seed size trades off with seed number, small-seeded species clearly have the advantage in fecundity"*.
- Moles and Westoby (2006): *"small‐seeded species were more abundant in the seed rain than large‐seeded species. However, this numerical advantage was lost by seedling emergence."*
- Greene and Johnson (1993), wind-dispersed seeds: *"within these three families, equilibrium descent velocity is proportional to samara mass raised to the 1/6 power and, necessarily, larger samaras are more poorly dispersed"*.

**Evidence against (or complicating) that trade-off:**
- Thomson *et al.* (2011): *"It is often assumed that there is a trade‐off between maternal provisioning and dispersal capacity, leading small‐seeded species to disperse further than large‐seeded species."* But *"plant height had substantially stronger explanatory power than did seed mass"*, and *"Within dispersal syndromes, tall species dispersed further than did short species, while seed mass had little influence on dispersal distance."*
- Purves and Turnbull (2010): *"perfect equalizing trade-offs are extremely unlikely to occur in reality"*.

### 6d. The suggested adaptation: an equalising dispersal–fecundity trade-off
**The idea in plain English:** in the intact forest, long dispersers lose more seeds off the edges. Compensate by giving short dispersers' seeds a slightly lower chance of establishing (as if they made fewer, larger seeds), so that **before any habitat loss every species ends up with the same number of successful seeds**. Species are then *"different but equal"* (Purves and Turnbull's phrase). When habitat is lost, long dispersers lose *extra* seeds to destroyed cells and short dispersers don't, so any SD–DD difference comes **from the habitat loss itself**, which is exactly my question.

**With numbers (narrow range 0.6–1.0, intact 10 × 10 world).** A seed that lands in habitat establishes with probability e(λ) = (landing share of the longest λ) / (landing share of its own λ):
- λ = 1.0: 79.1 / 79.1 = **1.000** (every landed seed establishes);
- λ = 0.8: 79.1 / 83.5 = **0.947**;
- λ = 0.6: 79.1 / 89.0 = **0.889**.

So every species gets 79.1% of its seeds established in intact habitat. After 30% random loss, the λ = 1.0 species loses many more extra seeds than the λ = 0.6 one.

**What it would allow:** the "very short vs very long" scenarios (e.g. λ 0.2 to 1.4), because the built-in edge advantage is cancelled.

**How to justify it in Methods:** as a **modelling assumption that isolates the effect of habitat loss** (a control), *not* as established biology. There's some support (the seed size–number trade-off: Muller-Landau 2010, Moles and Westoby 2006, Greene and Johnson 1993), but the evidence is mixed (Thomson *et al.* 2011), and perfect trade-offs are unlikely (Purves and Turnbull 2010). This is the same logic as neutral theory itself: equal fitness is assumed so that one process can be studied on its own.

### 6e. Is it making the system too complicated?

| Option | Code change | Extra to explain | Stops monodominance? | Isolates the habitat-loss effect? | Main problem |
|---|---|---|---|---|---|
| **A. Report the result as it is** | none | low | no | no (edge advantage mixed in) | DD has about 1 species, so a weak species-fate analysis |
| **B. Equalising trade-off** | small: 1 number per species computed from λ, 1 extra check when a seed lands, about 10 lines + tests | medium: one Methods paragraph + citations | likely (**to be tested**) | **yes, by design** | an assumption with mixed biological evidence |
| C. Torus (wrap-round edges) | 1 line | low | uncertain (another λ may win, as in de Jager and Pos) | partly | already rejected; selection may remain |
| D. Even narrower range (0.7–0.9) | none | low | **no** (predicted: 5,000 × 0.03 ≫ 1) | no | delays the same outcome |
| E. Drop DD, compare SD under the 3 loss patterns only | none | low | not needed | – | loses half my question |

**Honest summary:** B adds one mechanism, but it's small in code and it's the only option that both keeps species coexisting *and* isolates the habitat-loss effect. A is the simplest and honest, but it answers a different question.

### 6f. Suggested next steps
1. **Decide:** A, B or E (C and D aren't recommended).
2. **If B:** write plan v3 for approval:
    - a setting `equalise` (TRUE/FALSE) and the establishment probability e(λ) computed once per species;
    - **tests:** in intact habitat every λ gets the same mean established share (e.g. 79.1% ± 0.5%), plus all 64 existing tests;
    - **small-world test:** narrow (0.6–1.0) and wide (0.2–1.4), 3 seeds each;
    - **the same decision rules:** top species < 50% of trees, and the start forgotten within max_gen.
3. Then pilot step 2 (convergence, choosing k) and the HPC runs, **within the 100 jobs × 12 h limit**.

**References used in this section (verified on Crossref 04/12):**
- Greene, D.F. and Johnson, E.A. (1993) 'Seed mass and dispersal capacity in wind-dispersed diaspores', *Oikos*, 67(1), pp. 69– (check the end page). doi:10.2307/3545096.
- Moles, A.T. and Westoby, M. (2006) 'Seed size and plant strategy across the whole life cycle', *Oikos*, 113(1), pp. 91–105. doi:10.1111/j.0030-1299.2006.14194.x.
- Muller-Landau, H.C. (2010) 'The tolerance–fecundity trade-off and the maintenance of diversity in seed size', *PNAS*, 107(9), pp. 4242–4247. doi:10.1073/pnas.0911637107.
- Purves, D.W. and Turnbull, L.A. (2010) 'Different but equal: the implausible assumption at the heart of neutral theory', *Journal of Animal Ecology*, 79(6), pp. 1215–1225. doi:10.1111/j.1365-2656.2010.01738.x.
- Smith, C.C. and Fretwell, S.D. (1974) 'The optimal balance between size and number of offspring', *The American Naturalist*, 108(962), pp. 499–506. doi:10.1086/282929.
- Thomson, F.J., Moles, A.T., Auld, T.D. and Kingsford, R.T. (2011) 'Seed dispersal distance is more strongly correlated with plant height than with seed mass', *Journal of Ecology*, 99(6), pp. 1299–1307. doi:10.1111/j.1365-2745.2011.01867.x.
- Zhou, S.-R. and Zhang, D.-Y. (2008) 'A nearly neutral model of biodiversity', *Ecology*, 89(1), pp. 248–258. doi:10.1890/06-1817.1.
- de Jager and Pos (2026): full citation in [Part3_Habitat_loss.md](Part3_Habitat_loss.md).

---

## 7. The workflow and what we do in each scenario

![Workflow](images/part3_workflow.png)
*Figure 6. The workflow, as of 04/12. Green = done, blue = step, yellow = decision, red = problem or fix, light blue = iteration or options, purple = write.*

| Step | Check | If yes | If no |
|---|---|---|---|
| Pilot step 1 ✅ | does one species take over in DD? | yes (62–98%) → tried a small world, a narrow range, a trade-off; then the metacommunity | – |
| Metacommunity tests ✅ | does immigration from a pool stop the takeover? | yes, at m = 0.01, 0.03 and 0.1 → chose m = 0.03 and a neutral pool (plan v4) | – |
| Full-model check (now) | do SD, narrow and wide all forget their start, in reasonable time? | go to pilot step 2 | raise max_gen or revisit m |
| Pilot step 2 | do all starts converge (richness, mean λ)? | burn-in justified | add a margin or a flatness rule |
| Pilot step 2 | is the extinction debt mostly paid within k = 100? | keep k = 100 | choose k from the measured half-life |
| HPC test job | finished within the walltime, file saved? | submit the rest (≤ 100 jobs in total) | fix walltime, memory or paths; retest |
| Main runs | sudden jump in richness at some loss level? | **iteration:** finer steps around it | go to analysis |
| Analysis | same conclusions at other m and k? | report "robust" | report "depends on m / k" (a finding) |

After every decision: a **diary entry** and a **notes update**, then a **commit**.

---

## 8. Rules we follow
- **I design, then approve a plan; Claude implements; I check** the outputs, the messages and the tests.
- **Every change gets a test** before any long run. The richness bug showed why: a test can pass by coincidence, so tests need cases where the answer can't be right by accident.
- **Long runs go on the HPC,** or with sleep blocked.
- **Each decision goes in the notes the same day,** and **each work day gets a diary entry**.
- **Commit after each step.**
