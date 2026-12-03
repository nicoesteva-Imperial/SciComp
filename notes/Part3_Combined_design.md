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
