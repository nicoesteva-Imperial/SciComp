# Campos *et al.* (2012): "Neutral communities in fragmented landscapes", explained

Campos, P.R.A., Neto, E.D.C., de Oliveira, V.M. and Gomes, M.A.F. (2012) 'Neutral communities in fragmented landscapes', *Oikos*, 121(11), pp. 1737–1748. doi:10.1111/j.1600-0706.2011.20336.x.
PDF: `notes/Oikos.pdf`. Notes written 03/12.

---

## 1. The paper in plain English

- **The model.** Take your Part 2 neutral model (zero-sum, point-mutation speciation ν, one death and one birth per step) and put the individuals on a **grid** (lattice), one per square.
- **Two changes from Part 2:**
    1. **Some squares are destroyed** (empty forever). A square survives with probability **p**, so p = 1 is intact and p = 0.6 means 40% is destroyed.
    2. **A dead individual can only be replaced by the offspring of one of its 4 direct neighbours** (up, down, left, right), not by anyone in the community. So species can only spread through **connected** habitat.
- They run this until it reaches equilibrium and then ask: **how many species are there, and how does that number grow as you look at bigger and bigger areas?** That second part is the **species–area relationship (SAR)**.
- **The surprising main result:** at equilibrium, a **more fragmented landscape holds MORE species** (after correcting for the area lost). Isolated patches can't be invaded by species from elsewhere, so each one evolves its own species.
- **Second result:** **how** the habitat is destroyed matters, not only how much. Scattering the destruction randomly gives more species than destroying the same amount in a few big blocks.

> **Important caveat (for your Discussion):** this is a **static** landscape at **long-term equilibrium**. The "extra" species come from **speciation** in isolated patches, which takes about 1/ν generations. With their ν = 10⁻⁶ that's around a million generations. The paper says **nothing about what happens right after habitat loss**, when existing species are being lost (extinction debt, de Jager and Pos 2026). That gap is a possible project.

---

## 2. Background ideas you need

### 2a. Species–area relationship (SAR)
- Count the species in a small square, then a bigger one, and so on. Bigger areas hold more species.
- The classic rule is **S = c·A^z**, where S = number of species, A = area and z = the "SAR exponent", typically 0.1–0.3.
- **What z means, with numbers:** if z = 0.25, doubling the area multiplies the species by 2^0.25 = 1.19 (19% more). If z = 1, doubling the area doubles the species, which happens when every patch has completely different species.
- **On a log–log plot** (log S against log A), S = c·A^z is a **straight line with slope z**. That's why all their figures use log axes.
- **"Biphasic" and "triphasic".** The SAR curve on a log–log plot isn't one straight line; it has 2 or 3 sections ("phases"):
    1. **Small areas:** almost every individual you add is a new species (slope near 1).
    2. **Middle areas:** the power law, a straight line with slope z (typically 0.1–0.3).
    3. **Very large areas** (bigger than species can spread): the slope goes back up towards 1, because far-apart regions share no species.

  With only nearest-neighbour dispersal they see 2 phases (the first one is missing); with longer dispersal they see all 3.

### 2b. Percolation (the physics behind the landscape)
- **Percolation** is a physics idea: randomly keep each square with probability p, then ask whether you can walk from one side of the grid to the other through kept squares (moving up, down, left or right).
- **A connected group of kept squares is a "cluster".**
- **The magic number p_c = 0.5927** (the percolation threshold):
    - **above it**, one giant cluster spans the whole grid (the "percolating cluster"), plus some small islands;
    - **below it**, there are only small isolated islands.
- **See `images/oikos_percolation.png`** (my 60 × 60 illustration; their grid is 1024 × 1024):
    - p = 0.8: 10 clusters, but the largest holds 99.5% of the habitat. Almost everything is connected.
    - p = 0.5927: 111 clusters, and the largest holds only 67%. Lots of orange islands and red single squares.
    - Bottom row, the same amount of habitat (70%) left in different ways: big compact holes leave **1** cluster, while random scattering leaves **29**.

![Percolation landscapes](images/oikos_percolation.png)

### 2c. The voter model
- Their model is a "**voter model**" (Durrett and Levin, 1996). Each step one random individual dies, and:
    - with probability **ν**, it's replaced by a **brand-new species** (exactly as in Part 2);
    - with probability **1 − ν**, it's replaced by the offspring of **one of its living neighbours** (up, down, left or right; destroyed squares don't count).
- **"Voter"** because it's like people copying a neighbour's opinion.
- **Compared with your `neutral_step`:** the only difference is *who can be the parent*. In Part 2 it's any of the other J − 1 individuals. Here it's at most 4 neighbours.

### 2d. Coalescence on a grid (how they computed it)
- They didn't simulate forwards (too slow for 1024 × 1024 ≈ 1 million squares). They used **coalescence** (Lecture 7, and your Part 2 stretch goal):
    - Put a "walker" on every living square; each walker is one lineage traced backwards in time.
    - Going backwards, a lineage moves to its parent's square, which is a neighbouring square, so the walker **steps to a random neighbour**.
    - **Two walkers landing on the same square = coalescence** (they share an ancestor), so they merge into one walker.
    - **Each step, a walker "dies" with probability ν = speciation:** that lineage founded a species. All individuals that merged into it belong to the same species.
    - Repeat until all walkers have died.
