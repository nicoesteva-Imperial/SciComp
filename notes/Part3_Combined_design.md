# Part 3: combining Campos *et al.* (2012) and de Jager and Pos (2026)

Started 03/12. **These are ideas and design questions only.** I (the student) decide the design, then we write a plan before any code.

**Working question (draft):**
*How does variation in dispersal ability between species (DD vs SD) affect which species survive, and how fast species are lost, when squares of habitat disappear in a random vs clustered pattern?*

---

## 1. What each paper contributes

| Feature | Campos *et al.* (2012) | de Jager and Pos (2026) | Combined model (proposal) |
|---|---|---|---|
| Space | grid, **1 individual per square** | grid of 20 × 20 cells, **1,000 individuals per cell** | grid of cells, **several individuals per cell** (see Q1) |
| Habitat loss | squares removed **before** the run, random (p) or in compact blocks | cells removed **after** the burn-in, in steps of 5%, random/fractal/clustered | cells removed **after** the burn-in; **random vs compact blocks** (Campos' two patterns) |
| Dispersal | neighbours only, the same for all species | exponential kernel, species-specific λ (DD) or all λ = 0.8 (SD) | **de Jager's kernel**, SD vs DD |
| New species | **speciation ν** (as in Part 2) | immigration, m = 0.0003 | **speciation ν** (keeps Part 2's labels, burn-in and E[S]) |
| What's measured | species–area at equilibrium | richness immediately and after stabilising; mean λ; connectivity | richness **every generation** (extinction debt over time), mean λ over time, **each species' fate** |
| Method | coalescence (C) | forward (R) | **forward (R)**, built on Part 2, swept on HPC |

---

## 2. Why de Jager's result happens: the mechanism with real numbers

The dispersal kernel (de Jager eq. 1): the weight for landing in a cell at distance l is e^(−l/λ)/(2πλ²). Normalised over an 11 × 11 window (calculated 03/12):

| λ | stays in own cell | lands 1 step away | lands 2+ cells away | mean distance (cells) |
|---|---|---|---|---|
| 0.1 | 100% | 0% | 0% | 0.00 |
| 0.3 | 84% | 15% | 1% | 0.18 |
| 0.5 | 50% | 39% | 11% | 0.70 |
| 0.8 (SD value) | 23% | 43% | 34% | 1.43 |
| 1.0 | 16% | 38% | 46% | 1.81 |

**In intact habitat, long dispersers win (their Fig. 2: mean λ ≈ 0.8).**
- If a species is common in its own cell, a short disperser's offspring mostly replace **its own species**. That's wasted reproduction ("kin competition").
- A long disperser's offspring land in cells where it is rare, so each one more often replaces a **different** species, which is a net gain.

**After habitat loss, short dispersers win (λ drops to ≈ 0.2 after only 5% loss).**
- Offspring landing in a destroyed cell are **lost**. Example: 30% of cells destroyed at random. The fraction of offspring wasted ≈ 0.30 × (fraction that leave home):

| λ | offspring wasted |
|---|---|
| 0.3 | 0.30 × 0.16 ≈ **5%** |
| 0.8 | 0.30 × 0.77 ≈ **23%** |
| 1.0 | 0.30 × 0.84 ≈ **25%** |

- So a long disperser loses about 5 times as many offspring as a short one.
- With **compact** loss, cells in the middle of the remaining block have no destroyed neighbours, so only species near the **edges** waste offspring. **Prediction:** compact loss hurts long dispersers much less than random loss.

**Important consequence for the design:** this mechanism **needs cells that hold several individuals**. With Campos' **1 individual per square**, an offspring can't "stay home", because it must go to another square. Under random loss, a neighbour square is destroyed with the same probability (1 − p) at any distance, so long and short dispersers waste about the same fraction and **DD would barely differ from SD**. Hence the proposal: de Jager's structure (cells with several individuals) + Campos' loss patterns + Part 2's speciation.

---

## 3. Design questions for me to decide (one at a time, as in Part 2)

**Q1. Space.** How many cells and how many individuals per cell?
- de Jager: 20 × 20 × 1,000 = 400,000 individuals, which is far too many for R.
- Possible: 10 × 10 cells × 50 individuals = 5,000. Or 8 × 8 × 30 = 1,920.
- Trade-off: more individuals per cell gives a stronger "stay home" effect, but slower runs.
- Edges: wrap round (torus, like de Jager) or closed (like Campos)?

**Q2. Order of events in one step.**
- (a) **Death first** (Part 2 and Campos): one individual dies, and a parent is chosen to fill the gap.
- (b) **Birth first** (de Jager): a random parent makes an offspring, which lands according to its kernel. If it lands in a destroyed cell it's **lost**; otherwise it replaces a random individual there.
- Only (b) lets offspring be wasted in destroyed habitat, which is the mechanism in section 2. Does (b) keep the model zero-sum? (Think about what happens to the number of individuals when an offspring is lost.)

**Q3. New species.**
- Speciation ν (Part 2) or immigration (de Jager)?
- What λ does a new species get? DD: random, e.g. uniform between 0 and 1? SD: always 0.8?
- Does the new species appear in the parent's cell or in the target cell?

**Q4. Habitat loss.**
- One event (e.g. 40% at once) or steps (5% every k generations)?
- Patterns: random cells vs compact blocks (Campos Fig. 9). What happens to the individuals in a destroyed cell (they all die)?
- Which loss levels to sweep (e.g. 0, 20, 40, 60, 80%)?

**Q5. Burn-in.**
- My Part 2 exact rule (all labels newer than the start) still works.
- But in DD the **mean λ** also has to settle (de Jager Fig. 2). Should the burn-in also wait for that?

**Q6. What to measure** ("individual species" level).
- For each species: its λ, its abundance and number of cells before the loss, and **when it went extinct** after the loss (or that it survived).
- For the community: richness every generation; mean λ every generation; extinction debt (richness − final equilibrium).
- Possible key plots:
    - survival probability against λ (DD, random vs compact);
    - richness against time after the loss (SD vs DD);
    - mean λ against time.

**Q7. HPC sweep.**
- 2 (SD/DD) × 2 patterns × 5 loss levels × 20 replicates = **400 runs**, one array job.
- How long can each run be? Measure it once the model exists.

**Q8. Checks.**
- SD with only one cell = Part 2 (E[S] ≈ 25.9 for J = 100, ν = 0.1).
- With 0% loss, DD's mean λ should rise towards the long-disperser end (de Jager Fig. 2).
- Zero-sum: the number of individuals per habitat cell never changes.

**Q9. Figure** (one multi-panel figure, plus a conceptual diagram).

---

## 4. Suggested iterative path ("use one result to plan the next")
1. **SD only, no loss:** a grid version of Part 2. Check it against Part 2 and E[S].
2. **SD + habitat loss** (random vs compact): richness over time, extinction debt. Compare with Campos (pattern matters) and Thompson *et al.* (2019).
3. **DD, no loss:** does mean λ rise, as in de Jager Fig. 2?
4. **DD + habitat loss:** the main question, with the species-level analysis (survival against λ).
5. If time allows: sudden vs gradual loss (de Jager's stated gap).

---

## 5. Discussion log

### 03/12: Q1 and Q2
**Q1 (my answer): 15 × 15 cells × 75 trees.**
- That's 225 cells and **16,875 individuals**; one generation = ⌈16,875/2⌉ = 8,438 deaths.
- An 11 × 11 dispersal window fits inside a 15 × 15 grid.
- Still to decide: whether the edges wrap round.

**Q2 (my first answer): death first, as in Part 2. Then I asked whether birth first has any benefit.**

*Both versions can produce the "wasted offspring" mechanism:*
- **Death first:** a tree dies in cell j, and the parent is drawn from all trees within range, with weight = their kernel value P(distance to j; λ of their species).
    - This is the **lottery model**: every tree rains seeds according to its kernel, and the gap goes to a random seed that landed there.
    - Seeds that would land in destroyed cells never win a gap, so they're lost automatically.
    - **Condition:** use the kernel normalised over the **full** window. If it's re-normalised over only the remaining habitat cells, the loss disappears and so does the mechanism.
- **Birth first** (de Jager): a random tree sends one offspring to a cell drawn from its kernel. If that cell is destroyed, the offspring is lost and nothing changes (still zero-sum). Otherwise it replaces a random tree there.

*Speed (timed 03/12, core of one step only):*

| | per step | per generation (8,438 steps) |
|---|---|---|
| Death first (weights for up to 121 cells × 75 = 9,075 candidate parents) | ≈ 2,100 µs | **≈ 17.7 s** |
| Birth first (1 random parent, 1 draw from 121 stored probabilities, 1 random tree to replace) | ≈ 26 µs | **≈ 0.22 s** |

- Birth first is about **80× faster**.
- If the burn-in needs ~1,000 generations, death first takes ≈ 5 hours per run and birth first ≈ 4 minutes.
- Death first could be sped up (by grouping trees by species and cell), but that's complicated code.

*Other differences:*
- **Code reuse is about the same.** `neutral_step` must be rewritten either way (the parent now depends on distance and λ). Labels, richness, octaves and the burn-in rule carry over in both cases.
- **Comparability:** birth first matches de Jager and Pos exactly, so differences in results can't be blamed on the update rule.
- **Time units:** with birth first, a lost offspring is a step where nothing happens, so fragmented landscapes change more slowly per step. Generations must be defined by **attempts** (J/2 attempts), and this should be stated in Methods.

**Decision (03/12): birth first.** I chose it for speed (about 80× faster, so the HPC sweep is feasible) and so that the update rule matches de Jager and Pos (2026). A generation = 8,438 attempts (lost offspring count as attempts).

**Q1 decided: 15 × 15 cells × 75 trees** (to try first and adjust once we have timings).

### 03/12: how death works, edges, new species
**How death works (birth first).** A tree only dies when a seed lands in its cell: one of the 75 trees there is picked at random and replaced. So every habitat cell always holds exactly **75 trees**: a fixed cap on *individuals*. The number of *species* in a cell can be anything from 1 to 75.

**My idea: a cell disappears when it holds too many species.** Not adopted, for two reasons:
- **Realism:** habitat loss is caused by something outside the community (clearing, farming). A rule tied to richness would be a community-driven process, not habitat loss.
- **Confounding:** the treatment (which cells are lost) would depend on the response (species richness). The most diverse cells would be destroyed first, so I couldn't tell whether the species loss came from the *pattern* of loss or from *targeting* the richest cells.

Habitat loss stays imposed from outside (random vs compact blocks). The "cap" is the 75 trees.

**Q1b decided: closed edges.** It's not harder; it's actually simpler. A seed whose target is off the grid is treated exactly like a seed landing in a destroyed cell: lost.
- Calculated 03/12 (fraction of seeds lost off the grid):

| λ | centre cell (8, 8) | edge cell (1, 8) | corner cell (1, 1) |
|---|---|---|---|
| 0.3 | 0% | 4.8% | 8.8% |
| 0.5 | 0% | 17.1% | 29.5% |
| 0.8 | 0% | 29.0% | 48.1% |
| 1.0 | 0% | 33.2% | 54.3% |

- **My guess was the opposite of the result:** I guessed short dispersers would suffer more from edges. In fact **long** dispersers lose more seeds at the edges (29% vs 5% on an edge cell), because short dispersers keep most seeds at home.
- **Consequences:**
    - 56 of the 225 cells (25%) are on the edge, so the edges act like a ring of habitat loss that is already there before the experiment. Short dispersers get a head start even in "intact" habitat.
    - Realistic interpretation: a forest reserve surrounded by farmland.
    - This should be stated in Methods; and compared against a 0% loss baseline, so that only the *extra* effect of the loss is measured.

**Q3.1: speciation or immigration?**
- **Point-mutation speciation ν** (Hubbell 2001) is mathematically the same as **immigration of a species never seen before**, from an infinitely diverse outside pool. So the same model can be described either way.
- With either description, new labels are always new, so the Part 2 labels, burn-in rule and E[S] all carry over.
- **True immigration from a *finite* pool** (de Jager: species that already exist elsewhere, possibly ones that went extinct here) would allow **recolonisation**. But the "all labels newer than the start" burn-in rule breaks, and the E[S] formula no longer applies.
- **Leaning: ν, described as "arrival of new species"** (speciation or immigration from a large regional pool).

**Q3.2: where does a new species appear?**
- (A) **As a mutated seed:** with probability ν the parent's seed is a new species. It lands according to the parent's kernel, so it can be lost in destroyed habitat or off the edge.
- (B) **As an immigrant:** with probability ν, instead of a normal birth, a new species arrives in a **random habitat cell** and replaces a random tree there. It can never be lost.
- (A) fits "speciation"; (B) fits "immigration". *(Decision pending.)*

**Q3.3 decided:** SD: every species has λ = 0.8. DD: each new species gets λ drawn uniformly between 0 and 1 (as in de Jager and Pos), not copied from its parent.

**Q3.4: what ν?** For a well-mixed community of 16,875 trees (a space-free guide; the grid will hold *more* species than this):

| ν | θ | E[S] | new species per generation (ν × 8,438) | rough burn-in (≥ 2/ν generations) | burn-in time at 0.22 s per generation |
|---|---|---|---|---|---|
| 0.0001 | 1.7 | 16 | 0.8 | ≥ 20,000 | ≥ 73 min |
| 0.001 | 16.9 | 117 | 8.4 | ≥ 2,000 | ≥ 7 min |
| 0.01 | 170 | 785 | 84 | ≥ 200 | ≥ 44 s |
| 0.1 | 1,875 | 4,318 | 844 | ≥ 20 | ≥ 4 s |

Three things to weigh:
1. **Enough species to say anything about individual species.** ν = 0.0001 gives about 16 species, too few to compare λ values. ν = 0.1 gives thousands, most with 1–2 trees.
2. **Run time.** A smaller ν means a longer burn-in. The grid will be slower than well-mixed, because lineages have to travel.
3. **Realism after the loss.** A high ν refills the community with new species quickly and can **hide** the extinction debt. A low ν means losses dominate over the time scale we watch, which is closer to real habitat loss.

**Leaning: ν = 0.001–0.01**, possibly both as part of the sweep. Measure the real burn-in for each before deciding.

### 03/12: decisions on Q3, realism of death, a realistic ν
**Q3.1 decided:** keep ν (point-mutation style), described as **"arrival of species new to the landscape"**.
**Q3.2 decided: (B) immigration.** With probability ν, instead of a normal birth, a new species arrives in a **random habitat cell** and replaces a random tree there. It's never lost. I chose this because our time scale is ecological (thousands of generations, not millions), so new species come mainly from outside, not from speciation.
**Q3.3 decided:** SD: λ = 0.8 for all. DD: a new species gets λ ~ Uniform(0, 1).

**Is the death rule biologically realistic?**
- **Part 2 (death first):** a random tree dies, and the gap is filled by a recruit. This is forest **gap dynamics**, the basis of Hubbell's (2001) zero-sum assumption: trees die of age or disturbance, and seedlings fill the gap. It's a reasonable simplification for a saturated forest.
- **Birth first (our choice; de Jager and Pos 2026):** a seed lands and a random tree in that cell is replaced. Read it as "**one recruitment event into a gap**". The tree replaced stands for a tree that died there. In intact habitat this gives the same long-run behaviour as death first.
- **Where it's unrealistic:** the *place* of death is tied to where seeds arrive. Cells that get fewer seeds (edges, isolated fragments) have **fewer deaths**, so their trees effectively live longer. Real trees die whether or not seeds arrive; the gap would stay empty or be filled by local seeds.
- **What this means for the results:** isolated or edge cells change more slowly, which may *delay* local extinctions there (a slightly smaller or slower extinction debt). **This is a limitation to state in Methods and Discussion.**
- **Zero-sum itself:** Etienne, Alonso and McKane (2007) showed that the zero-sum assumption isn't crucial to neutral-theory predictions (cited by Campos *et al.* 2012).

**A realistic ν, from the literature:**

| Source | What was measured | Value | Use |
|---|---|---|---|
| **Condit, Chisholm and Hubbell (2012)**, *PLoS ONE* 7(11), e49826 | Barro Colorado Island (BCI), Panama: 50 ha plot, about 210,000–240,000 trees, censused 1982–2010. Species **new to the plot**: 2–5 per census, 22 in total. In 2005–2010, 3 new species among 29,243 recruits | **about 1 × 10⁻⁴ new species per recruit** (3/29,243 = 1.03 × 10⁻⁴; table values 0.57–1.77 per 10⁴ recruits) | the **direct observed** arrival rate of new species, a lower bound for a smaller area |
| **Jabot and Chave (2009)**, *Ecology Letters* 12(3), 239–248 | neutral-model fits (with phylogenies) to 4 tropical forest plots | immigration rate m **"two orders of magnitude smaller"** than earlier estimates (earlier ≈ 0.1 for BCI, Etienne 2005), so of order **10⁻³** (exact values in their table, still to check); m reflects **long-distance dispersal** | upper end |
| **Pos *et al.* (2017)**, used by **de Jager and Pos (2026)** | Amazon (Guiana Shield, Ecuador) | **0.0003** per replacement, from the metacommunity | directly comparable with the main paper |

**Leaning: ν = 0.001 (main value), plus 0.0003 or 0.0001 as a check if time allows.**
- **Justification:** the order of Jabot and Chave's long-distance immigration estimates. It's about 3× de Jager and Pos's value and 10× BCI's observed rate of new species. A smaller area like ours (16,875 trees, about 8% of BCI's) is expected to receive **relatively more** immigrants per recruit, because more of it is close to the outside.
- **Cost:** a burn-in of at least 2/ν = 2,000 generations, about 7+ minutes per run at 0.22 s per generation. Fine on HPC.
- **ν = 0.01 is not realistic** (100× the BCI rate). Keep it only as a fast setting for testing code.

### 03/12: ν, Q4–Q9
**ν decided: 0.001** (literature range 10⁻⁴–10⁻³, see above). Runs will be long, so the details must be fixed **before** coding.

**Q4 decided (in part):** habitat is lost **in steps of 5% every k generations**. When a cell is destroyed, **all its trees die** (they have nowhere to live). It can never recover.

Consequences and open points:
- **5% of 225 cells = 11.25 cells**, which isn't a whole number. Options: 11 cells per step (4.9%) or alternating 11/12. *Open.*
- **One run passes through every loss level** (0%, 5%, …, 95%), so "which levels to sweep" is answered by recording richness etc. at every level within each run.
    - This **differs from de Jager and Pos**: they started a separate run from intact habitat for each level, so all the loss happened at once.
    - Ours is **gradual loss**, the gap they named.
    - **Note:** with gradual loss, "how much habitat is lost" and "how long since the loss started" are linked. The value of k controls this.
- **Choosing k** (generations between steps) is the key open decision:
    - **small k** (e.g. 10): loss outpaces extinction, so a large debt builds up;
    - **large k** (e.g. 500): the community nearly relaxes between steps.
    - Could k itself be swept (e.g. a fast and a slow rate)? That would directly answer "does the *rate* of loss matter?"
- **Rough run length:** burn-in ≥ 2,000 generations + 19 steps × k. With k = 100 that's about 4,000 generations ≈ 15 min or less at 0.22 s per generation. Generations get cheaper as habitat is lost, because there are fewer trees and so fewer attempts per generation.
- **The compact pattern needs a rule for growing step by step.** *Open.* Options:
    - (a) a "blob" growing from a random starting cell (destroy the cells closest to the destroyed area first);
    - (b) a "front" moving in from one edge, row by row;
    - (c) de Jager's distance-weighted random choice (μ).

  Random pattern = 11 random cells per step from those still remaining.
- **Sudden effects:**
    - For random loss, the connected habitat should break up around **40% loss** (percolation: p_c ≈ 0.59 for nearest neighbours).
    - Our kernel reaches beyond nearest neighbours, and a 15 × 15 grid is small, so the threshold will be blurred and shifted.
    - **Plan:** keep 5% steps; if a sudden jump appears, add finer steps around it as an iteration ("use one result to plan the next").

**Q5: should the DD burn-in also wait for λ to settle?**
- **Ecologically, yes.** The question is what loss does to a forest that was at equilibrium before. Real undisturbed forests aren't in a start-up transient. If mean λ were still drifting when loss starts, the transient would be mixed up with the effect of the loss.
- **Does the label rule already cover it?** Partly.
    - Once all starting labels are gone, every species present arrived during the run, and λ is a species trait carried with the label.
    - So the λ mix no longer contains any *starting* species.
    - But in DD the model isn't neutral: who won between time 0 and B depended on competing with the starting species. So "all labels new" is **necessary but not proven sufficient**, unlike in neutral Part 2, where the coalescence argument guarantees it.
- **Proposed:** keep the exact label rule, plus a **check** that mean λ has stopped changing (e.g. mean λ over the last block of generations ≈ the block before). Use exploratory runs to see how long it actually takes.
- **Also open:** the starting community. Options:
    - **maximum start:** every tree its own species with random λ (like de Jager and Part 2), so 16,875 starting species;
    - **minimum start:** one species.

**Q6 decided:**
- **Per species:** λ, abundance and number of cells before the loss, and the generation it went extinct (or that it survived).
- **Community, every generation:** richness, mean λ, extinction debt.

**Q7:** to fix once the model exists and can be timed. Use the **same git → HPC approach as Part 1**.
**Q8 (checks), Q9 (figure):** to decide later.

### 03/12: Q4 details, starting community
**Q4.1, cells per step.** Strict 11/12 alternation averages 11.5 cells, which drifts off 5% (19 steps would remove 218 cells = 97%, not 95%). Instead: **after step i, the total lost = round(i × 11.25)**. This gives mostly 11 cells per step with a 12 every few steps, and stays exactly on the 5% grid:
- cumulative cells lost: 0, 11, 22, 34, 45, 56, 68, 79, 90, 101, 112, 124, 135, 146, 158, 169, 180, 191, 202, 214 (= 95.1% after step 19);
- per step: 11, 11, 12, 11, 11, 12, 11, 11, 11, 11, 12, 11, 11, 12, 11, 11, 11, 11, 12.

*(The same spirit as my "alternate" answer, adjusted so the percentages stay exact. To confirm.)*

**Q4.2, sweep k?** Sweeping k would **add a new question** ("does the *rate* of loss matter?"), which I don't want. **Decision: one fixed k.** The question stays as it is.
- **How to choose k without guessing:** a pilot run. Remove one 5% step from an equilibrium community and see how many generations richness takes to settle (e.g. its half-life). Set k from that, then **justify it in Methods**.
- Placeholder until the pilot: k = 100.
- **Record two time points per step, as in de Jager and Pos:** right after the step ("immediate") and just before the next step ("after k generations").

**Q4.3, loss patterns.** Fractal loss isn't too much if it comes from **de Jager and Pos's equation 2**. That one rule gives **random, fractal and clustered** loss by changing a single number, μ:
- Each remaining cell's chance of being destroyed next is proportional to the sum over already-destroyed cells of (distance)^(−μ). The constants in eq. 2 cancel out when sampling.
- Weight at distance 1 : 2 : 3:
    - μ = 1 (their "random"): 1 : 0.50 : 0.33 (only weakly prefers neighbours);
    - μ = 3 (fractal): 1 : 0.125 : 0.037;
    - μ = 5 (clustered): 1 : 0.031 : 0.004 (almost always next to the existing hole).
- The first cell is always picked at random.
- **Advantages:**
    - **one function** gives all three patterns, using the same patterns as the main paper (directly comparable);
    - the "blob" (option a) is roughly what μ = 5 produces anyway;
    - the "front" (b) would mix pattern with the edge effect.
- **Proposal:** start with μ = 1 vs μ = 5. Add μ = 3 (fractal) as the next iteration if the first two differ. *(Decision pending.)*

**Q4.4, starting community.** Two different things need separating:
- **SD vs DD** (the main treatment) is about **dispersal**: all λ = 0.8, or each species its own λ. It's already in the design whatever the start.
- **Maximum vs minimum start** is about **who is there at time 0**: 16,875 species, one per tree (each with its own λ in DD), or one species.

A two-start approach is still useful, in a different role. **Use it in the pilot to test the burn-in (Q5).** If the maximum start and the minimum start reach the same richness and the same mean λ after the burn-in, the start really is forgotten, which settles the worry that the label rule might not be enough in DD.
- For the **main experiment**: one start, the maximum (like de Jager and Pos and Part 2's max start).

**Run count so far:** 2 (SD/DD) × 2 patterns (μ = 1, 5) × replicates (~20) = **~80 runs** (120 with fractal).

### 03/12: k, patterns, starting community
**Q4.1 decided:** total lost after step i = round(i × 11.25).

**Q4.2 decided: k = 100 for the main experiment, plus a sensitivity check at a low and a high k.**
- **Why not make k a full factor:** each extra factor multiplies the number of runs *and* the comparisons to explain. 2 (SD/DD) × 3 patterns × 3 k values = 18 combinations, all with interactions, to describe in 1,000 words and one figure. Statistically it's doable with enough replicates; the real problem is **interpretation and space**.
- **Instead, a sensitivity analysis,** as de Jager and Pos did (5 runs on a subset of settings): e.g. k = 20 and k = 500, DD only, random vs clustered, about 5 replicates each.
    - If the SD-vs-DD and pattern conclusions hold at both, the result is **robust to k**.
    - If not, that's a finding to report.
- k = 100 is still to be justified with the pilot (how fast richness settles after one 5% step).

**Q4.3 decided: all three patterns**, using de Jager and Pos's eq. 2: μ = 1 (random), μ = 3 (fractal), μ = 5 (clustered).
Main experiment: 2 (SD/DD) × 3 (μ) × ~20 replicates = **~120 runs**.

**Q4.4, starting community: what the literature does.**
- **de Jager and Pos (2026):** "Each subcommunity started with one individual per species of species s (s = 1, 2, … 1,000) to maximize initial diversity."
    - So every cell holds the **same** 1,000 species, one tree each: 1,000 species in total, each spread evenly over all 400 cells.
    - They then ran 10,000 iterations in intact habitat before any loss.
    - **Sensitivity check:** they also started DD with the λ values bunched near 0.1 or near 0.9. The final λ distribution was the same (their Appendix S2, Fig. S5), so the start was forgotten.
- **Part 2 / Lecture approach:** maximum start (every individual a different species) vs minimum start (one species), and check that the two converge.
- **Campos *et al.* (2012):** coalescence builds the equilibrium directly, so there's no starting community.

**Recommendation:**
- **Main experiment:** de Jager and Pos's start. **Every cell holds the same 75 species, one tree each** (75 starting species, labels 1–75, each present in all 225 cells). λ ~ Uniform(0, 1) for DD; all 0.8 for SD.
    - It's directly comparable with the main paper and citable.
    - The exact label rule still works: the start is forgotten when all labels are > 75.
- **Pilot (burn-in check, Q5):** also run (i) the Part 2 maximum start (16,875 unique species) and (ii) for DD, starting λ bunched near 0.1 vs near 0.9, like de Jager and Pos's sensitivity check.
    - If richness and mean λ converge, the burn-in is justified.

*(Decision pending.)*

---

## 6. Implementation plan (v1, 03/12, for my approval)

**Decisions this plan is built on** (all mine, from the discussion above):
- grid of 15 × 15 cells × 75 trees, closed edges;
- birth first;
- ν = 0.001, as immigration of new species into a random habitat cell;
- SD: λ = 0.8; DD: λ ~ Uniform(0, 1);
- de Jager and Pos's kernel over an 11 × 11 window;
- loss of round(i × 11.25) cells at step i, every k = 100 generations, patterns μ = 1, 3, 5 (eq. 2);
- de Jager and Pos's start (every cell holds species 1–75, one tree each);
- exact label burn-in, checked in a pilot;
- per-species fates and per-generation community records;
- the git → HPC approach from Part 1.

### 6a. The logic in plain English (one run)
1. **Build the landscape.** 225 cells, all habitat. Every cell gets trees of species 1, 2, …, 75. Each of those 75 species gets a λ (SD: 0.8; DD: random between 0 and 1).
2. **Burn-in (intact habitat).** Repeat generations until every tree belongs to a species that arrived during the run (all labels > 75). That generation is **B**.
3. **Snapshot at B.** For every species alive at B, record: λ, number of trees, number of cells it's in. These are the species whose fates we follow.
4. **Loss phase.** 19 steps, at generations B + 100, B + 200, …, B + 1,900. At each step:
    - destroy the next cells in the pre-drawn loss order (11 or 12), killing all their trees;
    - record richness right after.
5. **Final interval.** After step 19 (95.1% lost), run 100 more generations, so the last level also gets its interval. The run ends at **B + 2,000**.
6. **Every generation:** record total richness, mean richness per cell, mean λ (averaged over trees), and the % of habitat lost. Mark any tracked species that has just gone extinct, with the generation.
7. **Save** everything for that run to one file.

### 6b. One birth step, exactly
- **With probability ν = 0.001: immigration.**
    - Pick a random habitat cell and a random one of its 75 trees.
    - That tree is replaced by a new species with label `next_label` and a λ (SD 0.8, DD random).
    - Then `next_label` goes up by 1.
- **Otherwise: a birth.**
    1. Pick a parent: a random habitat cell, then a random tree in it (every living tree is equally likely, because all habitat cells hold 75).
    2. Draw where its seed lands: one of the 121 offsets in the 11 × 11 window, with probability ∝ e^(−distance/λ).
        - This is normalised over the **whole** window, so seeds aimed at destroyed or off-grid cells keep their share.
        - The constant 1/(2πλ²) cancels out, so it isn't needed.
    3. If the target is off the grid or destroyed, the **seed is lost**: nothing changes, and the attempt still counts.
    4. Otherwise, a random tree in the target cell is replaced by a tree of the parent's species. It could be the parent itself, if the seed lands at home; then nothing visibly changes.
- **One generation** = ⌈(trees alive)/2⌉ attempts. With intact habitat: ⌈16,875/2⌉ = 8,438. At 50% loss: 113 cells × 75 = 8,475 trees, so 4,238 attempts.

### 6c. How the data is stored
- `trees`: a 225 × 75 matrix of species labels. Row = cell, column = tree. Destroyed rows are set to `NA`.
- `habitat`: TRUE/FALSE for each of the 225 cells.
- `lambda_of`: a vector where `lambda_of[label]` is that species' λ. It's set up long in advance, because about 32,000 immigrant species arrive per run (ν × attempts: 0.001 × ~4,000 generations × ~8,000 attempts). It grows if needed.
- `offsets`: a 121-row table of (row shift, column shift, distance), computed once.
- `loss_order`: the 214 cells in the order they'll be destroyed, drawn **once at the start** of the loss phase from eq. 2 (μ). It doesn't depend on the trees, so it can be drawn in advance and tested on its own.

### 6d. Functions (flat; each one testable on its own)

| # | Function | Input → output | Notes |
|---|---|---|---|
| 1 | `make_grid(n_side)` | 15 → table of cell rows and columns | – |
| 2 | `make_offsets(half_width)` | 5 → 121 offsets with distances | 11 × 11 window |
| 3 | `kernel_probs(lambda, offsets)` | λ → 121 probabilities (sum to 1) | λ = 0.8: stay home ≈ 0.234 |
| 4 | `init_landscape(n_cells, n_trees, dispersal)` | → list(trees, habitat, lambda_of, next_label = 76) | de Jager and Pos's start |
| 5 | `draw_lambda(n, dispersal)` | → λ values (SD 0.8; DD runif) | – |
| 6 | `target_cell(cell, offset_row, n_side)` | → target cell, or NA if off the grid | closed edges |
| 7 | `birth_step(state, nu, offsets, n_side, dispersal)` | state → state | 6b above |
| 8 | `birth_generation(state, …)` | ⌈alive/2⌉ birth steps | – |
| 9 | `loss_schedule(n_cells, step_pct, n_steps)` | → cumulative cells lost: 11, 22, 34, …, 214 | round(i × 11.25) |
| 10 | `loss_order(n_cells, n_side, mu, n_lost)` | → 214 cell numbers | eq. 2: weight ∝ Σ distance^(−μ); first cell random |
| 11 | `destroy_cells(state, cells)` | → state | habitat FALSE, trees NA |
| 12 | `landscape_richness`, `mean_cell_richness`, `mean_lambda` | state → number | reuses Part 2's `species_richness` |
| 13 | `run_burn_in(state, …, max_gen)` | → state at B, B, per-generation records | label rule; error if max_gen is reached |
| 14 | `species_snapshot(state)` | → table: label, λ, trees, cells | at B |
| 15 | `run_loss_phase(state, …, k, mu)` | → per-generation table, per-step table, extinction generation of each tracked species | – |
| 16 | `run_one(settings, seed)` | everything → one list, saved as .rda | used by the pilot and the HPC jobs |

Reused from Part 2 (via `source()` with `run_part2 <- FALSE`): `species_richness`, `species_abundance`, `octaves`, `sum_vect`.

### 6e. Files (same layout as Part 1)
- `code/part3_model.R`: functions 1–16. The run section is guarded like Part 2's, so sourcing it doesn't start a simulation.
- `code/test_part3.R`: tests (6f).
- `code/part3_pilot.R`: the three pilot checks (6g). Locally, or as a small HPC array.
- `code/part3_hpc.R`: **one array job = one run.** `PBS_ARRAY_INDEX` picks a row of a settings table and is also the seed. Saves `results/part3_hpc/part3_<i>.rda`.
- `code/part3_hpc.sh`, `code/part3_submit.sh`, `code/part3_combine.sh`: copies of the Part 1 templates. `part3_submit.sh` submits the array plus a combine job that waits for all of them (`depend=afterok`).
- `code/part3_analysis.R` → summary `.rda`; `code/part3_figure.R` → `results/part3_figure.pdf`.

**Settings table (array index → run):**
- 1–120 = 2 (SD, DD) × 3 (μ = 1, 3, 5) × 20 replicates, k = 100;
- 121–140 = sensitivity: DD × (μ = 1, 5) × (k = 20, 500) × 5 replicates.
- Total **140 jobs**.

### 6f. Tests (before any long run)
1. **Geometry:** 225 cells; 121 offsets; the corner cell (1, 1) has 36 of its 121 targets on the grid (6 × 6); the centre cell (8, 8) has all 121.
2. **Kernel:** probabilities sum to 1; λ = 0.8 gives stay home ≈ 0.234, 1 step ≈ 0.427 (table in section 2); sampled frequencies over 100,000 draws match within ±1%.
3. **Seeds lost at the edge:** λ = 0.8 from edge cell (1, 8) loses ≈ 29% and from the corner ≈ 48% (table in the 03/12 log).
4. **Zero-sum:** after many steps, every habitat cell still has exactly 75 trees and destroyed cells have none.
5. **Labels:** never reused; `next_label` only goes up; every label present has a λ; DD λ values lie in (0, 1); SD λ values are all 0.8.
6. **Loss schedule:** 11, 22, 34, …, 214; no cell destroyed twice. μ = 5 picks a neighbour of the hole far more often than μ = 1 (e.g. mean distance to the nearest destroyed cell is smaller).
7. **Burn-in rule:** detects the first generation where all labels are > 75.
8. **Reduction to Part 2:** a 1 × 1 grid with 100 trees and SD should give the Part 2 equilibrium richness.
    - One small difference: in birth first the seed can replace its own parent (a do-nothing step, chance 1/J).
    - So the expected richness uses ν′ = ν / (ν + (1 − ν)(1 − 1/J)). For J = 100, ν = 0.1: ν′ = 0.1009, so E[S] ≈ 26.0 instead of 25.9.
9. **Reproducible:** the same seed gives an identical run.

### 6g. Pilot (to fix the burn-in and justify k; small runs, 2–4 replicates)
1. **Timing:** seconds per generation for SD and DD in intact habitat. This sets the HPC walltime.
2. **Burn-in check (Q5):** SD and DD from (i) de Jager and Pos's start; (ii) the Part 2 maximum start (16,875 unique species); (iii, DD only) starting λ bunched near 0.1 and near 0.9 (as in their Appendix S2).
    - **Pass if** richness and mean λ converge to the same values after the label-rule B, and mean λ is flat after B.
    - If not, add a margin or an extra mean-λ rule.
3. **Choose k:** from an equilibrium community, remove one 5% step (μ = 1 and μ = 5) and follow richness for 1,000 generations. Measure how fast the debt is paid (half-life).
    - If k = 100 lets most of it be paid, k = 100 is justified. If not, adjust.
    - The sensitivity runs (k = 20, 500) then show whether the conclusions depend on k.

### 6h. Time budget (estimates, to be replaced by pilot timings)
- About 0.22–0.3 s per intact generation.
- A run of roughly B (≥ 2,000?) + 2,000 generations ≈ **15–25 min**, getting faster as habitat is lost.
- 140 jobs run in parallel on the HPC. Walltime: ask for 4 h per job until the pilot gives real numbers.
- No error if a run is slow, but **an error if the burn-in hasn't finished within max_gen** (e.g. 20,000 generations), like Part 2's "start not forgotten" error.

### 6i. Order of work
1. Write functions 1–12 and tests 1–6 and 9 (no long runs).
2. Functions 13–16 and tests 7–8.
3. Pilot (6g): fix the burn-in and k. **Diary entry** with the results ("use one result to plan the next").
4. HPC scripts; one test job; then all 140.
5. Analysis and figure (Q9), then the write-up.

**Still open (fine to decide later):** the figure panels (Q9); the full list of checks (Q8); the exact max_gen.

### 03/12: code built up to the pilot (plan 6i, steps 1–2)
**Who did what:** I approved plan v1. Claude Code implemented it.

**Files:**
- `code/part3_model.R`: all functions in 6d, plus `check_settings` and `run_generations` (n more generations with recording, for the pilot). The Part 2 functions are loaded into a separate environment, so Part 2's parameters and `set.seed` don't leak into Part 3.
- `code/test_part3.R`: **54 checks, all pass (about 12 s).**
    - Kernel: stay home 0.234 and 1 step 0.427 for λ = 0.8; edge losses 29.0% / 48.1% / 4.8%.
    - Loss order: the share of new cells touching the hole in the first 20% of loss is 0.53 for μ = 1 vs 0.96 for μ = 5.
    - **Reduction to Part 2:** a 1-cell model gives a mean richness of **26.12** against the theory's **26.04** (with ν′ = 0.1009).
- `code/part3_pilot.R`: 20 pilot rows (12 burn-in checks + 8 choose-k runs). One row per call: `Rscript code/part3_pilot.R <row>`, or as an HPC array.

**Speed (laptop, intact habitat, 16,875 trees):** **0.06 s per generation (SD), 0.11 s (DD)**, plus about 0.006 s of recording. That's about 2–4× faster than the 0.22 s estimate. Two things make it fast:
- all the random numbers for a generation are drawn at once;
- the SD kernel is computed once rather than for every seed.

**Next:** run the pilot, then use the results to fix the burn-in and k.

### 03/12 evening: pilot step 1 FAILED the first check (burn-in > 20,000 generations)
**What happened:** pilot row 3 (DD, de Jager start, ν = 0.001) stopped with "start not forgotten within max_gen = 20,000 generations" after about 37 min. No data was saved, because the error stops the run.

**Diagnostic run** (DD, seed 3; every 50 generations: richness, starting species left, % of trees still from starting species, mean λ):

| generation | richness | starting species left | % trees from start | mean λ | best starting species (λ, trees) |
|---|---|---|---|---|---|
| 150 | 113 | 55 | 94.7 | 0.32 | 0.34, 1,360 |
| 300 | 102 | 44 | 92.1 | 0.31 | 0.34, 2,153 |
| 450 | 99 | 36 | 92.0 | 0.32 | 0.34, 3,336 |
| 600 | 99 | 29 | 87.4 | 0.31 | 0.34, 3,286 |
| 750 | 98 | 22 | 86.8 | 0.30 | 0.34, 3,846 |

**Why the burn-in is so long (two reasons):**
1. **My estimate of "≥ 2/ν = 2,000 generations" was only a lower bound.** That is the wait for the *last* lineage; all the other lineages add to it.
    - Part 2's own `coalescence_time(16875, 0.001)` (well-mixed, neutral, 200 runs) gives a **mean of 7,467 generations** (5–95%: 4,344–11,984).
    - On a grid with limited dispersal, lineages merge more slowly, so it should be longer, towards the no-merging bound (2/ν) × H_J ≈ 2,000 × 10.3 ≈ 20,600.
    - So even SD may come close to max_gen.
2. **DD isn't neutral.** The starting species have already been "filtered": the survivors have λ ≈ 0.3, while immigrants arrive with random λ (mean 0.5), mostly unfit.
    - Neutral expectation for trees still from the start at generation 750: e^(−ν × 750/2) = **68.7%**. Observed: **86.8%**. The starting species are being lost more slowly than under neutrality.

**My first hypothesis was wrong.** I expected the longest disperser (λ = 0.99) to dominate, as in de Jager and Pos's intact landscape (mean λ ≈ 0.8). Instead, mean λ fell to about **0.31**, and the dominant species has λ = 0.34. Possible reasons:
- **closed edges:** 25% of cells are on the edge, where long dispersers lose up to 29–54% of their seeds;
- **only 75 trees per cell** (de Jager and Pos had 1,000), which changes the balance of kin competition.

This matters for the main question: in our "intact" landscape, short dispersers are *already* favoured. **To discuss:** check with wrap-round edges (a torus) in a pilot.

**Comparison with de Jager and Pos:** their burn-in was 10,000 iterations. In each iteration every individual reproduces once, which is about **2 of our generations**, so **≈ 20,000 of our generations**. Their burn-in was as long as ours would need to be. They used a **fixed** burn-in, justified as "more than sufficient", not a forgetting rule.

**Options (for me to decide):**
- **(A) Keep the label rule, raise max_gen** (e.g. 60,000). DD at 0.11 s per generation is up to about 1.8 h per run; fine on the HPC (jobs run in parallel), but in DD it may never finish.
- **(B) A fixed burn-in, justified by the pilot** (as de Jager and Pos did).
    - Run long pilots (e.g. 20,000–30,000 generations, recording only) from different starts.
    - Find when richness and mean λ stop changing and agree across starts.
    - Set B from that, with a margin. The label rule becomes a *reported diagnostic* (how many starting species are left at B), not a stopping rule.
- **(C) A larger ν** (faster burn-in, less realistic) or **(D) a smaller grid** (fewer lineages). Both change decisions already backed by the literature.
- **Leaning: (B).** It's standard practice, it answers the Q5 worry directly (convergence from different starts), and the cost (≈ 20,000 generations ≈ 40 min DD per job) is fine on the HPC.

**Still running:** pilot row 1 (SD, neutral). Will the label rule finish within 20,000 generations when there's no selection?

### 04/12: pilot row 1 (SD) result, a bug found, end of the DD diagnostic
**Pilot row 1 (SD, de Jager start): the start was forgotten at B = 13,207 generations.**
- So the label rule *does* finish for SD (neutral), within max_gen = 20,000.
- This fits the coalescence estimate (well-mixed mean 7,467; the grid is slower).
- **Timing not usable:** the laptop suspended overnight (17:33 03/12 to 04/12), so the 60,458 s includes sleep. Expected compute ≈ 13,207 × 0.06 s ≈ **13 min**.
- **Lesson:** long local runs need the laptop kept awake, or should go on the HPC.

**Bug found and fixed (Claude Code's error):** `landscape_richness` passed a *matrix* to Part 2's `species_richness`, which does `length(unique(x))`.
- `unique()` on a matrix returns the unique **rows**, so "richness" was (distinct cells) × 75: 16,875 once all cells differed.
- At generation 0 every cell is identical, so it gave 75 *by coincidence*, and the tests passed.
- **Fix:** `as.vector()` first, plus 2 new tests (every cell different but only 3 species → 3; destroyed cells ignored). **56/56 tests pass.**
- In `pilot_01.rda` the `richness` column is wrong. `cell_richness`, `mean_lambda` and B are correct.

**DD diagnostic, end (generation 4,000):**
- richness 68; **5 starting species left, holding 88% of trees**;
- **one starting species (λ = 0.34) holds 10,445 trees (62% of the forest)**; mean λ 0.31.
- DD is dominated by **selection**: the species with the "best" λ takes over.
- For the start to be forgotten, an immigrant (arriving as 1 tree) would have to replace a 10,000-tree incumbent. In practice the label rule will **never** finish for DD.
- **So option (B) (a fixed burn-in justified by convergence) is the only workable choice for DD.** For SD the label rule works, but SD and DD should use the same B so they can be compared.

**Two scientific flags for my decision:**
1. **In our intact landscape, DD forests become nearly monodominant** (one species 62%), with the winning λ ≈ 0.3, not ≈ 0.8 as in de Jager and Pos. Before the main runs, check whether closed edges and/or 75 trees per cell cause this (torus pilot).
2. With one species dominating, **"species fates" in DD will be about a few common species and many rare immigrants**. That affects which figure panels make sense.

### 04/12: small-world test (option A: keep the Part 2 label rule, make the world smaller)
10 × 10 cells × 30 or 50 trees (J = 3,000 or 5,000), ν = 0.001, max_gen = 20,000, 3 seeds each, 12 runs in parallel (so the timings are slower than a single run would be):

| J | dispersal | B (generations) for seeds 1, 2, 3 | top species' share of trees | richness | mean λ |
|---|---|---|---|---|---|
| 3,000 | SD | 8,542 · 5,534 · 5,495 | 0.32–0.36 | 20–28 | 0.80 |
| 3,000 | DD | 5,482 · **not forgotten** · **not forgotten** | **0.80–0.98** | 10–20 | 0.33–0.37 |
| 5,000 | SD | 14,021 · 5,394 · 6,844 | 0.24–0.32 | 28–40 | 0.80 |
| 5,000 | DD | 15,606 · **not forgotten** · **not forgotten** | **0.76–0.96** | 19–26 | 0.29–0.32 |

**What it shows:**
1. **SD:** the label rule works in a small world. B ≈ 5,400–14,000 generations, about 4–11 min per run here.
2. **DD:** a smaller world **does not fix it**. 4 of 6 runs still weren't forgotten after 20,000 generations. The cause is **selection, not size**.
3. **Bigger problem: DD forests become monodominant.** One species holds **76–98%** of all trees (λ ≈ 0.3), and richness falls to 10–26 species.
    - With fixed λ, no trade-off and few immigrants (ν = 0.001), the species with the best λ simply wins (competitive exclusion). Drift and immigration are too weak to hold diversity.
    - So a "fates of individual species" analysis in DD would be about **one dominant species** plus short-lived immigrants.
    - **This has to be resolved before the main runs.** It's a model-design question, not a computing one.

**Consequences for the burn-in decision:**
- Option A (small world + label rule) works for SD only. For DD, a **fixed burn-in from convergence (option B)** is needed whatever the size.
- SD and DD must use the same rule to be compared fairly.

**Options for the DD monodominance (for me to decide; ideas only):**
1. **Torus check:** are the closed edges creating the advantage for λ ≈ 0.3? If edges are removed, a different λ may win, but selection would still lead to dominance.
2. **Narrower DD range** (e.g. λ ~ Uniform(0.6, 1.0) around the SD value): weaker selection, a "nearly neutral" model (one of the brief's inspiration options).
3. **Accept it and make it a result:** "variation in dispersal alone collapses diversity in a closed landscape". But this weakens the habitat-loss question.
4. **More immigration** (bigger ν): more diversity, but it undoes the literature-based ν.
5. **Look again at how de Jager and Pos keep DD diverse:** much larger cells (1,000 trees), a torus, and immigrants drawn from a *pool of existing species* weighted by dispersal capacity. This is the most important check before choosing.

---

## 7. Plan v2 (04/12, for my approval): narrow DD range, keep the Part 2 burn-in

**My decisions so far (04/12):**
- no torus;
- **keep the existing burn-in method** (Part 2 label rule);
- **no re-introduction of extinct species** (immigrants stay brand-new species);
- try a **narrow DD range**, if it can be justified.

### 7a. What a fixed burn-in would be, and how much it would help (for comparison only)
- **What it is:** every run gets the same number of burn-in generations (e.g. 3,000), chosen from pilot runs as the point where richness, species per cell and mean λ have stopped changing, *and* runs from very different starts agree (like Part 2's panel a, where the maximum and minimum starts met).
- **Why it can make sense:** the experiment needs a **typical equilibrium community** when the loss starts; it doesn't strictly need every starting label to be gone. In DD a starting species with λ = 0.34 behaves exactly like an immigrant with λ = 0.34. The label is just a name.
- **How much it would help:**
    - **SD:** richness settles in about 500 generations, but the label rule takes about 13,207 (full size) or 5,400–14,000 (small world). A fixed 3,000 would cut the burn-in about 2–4×.
    - **DD:** it would turn "never finishes" into a finite burn-in (3,000 × 0.11 s ≈ 5.5 min at full size).
- **Costs:**
    - B becomes a judgement, justified by convergence plots rather than an exact rule;
    - some starting species are still present at the loss, so their tracked "fates" include species from the arbitrary start.
- **Decision:** not adopted. It stays only as a **fallback** if the narrow range doesn't make the label rule finish.

### 7b. The change: DD λ ~ Uniform(0.6, 1.0)

| | now | proposed |
|---|---|---|
| SD | λ = 0.8 | λ = 0.8 (unchanged) |
| DD | λ ~ Uniform(0, 1), mean 0.5 | **λ ~ Uniform(0.6, 1.0), mean 0.8** |

Kernel over the new range (calculated 04/12):

| λ | stays home | 1 step | 2+ cells | mean distance (cells) |
|---|---|---|---|---|
| 0.6 | 38% | 43% | 19% | 0.96 |
| 0.8 | 23% | 43% | 34% | 1.43 |
| 1.0 | 16% | 38% | 46% | 1.81 |

So DD species differ about **2-fold in mean dispersal distance** (0.96 to 1.81 cells), instead of from "never leaves home" (λ → 0) to 1.81.

**Justification (for Methods):**
1. **It removes a confound.** Now, DD differs from SD in *both* average dispersal (0.5 vs 0.8) *and* variation. Centred on 0.8, DD differs from SD **only in variation**. That's exactly the question ("does *variation* between species matter?"), so it's a better experimental design whatever happens with the burn-in.
2. **It's a "nearly neutral" model.** Zhou and Zhang (2008, *Ecology*) extend neutral theory by letting species differ *slightly*. Even slight differences "greatly reduce the time to extinction" and reduce richness. Small differences are the realistic middle ground between neutral SD and strongly non-neutral DD.
3. **Theory predicts our pilot result for wide ranges.** Purves and Turnbull (2010, *J. Anim. Ecol.*): without stabilising (niche) mechanisms, communities with random trait differences "lose all but a few fortuitous species". Our model has no niche mechanisms, so a 0–1 range collapses to one dominant species (76–98% of trees). This is a known consequence, not a bug.
4. **The range is a modelling choice the main paper itself varied.** de Jager and Pos's sensitivity analysis used ranges of 0–0.5 and 0–1.5 and found qualitatively the same results.
5. **Biology:** species in one guild (e.g. trees sharing a dispersal mode) differ in dispersal distance, but not from "seeds never leave the parent" to "seeds travel far". A 2-fold range within a guild is a reasonable assumption. *(State it as an assumption; no specific empirical number is cited.)*

**Caveat:** narrowing weakens selection, but per Zhou and Zhang it won't remove it. The test below checks whether it's weak enough.

### 7c. Code changes (small; nothing else changes)
1. A new setting `lambda_range = c(0.6, 1.0)`. `draw_lambda` for DD becomes `runif(n, 0.6, 1.0)`. SD is unchanged (0.8).
2. Pilot starts "low"/"high" (bunched starting λ) are rescaled into the range: bunched near 0.6 or near 1.0.
3. `check_settings`: the range must lie within (0, ∞), with lower < upper, and contain the SD value.
4. **Tests:**
    - DD λ values all lie in [0.6, 1.0];
    - the mean of 10,000 draws ≈ 0.8 (± 0.01);
    - "low"/"high" medians sit near the two ends;
    - all existing tests still pass.

### 7d. Test before anything else (cheap, about 20 min, laptop kept awake)
- **Design:** the same small world as the 04/12 test (10 × 10 cells × 50 trees = 5,000 trees), ν = 0.001, max_gen = 20,000, DD-narrow, 3 seeds.
- **Compare with what we already have:** SD (B = 5,400–14,000; top species 24–32%; 28–40 species) and DD-wide (4/6 not forgotten; top species 76–98%).

**Decision rules (set before seeing the results):**

| Result | Meaning | What we do |
|---|---|---|
| All 3 seeds forget within 20,000 **and** top species < 50% of trees | the label rule works for DD; no monodominance | **keep the Part 2 label rule for SD and DD** → pilot step 2 |
| Not monodominant, but some seeds don't forget | selection is weak but still slows forgetting | try 0.7–0.9, or use the fallback (7a) for both, with my approval |
| Still monodominant (top species > 50%) | the range is still too wide | try 0.7–0.9; if that fails, discuss reporting it as a result (Purves and Turnbull) |

### 7e. After the test
- **World size for the main runs:** 15 × 15 × 75 (16,875 trees) or 10 × 10 × 50 (5,000). To decide from the run times. The small world is about 3× cheaper per generation.
- Update the notes, the workflow figure and the diary. Then pilot step 2 (convergence from different starts, and choosing k).
- **References to add:**
    - Zhou, S.-R. and Zhang, D.-Y. (2008) 'A nearly neutral model of biodiversity', *Ecology*, 89(1), pp. 248–258. doi:10.1890/06-1817.1.
    - Purves, D.W. and Turnbull, L.A. (2010) 'Different but equal: the implausible assumption at the heart of neutral theory', *Journal of Animal Ecology*, 79(6), pp. 1215–1225. doi:10.1111/j.1365-2656.2010.01738.x.

### 04/12: plan v2 decisions and implementation
**My decisions:**
- **no fixed burn-in:** keep the Part 2 label rule;
- **narrow DD range,** λ ~ Uniform(0.6, 1.0);
- **small closed world:** 10 × 10 cells × 50 trees = 5,000 trees; closed edges; no torus.

**Why only *variation* answers my question (and "average + variation" doesn't).** My question is whether species *differing* in dispersal changes the effect of habitat loss.
- With the old range, DD differed from SD in two ways at once:
    - **average:** mean λ 0.5 vs 0.8;
    - **variation:** a spread of λ values vs none.
- **Seeds wasted when 30% of cells are destroyed at random** (calculated 04/12):

| community | mean λ | average seeds wasted | range across species |
|---|---|---|---|
| SD (all λ = 0.8) | 0.80 | 23.0% | 23.0% (all the same) |
| wide DD, U(0, 1) | 0.50 | **13.0%** | 0.0–25.3% |
| narrow DD, U(0.6, 1) | 0.80 | **22.6%** | 18.7–25.3% |

- **With the wide range,** the DD community as a whole wastes far fewer seeds (13% vs 23%) just because its species disperse shorter distances *on average*. Any SD–DD difference could come from the lower average, not from the variation, and I couldn't tell which.
- **With the narrow range,** the averages match (22.6% vs 23.0%), so any difference must come from **variation between species**, which is exactly the question. (The small remaining gap of 0.4 points exists because the kernel is curved, so averaging over λ isn't the same as using the average λ. It's tiny.)
- **Analogy:** to test whether *mixed heights* in a class matter, compare a class of all 1.8 m students with a class ranging from 1.6 to 2.0 m (average 1.8), not with one ranging from 1.0 to 2.0 m (average 1.5).

**Small world (10 × 10 × 50):**
- 5% = exactly 5 cells per step (5, 10, …, 95);
- one generation = 2,500 attempts;
- the start holds species 1–50 in every cell (de Jager and Pos's start, scaled);
- 36% of cells are on the edge (vs 25% in 15 × 15). State this in Methods.

**Implemented (Claude Code, after my approval):**
- `lambda_range` setting (default 0.6–1.0); DD λ drawn uniformly within it;
- pilot "low"/"high" starts rescaled into the range (medians 0.67 / 0.93);
- default world 10 × 10 × 50;
- a settings check that the range contains the SD value.
- **Tests: 64/64 pass:** the old 56 (still run on the 15 × 15 × 75 world, so the numbers in these notes stay valid) + 8 new ones (range, mean 0.80, low/high medians, small-world defaults, 5-cell steps, 2,500 attempts per generation).

**Decision test running** (DD-narrow, small world, 3 seeds, max_gen 20,000). Decision rules as in section 7d.

### 04/12: "are we just testing the same dispersal abilities?"
**My concern:** with λ between 0.6 and 1.0, aren't all the species about the same? I want to see long vs short dispersers.

**Answer: the narrow range still contains short and long dispersers relative to each other.**

| λ | seeds staying home | mean seed distance | seeds wasted at 30% random loss |
|---|---|---|---|
| 0.6 (shortest in DD) | 38% | 0.96 cells | 18.6% |
| 0.8 (SD) | 23% | 1.43 cells | 23.0% |
| 1.0 (longest in DD) | 16% | 1.81 cells | 25.3% |

- The longest disperser sends its seeds about **twice as far** as the shortest and loses about **36% more seeds** to destroyed habitat (25.3 vs 18.6).
- For comparison: λ = 0.2 keeps 97% at home (0.9% wasted), and λ = 1.4 travels 2.39 cells (27.4% wasted).

**Two questions are hidden in "long vs short", and they need different things:**
1. **Community question:** does *variation* in dispersal (DD) change how many species a landscape loses, compared with everyone dispersing the same (SD)? This needs **equal averages**, hence the range centred on 0.8.
2. **Species question:** inside the varied community, do **long or short dispersers survive** habitat loss better? This needs a **spread** of λ. Answer it with the per-species records: each species' survival against its λ (0.6 → 1.0).

**The trade-off in choosing the range:**
- a **wider** range gives a stronger long-vs-short contrast;
- but too wide gives selection-driven monodominance, so there are no species left to compare (pilot: 0–1 left one species with 76–98% of trees).
- The range has to be wide enough to give a contrast but narrow enough that species coexist.

**A possible iteration, if 0.6–1.0 coexists:** a wider range **still centred on 0.8**, e.g. 0.4–1.2. It gives a stronger contrast (66% vs 11% staying home). Two catches:
- the average seed waste drifts a little below SD's (roughly 21% vs 23%, because of the curved kernel);
- it's another factor to explain.

This would mirror de Jager and Pos's own range sensitivity analysis. *(Idea only, not decided.)*

**My question, restated:**
> *In a landscape losing habitat 5% at a time, does variation in dispersal distance among species (same average dispersal as a uniform community) change how many species are lost and how quickly, under random, fractal and clustered loss? And within the varied community, do short- or long-distance dispersers survive better?*

**My idea (04/12): run several dispersal scenarios and present them together for context**, e.g. "very short vs very long" as well as the narrow range. To plan once the test results are in. Things to weigh:
- **Possible scenarios, all centred on 0.8:**
    - narrow 0.6–1.0;
    - medium 0.4–1.2;
    - wide 0.2–1.4 (λ = 0.2 keeps 97% of seeds at home; λ = 1.4 travels 2.39 cells).
- **Two catches:**
    - the wider the range, the more the *average* seed waste drifts below SD's (the kernel is curved), which brings back a little of the average-vs-variation confound;
    - wide ranges may collapse to one species (as 0–1 did).
- **Cost:** each scenario adds 3 patterns × replicates. With 3 ranges it's 3 × 3 × 20 = 180 DD runs (+ 60 SD) instead of 120. Feasible on the HPC in the small world, but there's more to explain in 1,000 words.
- **Possible framing:** the main comparison is SD vs narrow DD. The wider ranges are a **gradient of how much species differ**, shown as one extra panel, which links naturally to Zhou and Zhang (2008) and Purves and Turnbull (2010).

### 04/12: HPC budget rule
**Rule: Part 3 may use at most 100 HPC jobs, each at most 12 hours long.** This counts *every* Part 3 job: pilots, test jobs, main runs and reruns. ("It is not necessary to use more than that for the key learning objectives … I do not want the resource to be over-used.")

**What it means for the plan:**
- **One job runs MANY simulations one after another,** not one each (the old plan of 140 jobs × 1 run would break the rule). Each run is saved as soon as it finishes, so a job that hits its time limit loses at most one run.
- **Each job gets a time budget below 12 h** (e.g. it stops starting new runs after 10 h), like Part 2's time budget. Walltime is set to 12 h.
- **Capacity:** 100 × 12 h = 1,200 job-hours. Small-world runs should take tens of minutes each (to be measured), so there's plenty of room. The limit is the **number of jobs**, not compute.
- **Proposed split (to confirm once runs are timed):**

| Use | Jobs |
|---|---|
| pilot step 2 (burn-in convergence, choosing k) | ≤ 10 |
| one test job | 1–2 |
| main experiment + dispersal scenarios + sensitivity | ≤ 50 |
| reserve (reruns, the "sudden jump" iteration) | ≥ 38 |
| **total** | **≤ 100** |

- Keep a running count of jobs used in the notes and the diary.

### 04/12: narrow-DD test result: FAILS the monodominance rule
DD, λ ~ U(0.6, 1.0), small world (10 × 10 × 50), ν = 0.001, max_gen 20,000, 3 seeds:

| seed | start forgotten at B | top species' share of trees | its λ | richness | mean λ |
|---|---|---|---|---|---|
| 1 | 15,291 | **0.83** | **0.60** | 21 | 0.604 |
| 2 | 4,403 | **0.74** | **0.60** | 23 | 0.605 |
| 3 | not forgotten (20,000) | **0.84** | **0.61** | 23 | 0.611 |

For comparison, SD in the same world: top species 0.24–0.32, 28–40 species.

**By the pre-set rules (7d): still monodominant (> 50%) → "try 0.7–0.9; if that fails, discuss."** But the reason makes it clear that **narrowing again won't help:**
- **In every seed, the winner sits at the very bottom of the range (λ ≈ 0.60).** Mean λ settles at 0.60–0.61.
- **Why: in a closed world, shorter dispersal is *always* better, even with no habitat loss.** Share of a parent's seeds that land on the grid, averaged over all 100 cells of the intact 10 × 10 world:

| λ | 0.2 | 0.4 | 0.6 | 0.7 | 0.8 | 0.9 | 1.0 | 1.2 | 1.4 |
|---|---|---|---|---|---|---|---|---|---|
| seeds landing | 99.7% | 95.2% | 89.0% | 86.1% | 83.5% | 81.2% | 79.1% | 75.5% | 72.6% |
| relative to 0.6 | 1.12 | 1.07 | 1.00 | 0.97 | 0.94 | 0.91 | 0.89 | 0.85 | 0.82 |

- So whatever the range, **the shortest disperser in it wins**. Narrowing only shrinks the advantage (0.7–0.9 still gives the 0.7 species about 6% more landed seeds than 0.9).
- **Rule of thumb from population genetics** (the nearly neutral idea, Zhou and Zhang 2008): selection beats drift when (population size) × (fitness advantage) ≫ 1. Here 5,000 × 0.03 ≈ 150, so even a 3% advantage wins. **Any range gives monodominance.** This also explains the old 0–1 result (λ ≈ 0.3 won there because of kin competition at very short distances, i.e. seeds replacing their own species at home).

**Burn-in:** with the narrow range, the label rule finished in 2 of 3 seeds (4,403 and 15,291 generations).

**What this means:** the problem is **not the width of the range** but that **seed loss at the closed edges** gives short dispersers a built-in advantage *before* any habitat loss. That advantage swamps the effect I want to study (the extra cost of long dispersal *after* habitat loss).

### Options (for my decision)
**(1) An equalising trade-off between dispersal and fecundity (recommended).**
- **Biology:** species that disperse far typically have **small, numerous seeds**; short dispersers have **large, few seeds**. This is the seed size–number trade-off:
    - Smith and Fretwell (1974), *Am. Nat.* 108, 499–506;
    - Moles and Westoby (2006), *Oikos* 113, 91–105: small-seeded species are "more abundant in the seed rain";
    - Muller-Landau (2010), *PNAS* 107, 4242–4247: seed size trades off with seed number.
- **In the model:** give each species a fecundity proportional to 1 / (share of its seeds landing on the grid in the *intact* landscape), so that **every species has the same expected number of established seeds before any habitat loss**. That makes DD **"different but equal"** (Purves and Turnbull 2010) in intact habitat: close to neutral, so species can coexist and the label burn-in should work, as it does for SD.
- **Then habitat loss breaks the equality:** long dispersers lose extra seeds to destroyed cells, and short dispersers don't. Any SD–DD difference after the loss then comes **from habitat loss itself**, which is exactly my question.
- **Allows very short vs very long dispersers** (e.g. 0.2–1.4), because the trade-off removes the built-in advantage.
- **Caveats:**
    - the calibration is an average over the whole landscape, so it isn't perfectly neutral (edge cells vs centre);
    - Purves and Turnbull argue that perfect trade-offs are unlikely in nature, so call it a **modelling assumption that isolates the effect of habitat loss**;
    - it needs a new setting, a small code change and tests.
- **Implementation idea (needs my approval):** when a seed lands in habitat, it establishes with probability e(λ) = (landing share at the longest λ in the range) / (landing share at its own λ). So short dispersers' seeds sometimes fail, as if they made fewer seeds. Failed seeds count as attempts.

**(2) Accept it and report it** ("variation in dispersal collapses diversity in a bounded landscape"). Honest, and backed by Purves and Turnbull, but the habitat-loss question becomes about one dominant species.

**(3) Torus:** already rejected by me (04/12).

**(4) Try 0.7–0.9 as the rule says:** predicted to fail (5,000 × 0.03 ≫ 1). I can run it to *confirm* the prediction (about 20 min locally) if I want the evidence.

---

## 8. Plan v3 (04/12, for my approval): an equalising dispersal–fecundity trade-off
**Decision (04/12): option B.** The reasons, literature and quotations are in [Part3_Workflow.md](Part3_Workflow.md), section 6.
**Unchanged:**
- Part 2 label burn-in;
- small closed world (10 × 10 × 50);
- brand-new immigrants only (ν = 0.001);
- loss 5% every k generations;
- patterns μ = 1, 3, 5.

### 8a. The rule
When a seed lands in a **habitat** cell, it establishes (replaces a random tree there) with probability

  **e(λ) = L(λ_ref) / L(λ)**

- **L(λ)** = the share of a parent's seeds that land on the grid in the **intact** world, averaged over all 100 cells (from the kernel and the closed edges; computed once per species).
- **λ_ref = 1.4**, the longest λ used in *any* scenario, so e is never above 1.
- If the seed doesn't establish, nothing changes; the attempt still counts.
- **Immigrants are unaffected** (they are never lost).

**Result: in intact habitat, *every* species (SD and all DD scenarios) establishes the same 72.6% of its seeds.** The same reference is used for every scenario, so SD and DD also turn over at the same speed.

| λ | 0.2 | 0.4 | 0.6 | 0.8 (SD) | 1.0 | 1.2 | 1.4 |
|---|---|---|---|---|---|---|---|
| L(λ), landing share | 0.997 | 0.952 | 0.890 | 0.835 | 0.791 | 0.755 | 0.726 |
| e(λ), establishment probability | 0.728 | 0.762 | 0.816 | 0.869 | 0.918 | 0.962 | 1.000 |
| established = L × e | 0.726 | 0.726 | 0.726 | 0.726 | 0.726 | 0.726 | 0.726 |

**Interpretation for Methods:** e(λ) represents fewer, larger seeds in short dispersers (the seed size–number trade-off). It's chosen so that species are "different but equal" (Purves and Turnbull 2010) in the intact landscape. Habitat loss then breaks the equality, because long dispersers send more seeds into destroyed cells. So any SD–DD difference comes from the loss itself. **It's an assumption that isolates the effect of habitat loss**, not established biology (the evidence is mixed: Thomson *et al.* 2011 vs Greene and Johnson 1993 and Muller-Landau 2010).

**Known caveat (calculated 04/12):** the equality holds **on average over the landscape**, not in every cell.
- In a **centre** cell (no edge losses), long dispersers do better: established share 0.968 at λ = 1.4 vs 0.728 at λ = 0.2.
- In **edge** cells, short dispersers do better.
- So DD species may **sort in space** (long dispersers in the middle, short ones at the edges). Watch for it in the test and report it. It may be interesting in itself, because clustered loss removes the middle or the edges differently.

### 8b. Scenarios this allows (all averaging λ = 0.8)
| Scenario | λ | mean seed distance (cells) | role |
|---|---|---|---|
| SD | 0.8 for all | 1.43 | control (no variation) |
| DD narrow | U(0.6, 1.0) | 0.96 – 1.81 | main comparison |
| DD wide ("very short vs very long") | U(0.2, 1.4) | 0.03 – 2.39 | context: more variation |

### 8c. Code changes (nothing else changes)
1. **New settings:**
    - `equalise = TRUE`, the trade-off on or off;
    - `lambda_ref = 1.4`, the reference λ (must be ≥ the largest λ in use).
2. **New function `landing_share(lambda, offsets, target_table)`:** the mean, over all cells of the intact grid, of the kernel probability that lands on the grid.
3. **The state gets `establish_of[label]`:** e(λ) for each species, set when the species is created (start or immigrant). It's 1 for everyone when `equalise = FALSE`.
4. **`birth_attempts`:** one extra uniform random number per attempt (drawn with the others, all at once). A landed seed replaces a tree only if `u_est < establish_of[species]`.
5. **`check_settings`:** `lambda_ref` ≥ the upper end of `lambda_range` and ≥ `lambda_sd`.

### 8d. Tests (added to `test_part3.R`)
1. `landing_share` on the 10 × 10 grid: 0.890 (λ = 0.6), 0.835 (0.8), 0.791 (1.0), 0.726 (1.4).
2. e(λ_ref) = 1; e(0.6) = 0.816; e(0.2) = 0.728; every e ≤ 1.
3. **Established share is the same for every λ:** L(λ) × e(λ) = 0.726 for λ = 0.2, 0.8 and 1.4 (to 3 decimals).
4. **Simulation check:** many single birth attempts in an intact world where every tree is a different species, with all λ set to x. The fraction of attempts that change a tree should match L(x) × e(x) × (1 − chance the seed lands on its own parent), within ±1%, for x = 0.2, 0.8 and 1.4.
5. `equalise = FALSE` reproduces the old model: every e = 1, and the existing tests run with `equalise = FALSE` still pass.
6. **Reduction to Part 2** (1 cell, window 1 × 1): L = 1 for every λ, so e = L(λ_ref)/1 is the same for all species. The richness must still match E[S] (time just runs a bit slower).
7. All 64 existing tests still pass.

### 8e. Decision test (small world, local, sleep blocked, about 25–30 min)
**Runs:** 3 seeds each of SD, DD narrow and DD wide, with `equalise = TRUE`, ν = 0.001, max_gen = 20,000. That's 9 runs in parallel.

**Recorded every 250 generations:** richness, the top species' share, the share of trees still from the start, mean λ, and **mean λ in edge cells vs centre cells** (spatial sorting).

**Rules (set before seeing the results):**

| Result | What we do |
|---|---|
| DD narrow **and** wide: top species < 50% of trees, start forgotten within 20,000 in all seeds, mean λ within 0.8 ± 0.05 | ✅ adopt plan v3 → pilot step 2 (convergence, choosing k) |
| narrow passes, wide fails | use narrow as the main comparison; report wide as "too much variation for coexistence" (links to Purves and Turnbull) |
| both fail | stop and discuss (e.g. the trade-off isn't strong enough locally because of spatial sorting) |

**After the test:** update the workflow notes, the figures and the diary. HPC use so far: **0 of 100 jobs**.

### 04/12: plan v3 (fecundity trade-off) put on hold → testing metacommunity immigration
**My decision:** don't add fecundity for now. Test **immigration from a metacommunity** (a regional pool of species) instead, to see whether it evens out the monodominance. This **reverses** my earlier "no re-introduction" choice, on purpose: pool species that die out locally can come back.

**Why it might work** (Hubbell 2001; de Jager and Pos 2026):
- It's a tug-of-war between selection (the edge advantage removes losing species at about 3% per generation) and immigration (rate m).
- **m = 0.001** is expected to barely help (about 2.5 immigrant trees per generation).
- **m ≈ 0.1** should outweigh selection. Literature: m ≈ 0.1 for the 50 ha Barro Colorado plot (Etienne 2005; Leigh 2007).
- **What it won't fix:** the edge advantage stays in the comparison, and rescue by immigrants may shrink the extinction debt.

**Test (local, no HPC jobs), started 04/12:**
- **World:** small world 10 × 10 × 50; start = species 1–50 in every cell (*not* in the pool, so the label burn-in still works).
- **Pool:** 500 equally common species (labels 1001–1500), each with a λ: SD 0.8; DD narrow U(0.6, 1.0); DD wide U(0.2, 1.4).
- **Immigration:** with probability m, a random pool species replaces a random tree in a random habitat cell. ν (brand-new species) is switched off in the test.
- **Design:** 3 scenarios × m ∈ {0.01, 0.1} × 3 seeds = 18 runs, max_gen 20,000.
- **After B:** random loss (μ = 1), 5 cells (5%) every 100 generations down to 95%. Richness, top species' share, mean λ, and mean λ in edge vs centre cells are recorded at each step (right after the loss, and at the end of each interval).
- **Same rules as before:** top species < 50% of trees, start forgotten. Plus: how big is the habitat-loss effect (the extinction debt) at each m?

### 04/12: metacommunity test results (18 runs, local; HPC use still 0/100)
Figure: `images/part3_meta_test.png`. Means of 3 seeds; random loss (μ = 1); k = 100.

**1. Monodominance is fixed at both m.** Top species' share of trees at B:

| | SD | DD narrow | DD wide |
|---|---|---|---|
| m = 0.01 | 0.06 | 0.27 | 0.14 |
| m = 0.1 | 0.01 | 0.01 | 0.02 |

(Without a pool: 0.74–0.98.) Only DD narrow at m = 0.01 goes above 0.5, and only at 95% loss (0.52).

**2. The Part 2 label burn-in works in ALL 18 runs.**
- m = 0.01: B = 709 – 14,336 generations;
- m = 0.1: B = 112 – 212.

**3. Richness before loss (species at 0% loss):**

| | SD | DD narrow | DD wide |
|---|---|---|---|
| m = 0.01 | 211 | 161 | 139 |
| m = 0.1 | 473 | 468 | 450 |

- At m = 0.01, DD already has fewer species *before* the loss (selection), and mean λ is pulled below 0.8 (narrow 0.64, wide 0.36). **The edge-advantage confound is still partly there.**
- At m = 0.1, the baselines are almost equal, and mean λ for narrow is 0.78 (≈ 0.8). **This is a fair baseline.** Wide is still 0.61.

**4. Habitat loss effect: DD loses MORE species than SD, and wider variation loses more** (this matches de Jager and Pos). Species remaining at 95% loss, as % of pre-loss richness:

| | SD | DD narrow | DD wide |
|---|---|---|---|
| m = 0.01 | 18% (211 → 39) | 10% (161 → 16) | 5% (139 → 7) |
| m = 0.1 | 25% (473 → 117) | 19% (468 → 90) | 10% (450 → 47) |

**5. Short dispersers take over as habitat is lost** (like de Jager and Pos Fig. 2). Mean λ at m = 0.1 for DD wide goes from 0.61 → 0.32; for DD narrow 0.78 → 0.72.

**6. Spatial sorting** (DD wide, at B): mean λ in edge cells 0.54 vs centre 0.64 (m = 0.1); 0.31 vs 0.37 (m = 0.01). **There is sorting, but it's modest.**

**7. Extinction debt** (species lost in the 100 generations *after* a step, averaged over the steps at 25, 50 and 75% loss):
- m = 0.01: 5–6 species per step (≈ 4% of richness) → **the debt is visible**;
- m = 0.1: −0.7 to 3 → **essentially rescued by immigrants**, as predicted.
- At m = 0.1 there are 450–473 species among 5,000 trees with a pool of 500, so the local forest is mostly a *sample of the pool*. Its losses then mainly reflect fewer trees (an area effect) rather than drift-driven extinction.

**Trade-off between the two m values:**

| | m = 0.01 | m = 0.1 |
|---|---|---|
| stops one species dominating | ✅ | ✅ |
| label burn-in | ✅ (slower) | ✅ (fast) |
| SD and DD equal before loss (no confound) | ❌ partly confounded | ✅ (narrow) |
| extinction debt visible | ✅ | ❌ rescued |
| local dynamics (not just sampling the pool) | ✅ | ❌ mostly sampling |

**Possible middle ground:** m ≈ 0.03, to test. Other open choices:
- pool size (500, equal abundances);
- immigrants weighted by λ (as in de Jager and Pos) or not;
- whether to keep ν for new species.

**Caveats:** only 3 seeds; random loss only; k = 100; it's a test script, not yet in the model code.

### 04/12: pool decision: neutral metacommunity (option B)
**My decision:** immigrants come from a **neutral pool**, not 500 equally common species.
- **θ ≈ 50** (the BCI estimate: Hubbell 2001; Etienne 2005).
- The pool holds **100,000 trees**.
- The pool is built with the neutral sampling rule: tree *i* is a new species with probability θ/(θ + i − 1); otherwise it copies a random earlier tree.
- **Example pool:** 401 species. The top species makes up 5.4% of the trees and the top 10 make up 32%. There are 56 singletons, and 145 species have ≤ 10 trees.
- **Expected species** E[S] = Σ θ/(θ + i − 1): 55 in 100 trees, 231 in 5,000, 381 in 100,000.
- **Immigrant chance ∝ pool abundance × λ** (λ-weighting chosen 04/12). **Local ν dropped (confirmed 04/12):** ν now lives inside the pool's θ.
- Still to set: m (testing 0.03).

### 04/12: m = 0.03 test results (25 runs, local; HPC use still 0/100)
- **Set-up:** m = 0.03, the same test script with the **equal** 500-species pool (the neutral pool isn't built yet), random loss, k = 100, 5 seeds.
- **Pools compared:** equal arrival chances, and arrival chance ∝ λ (DD only).

| | SD | DD narrow (equal / λ-weighted) | DD wide (equal / λ-weighted) |
|---|---|---|---|
| burn-in B (generations) | 268–503 | 378–540 / 532–1,247 | 1,015–1,480 / 1,258–4,270 |
| top species share at B | 3% | 5% / 7% | 8% / 10% |
| species before loss | 355 | 340 / 337 | 292 / 292 |
| mean λ before loss | 0.80 | 0.71 / 0.71 | 0.43 / 0.47 |
| **% species left at 95% loss** (SD across seeds ≤ 1.8) | **17.9%** | **10.8% / 10.9%** | **4.9% / 4.9%** |
| mean λ at 95% loss | 0.80 | 0.65 / 0.65 | 0.25 / 0.26 |
| debt: species lost in the 100 generations after the 25, 50, 75% steps | 0.7 (0.2%) | 10.1 (3.0%) / 8.5 (2.5%) | 3.7 (1.3%) / 9.3 (3.2%) |

**Conclusions:**
- All 25 runs forgot their start, and no species dominated.
- The ranking SD > narrow > wide is the same at m = 0.01, 0.03 and 0.1. It's clear: the seed-to-seed spread is ≤ 1.8 percentage points.
- **Narrow DD is nearly a fair baseline:** 340 vs 355 species. Wide DD is still filtered before the loss (292 species, λ 0.43).
- **The extinction debt is visible in DD** (2.5–3% per step). The debt measure is noisy (3 steps × 5 seeds).
- **λ-weighting barely changes the losses.** It slows the burn-in for wide DD.
- **Decision pending:** m = 0.03 as the main value?

## 9. Plan v4 (04/12, for my approval): immigration from a neutral metacommunity
**My decisions (04/12):**
- immigration from a **neutral pool** with θ = 50 and 100,000 trees;
- arrival chance ∝ **pool abundance × λ**;
- **m = 0.03** as the main value, with 0.01 and 0.1 as sensitivity scenarios;
- **local ν dropped**.

Everything else stays the same:
- small closed world (10 × 10 × 50), birth first, kernel and window;
- DD ranges: narrow 0.6–1.0 is the main one, wide 0.2–1.4 is the extreme scenario;
- loss schedule and patterns, k = 100;
- de Jager start, and the Part 2 label burn-in.

### 9a. The pool (new function `make_pool`)
- **Neutral sampling rule (Ewens / Chinese restaurant):** trees are added one at a time. Tree *i* is a new species with probability θ/(θ + i − 1); otherwise it copies the species of a random earlier tree. This is the same process as Part 2's coalescence, run forwards.
- **Output:** one row per pool species, with its abundance in the pool and its λ:
  - SD: 0.8;
  - DD: Uniform(lambda_range), drawn independently of abundance.
- **Expected size:** about 381 species (E[S] = Σ θ/(θ + i − 1)).
- **One new pool per run (per seed).** The abundances are drawn first, so SD and DD runs with the same seed share the same pool abundances. Only the λ values differ, which removes one source of noise from the comparison.

### 9b. Labels
- Start species keep labels 1..n_start (n_start = 50 for the de Jager start).
- Pool species get labels n_start + 1 … n_start + S_pool.
- `first_new_label` = n_start + 1, so **the burn-in rule is unchanged**: the start is forgotten when every tree is a pool species.
- `lambda_of` has a fixed length (n_start + S_pool). `next_label` and the "grow if needed" code are removed, because no new labels are ever created.

### 9c. One birth attempt (the only change is the immigrant branch)
- **With probability m (immigration):** a pool species replaces a random tree in a random **habitat** cell.
  - The species is drawn with probability ∝ abundance × λ (`pool_weight = "lambda"`) or ∝ abundance (`"abundance"`, for checks).
  - The draws are made all at once per call, like the other random numbers.
- **Otherwise:** a normal birth, unchanged.
- **"Lost" now means absent from the landscape.** A pool species can come back later (rescue). This is the same meaning as de Jager and Pos's "species loss".

### 9d. Settings (`default_settings`)
- **Removed:** `nu`.
- **Added:** `m = 0.03`, `theta = 50`, `pool_size = 100000`, `pool_weight = "lambda"`.
- **Checks:**
  - 0 < m ≤ 1;
  - θ > 0;
  - pool_size a whole number ≥ 1;
  - pool_weight one of "lambda" or "abundance".

### 9e. Outputs (small additions)
- **Species table:** add each species' **pool abundance**. This lets us ask whether common pool species survive better, as well as long or short dispersers.
- **Species table:** add whether a species was **present at the end**, as well as its first absence (`extinct_gen`), because absent species can return.
- **Run output:** keep the pool (labels, abundance, λ).

### 9f. Tests (`test_part3.R`)
**Removed or replaced (they test ν):**
- "next_label went up";
- "no label reuse";
- the ν settings check;
- block 8, the reduction to Part 2 with ν′. This is replaced by the two pool checks below.

**New tests:**
1. **Pool against theory:** over 200 pools of 1,000 trees with θ = 50, the mean number of species ≈ E[S] = 152.7 (Part 2's formula). The number of single-tree species ≈ θ.
2. **Pool basics:** the abundances sum to pool_size; all λ are 0.8 in SD and within lambda_range in DD; SD and DD with the same seed have identical abundances.
3. **Weights:**
   - with `"abundance"`, a species with 10× the pool abundance arrives about 10× as often;
   - with `"lambda"`, λ = 1.0 vs 0.6 at equal abundance arrives about 1.67× as often (from many draws).
4. **Labels:** every label in the landscape is either a start label or a pool label; after the burn-in, all are pool labels.
5. **m = 1 check (neutral reduction):** in one cell with only immigration, local richness ≈ the expected number of distinct species in a weighted sample of the cell's trees from the pool, Σ [1 − (1 − p_i)^J].
6. **Immigrants only land in habitat cells** (destroyed cells stay NA).
7. **The settings checks above.**

All existing geometry, kernel, edge, zero-sum, loss and reproducibility tests stay (64 → about 70).

### 9g. Other files
- **`part3_pilot.R`:** use the new settings. The burn-in rows still apply.
- **`Part3_Workflow.md`:** update the model description, flowchart and section 6.
- **README diary:** an entry for 04/12.

### 9h. After implementation (before any HPC use)
- One local run per scenario (SD, narrow, wide) with the neutral pool, to check the burn-in time and runtime.
- Expected:
  - B of a few hundred to a few thousand generations;
  - 2–6 min per run.
- Then the pilot for k and the main runs, packed into ≤ 100 HPC jobs × 12 h.

### 04/12: plan v4 implemented
**`code/part3_model.R`:**
- New functions:
  - `make_pool_abundances(theta, pool_size)`: the neutral sampling rule;
  - `make_pool(s, first_label)`: labels, abundance, λ and arrival weight for each pool species.
- `init_landscape` builds the pool **before** drawing any λ, so SD and DD runs with the same seed share the same pool abundances. The state now holds `pool`; `next_label` is gone.
- `birth_attempts(state, m, ...)`: the immigrant branch places a pool species, drawn with `pool$weight`. `lambda_range` is no longer a birth argument.
- Settings: `nu` removed; `m = 0.03`, `theta = 50`, `pool_size = 100000` and `pool_weight = "lambda"` added, all checked by `check_settings`.
- Species table: gains `pool_abundance` and `present_end`. `extinct_gen` is now the first absence. `run_one` also returns the pool.

**`code/test_part3.R`: 81 checks, all PASS** (about 8 s). Key numbers:
- **Pool against theory:** 200 pools of 1,000 trees with θ = 50 gave a mean of **152.5 species** (theory 152.7) and **47.5 singletons** (theory 47.7).
- **Arrival weighting:** 10× the abundance gave **9.6×** the arrivals. λ 1.0 vs 0.6 gave **1.69×** (expected 1.67).
- **m = 1, a cell of 50 trees:** mean richness **31.83** (sampling expectation 31.80).
- **Unchanged:** geometry, kernel, edge, zero-sum, loss and reproducibility checks. The Part 2 ν reduction was replaced by the pool check against E[S].

### 04/12: full-model check after plan v4 (6 runs, random loss, local)
| Scenario | Seed | Pool species | B | Species before loss | Mean λ before | % species left at 95% | Mean λ at 95% | Minutes |
|---|---|---|---|---|---|---|---|---|
| SD | 1 | 396 | 343 | 134 | 0.80 | 36.6 | 0.80 | 1.0 |
| SD | 2 | 376 | 407 | 141 | 0.80 | 33.3 | 0.80 | 1.2 |
| DD narrow | 1 | 396 | 2,353 | 129 | 0.73 | 20.9 | 0.65 | 4.0 |
| DD narrow | 2 | 376 | 9,677 | 133 | 0.73 | 21.1 | 0.65 | 8.1 |
| DD wide | 1 | 396 | 4,654 | 111 | 0.49 | 13.5 | 0.27 | 5.6 |
| DD wide | 2 | 376 | **FAILED** | – | – | – | – | – |

- **The ranking holds:** SD > narrow > wide. The numbers are higher than in the equal-pool test (SD 18%, narrow 11%, wide 5%).
- **DD wide, seed 2, failed the burn-in.** After 20,000 generations, **one start species (λ = 0.31) still held 1,384 trees (27.7%)**.
- **DD narrow, seed 2, also took a long time** (B = 9,677).
- **Cause:** a start species with a short λ has the closed-edge advantage, and N·s ≫ 1, so selection keeps it; drift never removes it. The community has settled, but the label rule can't finish. This is the same problem as pilot step 1, now limited to the start species.

### 07/12: fix: start species all get λ = 0.8 in DD (`lambda_init = "mean"`, now the default)
**My decision:** in DD, every start species gets λ = lambda_sd = 0.8. Pool species keep their spread of λ values. SD is unchanged.

**Why:**
- The start (species 1–50, one tree each in every cell) is a computational device, like Part 2's maximum and minimum starts. Its only job is to be forgotten.
- 0.8 is above the mean λ that DD settles at (0.73 narrow, about 0.49 wide). So start species are slightly disadvantaged and get replaced, rather than kept by the edge advantage.
- What must be shown is that **results after B don't depend on the start**. Pilot step 2 tests this. de Jager and Pos also varied the starting λ distribution as a sensitivity analysis.

**Check to make:** whether a short-dispersing **pool** species also takes a large share at B. If it does, that's a real feature of the closed world, not a start artefact. The re-run records the top species' share at B and its λ.

**Code:**
- `draw_lambda` has a new option `how = "mean"`, which gives every species `lambda_sd`. The default is `lambda_init = "mean"`. The "uniform", "low" and "high" options are kept for the pilot.
- **Tests: 84/84 PASS.** The 3 new checks:
  - DD default start: all 0.8;
  - pool λ values are still spread out;
  - "uniform" still spreads the start species.

### 07/12: re-check with the λ = 0.8 start (6 runs, random loss, local): PASSES
| Scenario | Seed | B | Species before loss | Mean λ before | % species left at 95% | Mean λ at 95% | Top species at B (its λ) | Minutes |
|---|---|---|---|---|---|---|---|---|
| SD | 1 | 343 | 134 | 0.80 | 36.6 | 0.80 | 6.6% (0.80) | 1.2 |
| SD | 2 | 407 | 141 | 0.80 | 33.3 | 0.80 | 6.6% (0.80) | 1.2 |
| DD narrow | 1 | 421 | 138 | 0.75 | 24.6 | 0.66 | 8.5% (0.61) | 1.7 |
| DD narrow | 2 | 354 | 132 | 0.76 | 15.2 | 0.63 | 7.0% (0.65) | 1.7 |
| DD wide | 1 | 224 | 112 | 0.52 | 12.5 | 0.27 | 11.7% (0.39) | 1.6 |
| DD wide | 2 | 218 | 121 | 0.55 | 14.0 | 0.32 | 14.7% (0.35) | 1.5 |

**Results:**
- **Every run forgets its start, in 218–421 generations.** Before the fix: 2,353–9,677 generations, and one failure.
- **No takeover:** the top species holds 7–15% of the trees.
- **In DD, the top species is a short-dispersing pool species** (λ 0.35–0.65). The edge advantage is still present, but mild, and it's now part of the equilibrium rather than a start artefact.
- **The ranking holds:** SD (33–37%) > narrow (15–25%) ≈ wide (13–14%). Narrow and wide now overlap with 2 seeds, so more replicates are needed.
- **Runtime: 1.2–1.7 min per run.** Roughly 400 runs per 12 h single-core job, so the HPC budget is not a constraint.

### 07/12: why starting every species at λ = 0.8 is defensible
1. **The start is an initial condition, not an ecological state.** Every simulation needs one. Every cell holding species 1–50, one tree each, has no real-world counterpart; it's like Part 2's maximum and minimum starts. What we measure is the community **after** the start is forgotten (B), which by definition contains no start species. So their λ can't affect any result after B. Pilot step 2 checks this.
2. **Why the old start failed: a priority effect created by the start design.**
   - Each start species begins with **100 trees spread over all 100 cells**, while an immigrant arrives as **one tree in one cell**.
   - Combine that head start with an extreme short λ (e.g. 0.31, which keeps its seeds on the grid) and one founder can become a permanent dominant.
   - In real communities, early arrivals can dominate (priority effects; Fukami 2015 – *to verify*). But this priority effect came from our artificial start, not from the question.
3. **λ = 0.8 makes the founders "typical" species.** It's the SD value and the median of de Jager and Pos's DD communities. So it's the least informative choice: no founder starts with an extreme trait.
4. **It errs in the right direction.** 0.8 is slightly above the mean λ that DD settles at (about 0.75 narrow, about 0.53 wide). Founders are slightly disadvantaged, so the start is forgotten sooner, which is the purpose of a burn-in.
5. **Precedent:** de Jager and Pos varied the starting λ distribution (low or high) as a sensitivity analysis. Pilot step 2 does the same: if "uniform", "low" and "high" starts reach the same community after B, the choice doesn't matter for the results.

**Limitation to state:** the founders' λ affects how long the burn-in takes, not what we measure. That claim has to be shown, which pilot step 2 does.

## 10. Plan: pilot step 2 (07/12, for my approval)
**Two questions:**
- **A.** Does the community after B depend on how we started?
- **B.** How fast is the extinction debt paid after a loss step, and is k = 100 justified?

**Setting:** local, laptop with sleep blocked, about 45 min on 11 cores. **No HPC jobs** (still 0/100).

### 10a. Part A: do different starts reach the same community? (60 runs)
| Scenario | Starts compared | Replicates | Runs |
|---|---|---|---|
| SD | de Jager; max (every tree its own species) | 5 | 10 |
| DD narrow (0.6–1.0) | de Jager with start λ = "mean" (default), "uniform", "low", "high"; max | 5 | 25 |
| DD wide (0.2–1.4) | the same 5 | 5 | 25 |

- **Each run:** burn-in until the start is forgotten (B), then **1,000 more generations** in intact habitat. Every generation records richness, species per cell and mean λ. At B and at B + 1,000, it also records the top species' share and its λ.
- **Failures are kept, not crashed.** If the start isn't forgotten within 20,000 generations, the run saves what's left (start trees, their λ). I expect "low" and "uniform" to fail sometimes in wide. That would itself document why "mean" is the default.
- **Pass if:**
  1. for the starts that finish, the mean richness and mean λ over B + 500 … B + 1,000 agree across start types: differences smaller than the replicate spread (about ± 2 SE);
  2. no trend after B: the means over B … B + 500 and B + 500 … B + 1,000 agree.
- **If it fails:** add a fixed margin after B (e.g. 500 generations) and re-check, as planned in section 6.

### 10b. Part B: how fast is the debt paid? (30 runs)
| Scenario | Patterns | Replicates | Runs |
|---|---|---|---|
| SD, DD narrow, DD wide | μ = 1 (random), μ = 5 (clustered) | 5 | 30 |

- **Each run:** burn-in, then the **full 19-step schedule with k = 1,000** instead of 100. That's 19,000 generations, about 10 min per run. Each step then has a long window to see where richness settles.
- **For each step:**
  - R(0) = richness right after the step;
  - P = the plateau, the mean richness over 500–1,000 generations after the step;
  - debt D = R(0) − P;
  - **share paid by generation t** = (R(0) − R(t)) / D, averaged over replicates and over loss levels (low < 30%, middle 30–60%, high > 60%);
  - also the half-life (the generation at which half the debt is paid).
- **Why the full schedule, not one step from 0%:** one 5% step from intact habitat loses only a few species, which is smaller than the generation-to-generation noise. Averaging over 18 steps and 5 replicates gives a usable signal, and shows whether the speed changes with loss level.
- **Decision rule:**
  - if **≥ 75% of the debt is paid within 100 generations** → keep k = 100 ("nearly at equilibrium before the next step");
  - if much less → k = 100 means "loss faster than the community can adjust". That's still a valid scenario, since it's de Jager and Pos's gap ("time between habitat loss events"). Then **I decide**: keep k = 100 and describe it that way, or change k. The k = 20 and k = 500 sensitivity runs stay in the main plan either way.

### 10c. Code changes
- **`code/part3_pilot.R`:**
  - new pilot table: rows 1–60 for Part A, 61–90 for Part B, with columns scenario (lambda_range), start, lambda_init, mu, replicate; the seed is the row number;
  - Part A: 1,000 generations after B, and the top species' share at B and B + 1,000;
  - Part B: the full schedule with k = 1,000, plus each step's record;
  - burn-in failures caught and saved, not crashed.
- **Running all rows locally:** one shell line (the rows in parallel, 11 at a time, sleep blocked).
- **New `code/part3_pilot_analysis.R`:** reads the 90 result files and prints the two tables. It also draws `notes/images/part3_pilot2.png`:
  - (a) post-B richness by start type;
  - (b) post-B mean λ by start type;
  - (c) share of debt paid against generations after a step, by scenario;
  - (d) the same by loss level.
- **No changes to `part3_model.R`.** The tests are rerun first: 84/84.

### 10d. After the pilot
- Record the results and decisions (burn-in rule, k) in these notes and in the workflow.
- Diary entries for 04/12 and 07/12; commit.
- Then the HPC scripts (Part 1 template, many runs per job), one test job, and the main runs.

### 07/12: pilot step 2 results (90 runs, local; HPC use still 0/100)
Figure: `images/part3_pilot2.png`. Scripts: `code/part3_pilot.R`, `code/part3_pilot_analysis.R`. Results: `results/part3_pilot2/`.

**Part A: does the community after B depend on the start? Mostly no. PASS (marginal for DD wide richness).**

**Burn-in failures: 0 of 60.** The burn-in is fastest with the default start:

| Scenario | Start λ = 0.8 ("mean") | "uniform" | "low" | "high" | "max" |
|---|---|---|---|---|---|
| DD narrow | 302 (max 322) | 1,055 (2,062) | 843 (1,884) | 280 (355) | 306 (421) |
| DD wide | 247 (340) | 2,372 (4,683) | 2,165 (4,120) | 340 (352) | 214 (235) |
| SD | 276 (345) | – | – | – | 360 (473) |

*Median B, with the maximum in brackets.*

**Agreement between starts, measured over generations B+500 to B+1,000:**
- **Mean λ:** the largest difference between starts is 0.008 (narrow) and 0.007 (wide), against 2 SE of 0.008–0.009. Narrow settles at **0.72**, wide at **0.47**.
- **Richness:** the largest difference is 5.4 (narrow, 2 SE 6.3), 7.0 (wide, 2 SE 6.0) and 5.8 (SD, 2 SE 6.6). Wide's "uniform" start is lowest (111 vs 118), but its spread is the largest. With 5 starts and 5 replicates, a range just over 2 SE is expected by chance.
- **No trend after B:** the early and late means differ by ≤ 1.8 species and ≤ 0.012 λ.
- **Top species after B:** 6% in SD, 11–20% in DD.

**Conclusion:** the label burn-in plus the "mean" start is justified. No margin is needed.

**Part B: how fast is the debt paid? Most of it within about 100 generations, but it is small.**

**Per 5% step (k = 1,000), losses split into direct and delayed:**

| Scenario | Direct loss (species, at the step) | Delayed loss (species, over the next 1,000 generations) |
|---|---|---|
| SD | 3.4 | 1.1 |
| DD narrow | 3.8 | 1.4 |
| DD wide | 2.8 | 2.4 |

**Share of the debt paid by generation 100,** pooled over all steps and scenarios: **87%** (21-generation running mean).
- By scenario, the curves are noisy because each debt is only 1–2 species: narrow 46%, wide about 100%, SD 84%.
- Half-lives: 7–21 generations.

**Reading:**
- About two-thirds of each step's losses are immediate.
- The delayed part (the debt) is 1–2 species per step. It's largest in DD wide, where it's as big as the direct loss.
- Most of the debt is paid within 100 generations.

**Decision rule:** the pooled 87% is ≥ 75%, so **keep k = 100**. *(Pending my approval.)* The k = 20 and k = 500 sensitivity runs stay in the main plan.

**Note for the write-up:** with m = 0.03, immigration limits how far the debt can build up. The "how quickly" part of the question is mostly answered by the direct losses at each step, plus a small, quickly paid debt that is largest for wide variation in dispersal.

### 07/12: k decision
**My decision: keep k = 100**, justified by pilot step 2 (87% of the debt paid within 100 generations, pooled). The k = 20 and k = 500 sensitivity runs stay in the main plan.

## 11. Plan: HPC main runs (07/12, for my approval)
**Budget:** at most 100 jobs × 12 h for all of Part 3. This plan uses **22 jobs**: 1 test, 20 runs and 1 combine. That leaves 78 for reruns or an iteration (e.g. finer loss steps around a threshold).

### 11a. The run table (1,170 runs)
| Block | What varies | Scenarios × patterns | Replicates | Runs | Est. min per run | CPU hours |
|---|---|---|---|---|---|---|
| 1. Main | m = 0.03, k = 100 | 3 (SD, narrow, wide) × 3 (μ = 1, 3, 5) | **50** | 450 | 2 | 15 |
| 2. Sensitivity m | m = 0.01 and 0.1 (k = 100) | 3 × 3 | 20 | 360 | 1.5–4 | 17 |
| 3. Sensitivity k | k = 20 and 500 (m = 0.03) | 3 × 3 | 20 | 360 | 0.7–8 | 26 |
| **Total** | | | | **1,170** | | **≈ 58** |

**Why the replicate numbers:**
- **50 in the main block:** with 2 seeds, narrow (15–25%) and wide (13–14%) overlapped. The seed-to-seed SD is about 4–5 percentage points, so 50 replicates give an SE of about 0.7 points per cell, enough to separate them.
- **20 in the sensitivity blocks:** they only need to show the same direction.

**Seeds:** seed = 1000 × block number + replicate (each value of m or k is its own block). SD, narrow and wide with the same replicate share the **same seed**, so they also share the same pool abundances. That makes the comparisons paired.

**Run times** are from pilot 2: 0.045 s per generation in the loss phase and 0.07 s in intact habitat, measured with 11 runs in parallel on the laptop. The CX3 ran Part 1 at about laptop speed.

### 11b. Packing: 20 array jobs, about 3 h each
- **Job j runs rows j, j + 20, j + 40, …** That gives each job about 58 runs and a similar mix of cheap and expensive runs: about 3 h of work per job.
- **Walltime requested: 8 h** (about 2.5× margin); 1 CPU and 2 GB per job.
- **One file per run** (`results/part3_runs/run_XXXX.rda`), saved straight after each run.
- **Resumable:** a job skips any run whose file already exists. If a job hits its walltime, resubmitting the same job index finishes only the missing runs.
- **Wall-clock time:** if the queue starts all 20 jobs together, about 3–4 h from submit to results. Queue waiting time comes on top and can't be predicted.

### 11c. Files (copied from the Part 1 template)
| File | Runs on | Job |
|---|---|---|
| `code/part3_design.R` | sourced by the others | Builds the run table (block, scenario, μ, m, k, replicate, seed); no simulation |
| `code/part3_hpc.R` | each array job | Runs its share of the table with `run_one()`. With no `PBS_ARRAY_INDEX` it's a **local test**: 2 short runs into `sandbox/part3_hpc_test/`. Reads `JOB_INDEX` / `RUN_LIMIT` for the HPC test job |
| `code/part3_hpc.sh` | PBS | `#PBS -J 1-20`, walltime 08:00:00, ncpus = 1, mem = 2 GB; loads R; runs `part3_hpc.R` |
| `code/part3_hpc_test.sh` | PBS (1 job) | The same script, but job 1 limited to 2 runs (`RUN_LIMIT=2`), walltime 0:30:00. Checks modules, paths and saving |
| `code/part3_submit.sh` | HPC login node | Submits the array job, then the combine job with `depend=afterok` |
| `code/part3_combine.sh` + `code/part3_combine.R` | PBS (1 job) | Moves the logs; checks all 1,170 files exist; builds `results/part3_summary.rda` |

### 11d. What the combine step saves (small enough to commit: a few MB)
1. **runs:** one row per run (settings, seed, B, richness before loss, top species' share, mean λ at B, seconds).
2. **steps:** richness just before, right after and k later, for every step of every run.
3. **lambda_steps:** mean λ at the end of each interval.
4. **species:** every species alive at B (λ, pool abundance, first absence, present at the end), with the run's identifiers.
5. **trace:** richness and mean λ every 10 generations (for time plots).

**The per-run files stay on the HPC,** listed in `.gitignore`. Only the summary and the logs are committed.

### 11e. Tests and order of work
1. **New checks in `test_part3.R`:**
   - the run table has 1,170 rows, with unique ids and the expected counts per block;
   - SD, narrow and wide share seeds within a replicate;
   - job j's rows are exactly j, j + 20, … and every row belongs to exactly one job.
2. **Local test:** `Rscript code/part3_hpc.R` makes 2 runs into `sandbox/`, plus `part3_combine.R` on the sandbox files. Then commit and push.
3. **On the HPC:** `git pull`; `qsub code/part3_hpc_test.sh` (1 job), and check its output and log.
4. **`bash code/part3_submit.sh`** (20 + 1 jobs); `qstat` until done; then commit the summary and logs from the HPC; `git pull` on the laptop.
5. **Then (a separate plan):** the analysis script and the main figure.

### 07/12: HPC pipeline implemented and tested locally
**New files:** `code/part3_design.R` (run table), `part3_hpc.R`, `part3_hpc.sh`, `part3_hpc_test.sh`, `part3_submit.sh`, `part3_combine.sh` and `part3_combine.R`. `.gitignore` now ignores `results/part3_runs/*.rda`.

**Tests: 95/95 PASS.** The 11 new checks cover:
- the run table: 1,170 rows; 450 / 180 / 180 / 180 / 180 per block; balanced scenario × μ; the block settings;
- paired seeds, with identical SD/DD pool abundances;
- 20 jobs covering every run exactly once, with 58–59 runs each.

**Local test** (`Rscript code/part3_hpc.R`): job 1's runs 1 (SD) and 21 (DD wide):
- run 1: B = 410, 137 → 54 species, **36 s**;
- run 21: B = 193, 121 → 10 species, **47 s**;
- rerunning skips both (resume works);
- `part3_combine.R` on the 2 files builds every table.

**Revised estimate:** run files are about 20–40 KB each, and the summary will be about 9 MB. Real runs are about half the pilot estimate (the pilot ran 11 jobs in parallel), so:
- about 30 CPU hours in total, about 1.5 h per job;
- **walltime lowered to 4 h** (still about 2.5× margin; a shorter request usually starts sooner).

**HPC use: 0/100** (the pipeline will use 22).

### 07/12: HPC runs submitted
**Test job 120495 (1 job): PASS.**
- Runs 1 and 21 saved in 32 s and 43 s on cx3-6-3.
- The numbers are identical to the laptop (B = 410 / 193; 137 → 54 and 121 → 10 species), so runs reproduce across machines.

**Main pipeline:** array **120653[]** (20 jobs, walltime 4 h each) and combine job **120654** (held until all 20 succeed). Submitted 07/12 with `bash code/part3_submit.sh`.

**HPC use: 22 of 100 jobs** (1 test + 20 + 1 combine).

## 12. Plan: analysis and figures (07/12, for my approval)
**Rule:** every panel answers one part of the question.

| Part of the question | Hypothesis | Panel |
|---|---|---|
| Q1. Does variation in dispersal change **how many** species are lost, under random, fractal and clustered loss? | H1 (DD > SD; wide > narrow), H3 (pattern) | a, b, c |
| Q2. … and **how quickly**? | H4 (delayed loss, larger in DD) | d |
| Q3. Within DD, do **short or long** dispersers survive better? | H2 | e, f |

### 12a. Main figure (2 × 3 panels; main block only: m = 0.03, k = 100, 50 replicates)
**Colours:** SD green, DD narrow blue, DD wide orange (as in the pilot figures).

**a–c. Species remaining against habitat lost**, one panel per pattern (a random, b fractal, c clustered).
- y = richness 100 generations after each step, as % of richness at B; x = % habitat lost (0–95).
- Lines: mean of 50 replicates, with 95% CI bands.
- The same y-axis in all three, so the patterns can be compared.
- A light dotted line shows "% habitat remaining" (y = 100 − x) for reference.

**d. How quickly: immediate vs delayed losses.**
- For each scenario × pattern (9 bars, grouped by pattern), the **total species lost by 95%**, split into:
  - **immediate:** Σ (richness just before − right after) over all steps;
  - **delayed:** Σ (right after − 100 generations later), the extinction debt paid.
- Shown as % of richness at B, mean ± 95% CI.
- **Also reported in the text:** the habitat loss at which half the species are gone (L50), per scenario × pattern. "How quickly" along the loss gradient.

**e. Who takes over: mean λ of the trees against % lost** (narrow and wide; line type = pattern).
- Dashed line at 0.8, the SD value and the mean of both ranges.

**f. Who survives: species persistence against λ** (narrow and wide).
- Every species alive at B is "survived" if it was **never absent** until the end. Pool species that come back count as lost: they didn't persist.
- x = the species' λ in 8 bins; y = the proportion that survived (± 95% CI). Lines per pattern.
- Pooled over 50 replicates: about 6,000 species per scenario × pattern.
- **Backed by logistic regressions,** per scenario × pattern:
  1. `survived ~ λ`;
  2. `survived ~ λ + log(trees at B) + log(pool abundance)`.

  The odds ratio for λ is reported in the text. Model 2 asks whether λ matters *beyond* abundance (short dispersers are also more abundant at B).

### 12b. Table 1 (for the Results text)
Mean (95% CI) for each scenario × pattern:
- richness at B;
- % species remaining at 50% and at 95% loss;
- L50;
- the immediate and delayed shares;
- mean λ at B and at 95%.

**Paired differences:** SD − narrow and narrow − wide, paired by seed (same pool), mean (95% CI). Paired-by-seed differences are the cleanest test of Q1.

### 12c. Supplementary figure (robustness)
- **S1a, immigration:** % species remaining at 95% loss for m = 0.01, 0.03 and 0.1 (x), lines SD, narrow, wide.
- **S1b, time between steps:** the same for k = 20, 100 and 500.
- **The question it answers:** does the ranking SD > narrow > wide hold whatever m and k are? Panel d's delayed share against k also shows how quickly the debt is paid.
- **Data:** the sensitivity blocks (20 replicates), with the main block providing m = 0.03, k = 100. Patterns pooled, with each pattern also given in a table.

### 12d. Code
| File | Does |
|---|---|
| `code/part3_analysis.R` | Reads `results/part3_summary.rda` (or the sandbox test summary) and builds the derived tables: remaining-curves, the immediate/delayed split, L50, mean λ, survival by λ bin, regressions, paired differences, Table 1. Saves `results/part3_analysis.rda` and `results/part3_table1.csv`, and prints the key numbers |
| `code/part3_figure.R` | Main figure → `results/part3_figure.pdf` (+ a png copy in `notes/images/`); supplementary → `results/part3_figure_S1.pdf` |
| **Checks** (built into the analysis, stopping with an error if broken) | % remaining = 100 at 0% loss; immediate + delayed = total change; survival proportions in [0, 1]; every run of the main block present (450) |

**Order of work:**
1. Write both scripts and test them on the 2-run sandbox summary (a smoke test: numbers, not CIs).
2. When the HPC summary arrives: run them, look at the figure together, and adjust.
3. Write the Results numbers into `Part3_Writeup_reference.md` section 3.

**Not in the figure** (kept for the Discussion if needed): species per cell, top species share, spatial maps (`part3_simulation.png` can be a supplement).

### 12e. Implemented (07/12): smoke test on the 2 sandbox runs
- `code/part3_analysis.R` and `code/part3_figure.R` run on `sandbox/part3_hpc_test` and all checks pass.
  - SD random: 137 → 54 species (39.4% remaining).
  - DD wide random: 121 → 10 (8.3%).
  - In both, immediate + delayed = 100 − remaining.
- **Change from the plan: the baseline.** 100% = richness **just before the first loss step** (B + 100), not richness at B. The immediate and delayed losses then add up exactly to the total, and the chance turnover in the 100 generations before loss isn't counted as loss.
- **Issue found for panel f** (decide when the real results arrive):
  - Species turn over fast. About half the species alive at B are absent within 100 generations, *before any loss*: 73/142 SD, 72/121 DD wide. Only 2–6 per run are "never absent" until the end.
  - So "survived = never absent since B" mostly measures neutral turnover.
  - The analysis also saves `p_loss` (survival among species still unbroken at the start of loss) and `p_end` (present at the end, including by re-immigration). Note that re-immigration favours long λ, because the pool weights are abundance × λ.

## 13. Main results (07/12; HPC 1,170/1,170 runs, 0 failed; `results/part3_analysis.rda`, `results/part3_table1.csv`)

**Q1. How many species are lost?** DD loses more than SD, and wide loses more than narrow, under every pattern (H1 supported). The table gives % species remaining at 95% loss (mean of 50, with the 95% CI):

| | random | fractal | clustered |
|---|---|---|---|
| SD | 33.0 (32.0–34.1) | 31.9 (30.8–33.0) | 30.6 (29.6–31.6) |
| DD narrow | 23.0 (22.0–24.0) | 21.9 (20.8–22.9) | 21.4 (20.4–22.3) |
| DD wide | 10.9 (10.1–11.7) | 10.9 (10.2–11.7) | 10.8 (10.0–11.7) |

- **Paired by seed:** SD − narrow = 9.3–10.1 points; narrow − wide = 10.5–12.1 points. All CIs exclude 0.
- **L50** (the habitat lost when half the species are gone; median): SD 87–90%, narrow 78–81%, wide 61–64%.
- **Pattern (H3) matters little.** At 95% loss the patterns differ by 2.4 points or less. At 50% loss:
  - clustered loss is slightly *worse* for SD and narrow (84 vs 88, 75 vs 79 remaining);
  - but *better* for wide (64 vs 60).

**Q2. How quickly?**
- About half the species are lost immediately in every scenario (49–55%).
- DD adds more *delayed* losses within k = 100: SD 17–20%, narrow 22–25%, wide 36–38%. That's a delayed share of 26–29%, 28–32% and 41–43% (H4 supported).
- Paired difference narrow − wide in delayed losses: −12 to −15 points.

**Q3. Short or long dispersers?** Short dispersers win (H2 supported).
- **Mean λ of the trees:**
  - narrow 0.726 at B → 0.653 at 95% loss;
  - wide 0.494 → 0.265–0.280, where random loss gives the lowest value and clustered the highest.
- **The 481 species never absent from B to the end** (1.3% of 36,495):
  - narrow: median λ 0.61;
  - wide: median λ 0.24 (maximum 0.32).
- **Logistic regressions:** the odds ratio per +0.1 λ is 0.004–0.09; adjusted for trees at B and pool abundance it is 0.002–0.05.
- **Panel f's 8 bins are too coarse:** all the survivors fall in the lowest bin. To be fixed (see the reply of 07/12).

**Robustness (S1):** SD > narrow > wide holds at every m and k (% remaining at 95%, patterns pooled):
- k changes it little: SD 33.8 / 31.9 / 30.7 for k = 20 / 100 / 500.
- m matters more:
  - at m = 0.01, SD 27.1, narrow 14.0, wide 7.8;
  - at m = 0.1, SD 37.4, narrow 34.7, wide 19.5. SD and narrow converge under strong immigration.

### 13a. Figure fixes (07/12)
The main figure now has 5 panels:
- **a:** % remaining, with all 9 scenario × pattern lines in one wide panel. The pattern lines nearly overlap, which itself shows H3 is weak.
- **b:** immediate vs delayed losses.
- **c:** mean λ of the trees.
- **d:** proportion never absent against the species' **λ rank in its run** (1 = shortest disperser among the species alive at B), patterns pooled.
  - Rank 1: 39% (narrow) and 27% (wide) survive. Ranks 2–5: 14–30%.
  - Past rank 10: about 0 in wide; narrow stays at about 0.3% in total past rank 10, with a few at ranks 13 and 18.
  - Equal-width λ bins hid this.
- **e:** present at the end (returns by immigration allowed) against λ in 12 bins.
  - Highest at the shortest λ (29% wide, 33% narrow).
  - Then flat at about 6–10% (wide) and 16–23% (narrow), rising slightly at long λ.