- Walkers **can't cross destroyed squares**, so each cluster is handled separately. They found the clusters with the **Hoshen–Kopelman algorithm** (a standard method for labelling connected clusters on a grid).
- They checked that the coalescence results match forward simulations.

---

## 3. Methods, with their numbers

| Thing | Their value | Compared with my Part 2 |
|---|---|---|
| Grid | **L = 1024**, so 1024 × 1024 = **1,048,576 squares** | J = 100, no space |
| Habitat kept | p = 1, 0.98, 0.9, 0.8, 0.7, 0.65, **0.5927** (threshold) | always "p = 1" |
| Speciation ν | **10⁻⁸ to 5 × 10⁻⁴** (tiny) | ν = 0.1 |
| Dispersal | 4 nearest neighbours (von Neumann); later a square kernel of side 2K + 1 = 15 (K = 7) and K = 10 | anyone in the community |
| Edges | closed (edge squares have fewer neighbours); periodic (wrapping) checked in Fig. 11, no difference | – |
| Method | coalescence, written in C | forward, in R |
| Replicates | **50 independent runs** per setting | 2 runs (max and min start) |
| Measure | S in sub-squares of increasing size, averaged over all positions | richness, octaves |
| Area correction | plot S against **A × p** (habitat area, not grid area) so that loss of area is separated from fragmentation | – |
| Single-square islands | **not counted** in S | – |

---

## 4. Results, figure by figure

**Fig. 1: intact grid (p = 1), SAR for 7 values of ν.** Log–log straight lines at small/middle areas (the power law), bending at large areas. A higher ν gives more species and a steeper line. Where the bend happens depends on 1/ν.

**Fig. 2: z against ν.** z grows with ν as **z ≈ ν^0.140**, which matches Rosindell and Cornell (2007).
- At ν = 10⁻⁶: z ≈ (10⁻⁶)^0.14 = 10^(−0.84) ≈ **0.14**.
- At ν = 10⁻⁴: z ≈ 10^(−0.56) ≈ **0.28**.

**Fig. 3: fragmented grids (p = 0.9, 0.8, 0.7, 0.5927), 4 values of ν.** With more fragmentation:
- the straight-line (power-law) part **shrinks**, and at p ≈ 0.7 it has almost gone;
- the curve turns into **S ∝ A** (slope 1) much earlier, because isolated patches each hold their own species;
- the effect is strongest at **low ν**.

**Fig. 4: total species against ν** (left; sample area 262,144 squares).
- At high p, S grows with ν as a power law.
- **Near p = 0.5927, S barely depends on ν at all.** **Ecological drift** dominates: each small cluster drifts until **one species** fills it. So S ≈ number of clusters, whatever ν is.
- In the extreme p → 0, S → A × p (every square is its own cluster and its own species).

**Fig. 5–6: species on the giant cluster only.**
- The power law lasts longer there.
- **Even the connected cluster gains species as p drops.** As p drops, the giant cluster is joined by **narrow corridors** one square wide. One species can "**block the corridor**", so the two sides evolve separately. (Look at the corridors in the p = 0.5927 panel of my figure.)

**Fig. 8: fraction of all species that live on the giant cluster (f_perc).**
- It rises with ν and falls with fragmentation.
- At low ν, most species live in the small isolated islands. Those are the **most extinction-prone** species: small populations, cut off from everywhere else.

**Fig. 9–10: topology (random scattering vs compact chunks), the same amount of habitat (p = 0.9 or 0.8).**
- Using 1, 2, 4, 6 or 10 big holes gives the **same** SAR.
- **Random dilution gives clearly more species.** z = **0.169** for random vs **0.135** for compact (p = 0.8, ν = 10⁻⁶).
- **Their conclusion:** "**The topology of fragments and not the loss of area is the relevant mechanism shaping the SAR.**"

**Fig. 11:** closed vs periodic edges make no difference.

**Fig. 12: longer dispersal (square kernel, K = 7).**
- The full 3-phase SAR comes back, even at p = 0.5927.
- z hardly depends on p any more. When individuals can jump over gaps, fragmentation stops mattering.

---

## 5. Their conclusions
1. Fragmentation changes the **shape** of the SAR: the power-law part shrinks.
2. **More fragmented ⇒ more species at equilibrium** (per unit of habitat), through isolation plus speciation.
3. **How** habitat is lost (topology) matters more than how much.
4. Longer dispersal removes most of the fragmentation effect.
5. They offer this as a **null model**: what fragmentation does with no niches and no species differences.

---

## 6. Critical reading (useful for your Discussion)
- **The time scale is unrealistic for conservation.** The "fragmentation adds species" result needs ~1/ν generations of speciation (10⁶–10⁸). Real habitat loss plays out over decades. On that time scale species are **lost** (extinction debt), not gained: see de Jager and Pos (2026), Halley and Iwasa (2011), Haddad *et al.* (2015).
- **Static landscapes:** habitat is destroyed **before** the community exists. In reality, destruction hits a community that is already there.
- **"Species" in single-site islands are not counted,** and many island species have very few individuals. They'd be the first to go in any real disturbance.
- **Nearest-neighbour dispersal is extreme.** Their own Fig. 12 shows the results change with longer dispersal.
- **The "fragmentation is good" result** fits the Fahrig (2017) side of the debate. de Jager and Pos (2026) cite Campos *et al.* for exactly that.

---

## 7. Can I replicate it? Yes, scaled down

**What's impossible in R in the time available:** 1 million squares with ν = 10⁻⁸. They used C plus coalescence, and even then it was heavy.

**What's realistic:**

| | Theirs | Mine (suggestion) |
|---|---|---|
| Grid | 1024 × 1024 | **32 × 32** (1,024 squares) or **64 × 64** (4,096) |
| ν | 10⁻⁸ to 5 × 10⁻⁴ | **10⁻³ to 10⁻²** (faster to equilibrium) |
| p | 0.5927–1 | the same values |
| Replicates | 50 | 50+, **on the HPC** (each run is independent, like Part 1) |
| Method | coalescence | **forward** (built on `neutral_step`), with coalescence as an optional extra |

**Rough timing** (from Part 2, about 19 µs per step; the neighbour lookup will add some):
- **Grid size:** a 32 × 32 grid at p = 0.8 holds about 820 individuals, so one generation ≈ 410 steps.
- **Generations needed:** in Part 2, forgetting the start took about 2/ν generations. On a grid it's longer, because lineages wander rather than mixing freely. For ν = 0.01, expect several hundred to a few thousand generations.
- **So:** roughly seconds to a minute per run, which is fine for an HPC array of hundreds of runs. We'd measure the exact time before planning the budget.

**What carries over directly from Part 2:**
- species labels with `next_label`;
- `species_richness` and `species_abundance` (octaves still work);
- the **exact burn-in rule** (all labels newer than the start). It works unchanged on a grid.

A **built-in check**:
- If I let a dead individual be replaced by **anyone** (not just neighbours), the grid model *is* the Part 2 model.
- So with J = 100 and ν = 0.1 it must give E[S] ≈ 25.9.
- That's a strong test that the grid version is correct.

---

## 8. Ideas for my project, building on Campos *et al.*
Iterate from replication to something new. **Ideas only, nothing decided.**

1. **Replicate (scaled down).** Static random landscapes at several p and ν, run to equilibrium, measure total S and the SAR (S in nested squares). Check the two headline results:
    - (a) S per unit of habitat rises as p falls;
    - (b) near p = 0.5927, S barely depends on ν.
2. **Topology.** Random dilution vs compact chunks at the same p (their Figs. 9–10). Do I also get more species with random loss?
3. **New: add time** (the gap between Campos and de Jager and Pos). Start from an **intact** community at equilibrium, then destroy habitat (random vs compact) and follow richness every generation. Questions:
    - How many species are lost immediately, and how many later (extinction debt)?
    - How long does relaxation take?
    - **Does Campos' "fragmentation bonus" ever appear, and after how many generations compared with the debt?** Short term: random loss might lose more species (de Jager and Pos). Long term: random might win (Campos). **Where do the curves cross?**
4. **Dispersal distance** (their Fig. 12): neighbours only vs a wider square kernel. Does longer dispersal reduce the extinction debt?

**One-sentence research question (draft for step 3):**
*"After habitat loss in a neutral community, does random (scattered) destruction lose more or fewer species than compact destruction, and does the answer change between the short term (extinction debt) and the long-term equilibrium predicted by Campos et al. (2012)?"*

This uses Campos *et al.* (2012), de Jager and Pos (2026), Thompson *et al.* (2019), Halley and Iwasa (2011), Tilman *et al.* (1994) and Hubbell (2001) naturally, and needs HPC for the sweep (p × pattern × ν × replicates).

---

## 9. Glossary
- **Lattice / grid:** squares in rows and columns, each holding one individual or destroyed.
- **p (occupancy):** the probability a square is habitat; 1 − p = the fraction destroyed.
- **Random dilution:** each square destroyed independently at random.
- **Compact fragmentation:** destruction in a few big square blocks (N_frag blocks of side L_frag).
- **Cluster:** a group of habitat squares connected by up/down/left/right moves.
- **Percolating (giant) cluster:** the cluster that spans the whole grid.
- **Percolation threshold p_c = 0.5927:** below it, no spanning cluster.
- **Von Neumann neighbourhood:** the 4 squares up, down, left and right. (Moore would include the diagonals, giving 8.)
- **SAR exponent z:** the slope of log S against log A.
- **Voter model:** dead individuals are replaced by a copy of a neighbour.
- **Hoshen–Kopelman:** an algorithm that labels clusters on a grid.
- **Closed vs periodic boundaries:** whether the grid's edges wrap round.
- **f_perc:** the fraction of all species living on the giant cluster.
