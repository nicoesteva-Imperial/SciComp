# Part 2 – Neutral model of an ecological community: everything I need to know

Compiled on 27/11/2026 from the coursework brief and the lecture slides, as a starting point for designing my solution. 

Source tags: **[Brief]** coursework PDF · **[L1]** Lecture 1 (intro, coding skills) · **[L4]** Lecture 4 (neutral theory) · **[L5]** Lecture 5 (applications) · **[L7]** Lecture 7 (coalescence)

---

## 1. The task in one page [Brief]

**Goal:** characterise an ecological community from a neutral model simulation. *"A key aim of this part is writing a reproduceable simulation."*

**The figure: one figure with two panels**

| Panel | Must show |
|---|---|
| **a** | A **time series of species richness** comparing two initial conditions: **maximum** possible initial richness (every individual is a unique species) and **minimum** possible (all individuals are the same species) |
| **b** | The **species abundance distribution (SAD) at dynamic equilibrium** from **both** initial conditions, as **octaves** in a **bar plot**. It must show an **average** community structure, *"not a single reading which is subject to the fluctuations around dynamic equilibrium"* |

**Report:** a 100-word caption plus at most 150 words picking out one or two interesting findings, interpreted biologically with reference to the lectures and the model specification.

**Default parameters** (the submitted figure must use these):

| Parameter | Symbol | Default |
|---|---|---|
| Community size | J | 100 individuals |
| Time series duration | T | 200 generations |
| Speciation rate | ν | 0.1 |

**Hard requirements: checklist**
- [ ] One R file that, when **sourced** with the **project root** as the working directory, runs **without errors**
- [ ] Runs in **at most one minute**
- [ ] Reproduces **exactly** the figure I hand in
- [ ] Saves it to **`results/`** as a **PDF** with a **sensible filename**
- [ ] A **clear place at the top** to change parameters
- [ ] Works **seamlessly with alternative inputs**: *"may be tested using parameter values substantially different from the defaults"*, and *"top marks … for solutions that run correctly without modification across a wide range of sensible parameter values"*
- [ ] No HPC needed for Part 2 (the README's table says so too)

**Clues given in the brief**
- Write **useful little functions** that can be **made and tested in isolation**, then build on them. They may be reused in **Part 3**.
- Describe a community as a **vector of integers**, where each entry is a **species identity**.
- A useful function: simulate the community for **one generation** and return the result.
- If the community has *x* individuals, **x/2 neutral steps = one generation**.
- In each neutral step, one individual **dies** and is replaced by the **offspring of another individual**. **The dead individual cannot be replaced by its own offspring.**
- The offspring is an **entirely new species** with probability **ν**; otherwise it **inherits its parent's species**.
- Another useful function turns a community vector into **octaves** (section 4).
- Neutral models reach a **dynamic equilibrium**. A **burn-in followed by a data-collection period** is a useful way to capture it quickly.

**Stretch goal (disproportionately hard):** use a **coalescence** algorithm to produce part or all of the figure, so that much larger communities can be simulated within the minute (section 7).

---

## 2. The model in words [L4, L5, Brief]

### What "neutral" means [L4]
> *The demographic properties of an individual (birth, death, dispersal, speciation) are independent of its species identity.*

- It is an **assumption**, not a claim that species really are equivalent.
- It is **not** "all species are the same". Species still end up with different abundances, as an outcome of chance.
- Abundances change only through **ecological drift** (chance), like genetic drift.

### Which neutral model? [L4]
Neutral models differ in three choices. Part 2 is the simplest combination, the one the slide calls *"your exercise questions"*:

| Choice | Part 2 uses | Meaning |
|---|---|---|
| Community size | **Zero-sum** | Always exactly **J** individuals. Every death is immediately followed by a birth |
| Speciation mode | **Point mutation** | A **single individual** becomes a brand-new species instantly |
| Space | **Non-spatial** | One well-mixed community: any individual can be the parent of any replacement |

(For comparison, Hubbell's 2001 model is zero-sum + point mutation + *spatially implicit*, with a metacommunity feeding a local community.)

### One neutral step [L4, L5, Brief]

```
 before:   [ A  B  B  C  A  D  B  A ]       J = 8 sites, always full

 1. DEATH        pick one individual at random → it dies, its site is empty
                 [ A  B  B  _  A  D  B  A ]

 2. REPLACEMENT  fill the empty site:
      with prob. 1 − ν :  offspring of ANOTHER individual (not the one that died),
                          chosen at random → same species as that parent
                          [ A  B  B  B  A  D  B  A ]     (parent was a B)
      with prob. ν     :  a BRAND-NEW species, never seen before
                          [ A  B  B  E  A  D  B  A ]

 after:  still J = 8 individuals
```

- **Species are lost** when the last individual of a species dies (extinction by drift).
- **Species are gained** only by speciation.
- "New species" means **never seen before in the run**, not just "absent right now".

### What a generation is [Brief, L7]
- **One generation = J/2 neutral steps** (*"one generation is n/2 steps"*, L7).
- So T = 200 generations with J = 100 is 200 × 50 = 10,000 neutral steps.
- Panel a's time axis is in **generations**.

---

## 3. Key concepts with pictures

### 3.1 The two starting communities [Brief]

```
 MAXIMUM initial richness (J = 8):   [ 1  2  3  4  5  6  7  8 ]   → richness = J
 MINIMUM initial richness (J = 8):   [ 1  1  1  1  1  1  1  1 ]   → richness = 1
```

### 3.2 Dynamic equilibrium [L5, L7]
- With speciation, richness settles where **speciation balances extinction**.
- At equilibrium, the **number** of species fluctuates around a stable level, but **which** species are present keeps changing (turnover).
- Expected panel a shape [L1: "richness rises from low initial richness and falls … from high, converging to a similar equilibrium"]:

```
 richness
   J ┤●
     │ ●
     │  ●●
     │    ●●●                         ← starts at max richness, falls
     │       ●●●●∿∿∿∿∿∿∿∿∿∿∿∿∿∿∿∿∿∿∿∿  ← both fluctuate around the same level
     │       ○○○○∿∿∿∿∿∿∿∿∿∿∿∿∿∿∿∿∿∿∿∿     (dynamic equilibrium)
     │    ○○○
     │  ○○                            ← starts at min richness, rises
   1 ┤○
     └───────────────────────────────────► time (generations)
       |←─ approach ─→|←── equilibrium ──→|
```

How fast the two curves converge, and whether they cross, is something to find out, not something to assume.

### 3.3 Burn-in vs data collection [Brief, L5]

```
 time ──────────────────────────────────────────────────────────────────►
 |←────── BURN-IN ──────→|←────────── DATA COLLECTION ─────────────→|
  not yet at equilibrium    at equilibrium: take several snapshots
  → throw away             (octaves) spread out in time → AVERAGE them
                             ↓       ↓       ↓       ↓       ↓
                          snap 1  snap 2  snap 3  snap 4  snap 5
```

- The **burn-in** must be long enough to reach equilibrium from **both** starting points.
- Panel b must be an **average** over the data-collection period, because any single snapshot is noisy (*"fluctuations around dynamic equilibrium"*).
- Snapshots taken very close together are nearly identical, so they add little information.

### 3.4 Time to equilibrium scales with J [L7]
- *"Time to reach equilibrium proportionate to n"* (in generations).
- So the number of **neutral steps** to equilibrium is **O(J²)**: J generations × J/2 steps each.
- That matters because the code must cope with **"substantially different"** parameters: a burn-in that works for J = 100 may be far too short for J = 1000.

---

## 4. Species abundance octaves [Brief, L4]

### Definition [Brief]
Octave *n* counts the **number of species** whose abundance *a* satisfies **2^(n−1) ≤ a < 2^n**:

| Octave n | Abundance range | Range in words |
|---|---|---|
| 1 | 1 | singletons |
| 2 | 2–3 | |
| 3 | 4–7 | |
| 4 | 8–15 | |
| 5 | 16–31 | |
| 6 | 32–63 | |
| 7 | 64–127 | |
| … | 2^(n−1) to 2^n − 1 | each bin is twice as wide as the previous one |

### Worked example (by hand)
Community (J = 12): `[ 3  1  1  5  3  1  7  1  1  3  8  1 ]`

1. **Count each species:** species 1 → 6, species 3 → 3, species 5 → 1, species 7 → 1, species 8 → 1
2. **Abundances:** 6, 3, 1, 1, 1
3. **Bin them:**
   - Octave 1 (abundance 1): species 5, 7 and 8 → **3**
   - Octave 2 (2–3): species 3 → **1**
   - Octave 3 (4–7): species 1 → **1**
4. **Octave vector:** `3, 1, 1`

Checks: the octave counts add up to the number of species (3 + 1 + 1 = 5); the abundances add up to J (6 + 3 + 1 + 1 + 1 = 12).

### Why octaves? [L4]
- Hubbell (2001) plotted tropical-forest SADs in **powers-of-2 bins** (1, 2, 4, 8, … 512).
- The neutral model fitted the data well, **including the rare species**, which a lognormal distribution underestimated.
- Octaves let communities with very different abundances share one readable axis.

### Things to think about when averaging
- Different snapshots can produce octave vectors of **different lengths**, for example if the most abundant species crosses a power of 2.
- Panel b shows both initial conditions. At equilibrium, they should look **broadly similar** [L1, expected findings].

---

## 5. Numbers worth knowing

| Quantity | Value / formula | Source | Use |
|---|---|---|---|
| Steps per generation | J/2 | Brief, L7 | Converting steps ↔ generations |
| Time to equilibrium | ∝ J generations, so O(J²) steps | L7 | Sizing the burn-in; runtime |
| θ (fundamental biodiversity number) | θ = ν(J − 1)/(1 − ν) | L7 | 11 for the defaults |
| Expected equilibrium richness | Σ θ/(θ + i), summed over i = 0 … J − 1 | L7 notes | **≈ 25.9** for J = 100, ν = 0.1 |

The ≈ 25.9 figure is a **sanity check**: once both curves have settled, their long-run average should be near it. It is not a target to force the code towards.

---

## 6. Good practice from Lecture 1 that applies here [L1]

- **Process, not result:** the GitHub history and the development diary are assessed. Commit small steps and record decisions and dead ends.
- **Small functions, tested in isolation**, then combined.
- **Seeds:** the same seed gives the same "random" sequence, which is how the figure can be reproduced **exactly**.
- **Build in a timer.** The one-minute limit is a hard requirement.
- **Test locally** to learn how runtime grows with J and T.
- Figures need **clear axis labels** (and a caption), and the brief says to use published papers as a quality guide.

### Properties worth testing (ideas, not code)
Like in Part 1, a random model is tested through things that must **always** be true:
- The community size **never changes** (zero-sum).
- The dead individual is **never** replaced by its own offspring.
- With **ν = 0**, richness can **never increase**.
- With **ν = 1**, every replacement is a new species.
- Every new species label is **unique**: it has never existed earlier in the run.
- The **minimum-richness** start has richness 1; the **maximum-richness** start has richness J.
- For the octaves: the counts add up to the **number of species**; the hand-worked example in section 4 gives `3, 1, 1`; a community of J identical individuals gives a single species in the right octave.
- The same seed gives **identical** output.
- Edge cases: very small J (e.g. 2), very large J, ν close to 0 or to 1, T = 0 or 1.

---

## 7. Stretch goal: coalescence [L7]

Full explanation: [`notes/Coalescence.md`](Coalescence.md).

### Professor's answer (received 02/12)
1. **Does the coalescence forgetting-time reference count towards the stretch goal?** Yes. The stretch goal is deliberately open-ended, so more could be done, but **don't return to it until Part 3 is well underway**.
2. **What was intended:** panel b from coalescence (the slide-58 algorithm, giving abundances) and panel a forward in time, so that larger parameter values can be simulated within the time limit.
3. **My understanding of coalescence is correct.** He didn't check the equations themselves.

**Decision:** park the stretch goal. Part 2 stays as it is (forward panel a + panel b, coalescence reference line). If time allows after Part 3, add slide-58 coalescence octaves to panel b (plan already sketched: `coalescence_abundances`, `coalescence_octaves`, ~8 s of the budget).

### The idea
- Today's community is fully determined by the **ancestry lines (lineages)** of today's J individuals. Simulating everyone else in the past is wasted work.
- Trace lineages **backwards in time**:
  - two lineages **merge** (coalesce) when they share a parent
  - a lineage **ends** when it reaches the speciation event that founded its species, and its count becomes one species' abundance
- Because the model is **neutral**, the backwards history can be drawn at random with the right probabilities. It is statistically identical to running the forward model to equilibrium.

### Pros and cons (slides)
| Advantages | Disadvantages |
|---|---|
| **Always at equilibrium**: no burn-in | **Not ideal for time series**, so it can't draw panel a |
| **Much faster**: O(J) instead of O(J²) | **Complex to program** |
| Sampling-based | Only works for **neutral** models |

So coalescence fits **panel b**; **panel a still needs the forward simulation**.

### The slide's pseudocode (Lecture 7, slide 58, as given)
For community size J and speciation rate ν:

- a) Initialise a vector `lineages` of length J with 1 in every entry.
- b) Initialise an empty vector `abundances` (of length 0).
- c) Initialise a number N = J.
- d) Calculate θ = ν(J − 1)/(1 − ν).
- e) Choose an index *j* for `lineages` at random (uniform).
- f) Pick a random decimal `randnum` between 0 and 1 (uniform).
- g) If `randnum` < θ/(θ + N − 1), append `lineages[j]` to `abundances`.
- h) If `randnum` ≥ θ/(θ + N − 1), choose another index *i* ≠ *j* at random and set `lineages[i]` ← `lineages[i]` + `lineages[j]`.
- i) Remove `lineages[j]`, so the vector is one shorter.
- j) Decrease N by one.
- k) If N > 1, repeat from (e).
- l) Once N = 1, append the last element of `lineages` to `abundances`.
- m) END: `abundances` holds the simulated species abundances.

Built-in checks: `abundances` always adds up to J. Averaged coalescence octaves should match averaged forward-simulation equilibrium octaves, up to noise.

---

## 8. Design questions for me to answer

Answering these **is** the work. Record the answers and reasons in the diary.

**Representing the community**
1. How do I make sure every new species gets a label that has **never been used before**, even after the species that held it has gone extinct?
2. How do I count richness from the community vector?

**The neutral step and the generation**
3. How do I pick the parent so it is **never** the individual that just died?
4. J/2 steps per generation: what happens when J is **odd**?
5. Panel a: do I record richness **every generation**? Including generation 0?

**Equilibrium and averaging**
6. How long should the burn-in be, and how should it **scale with J and ν** so it still works for very different parameters? How can I **check** that equilibrium has been reached, rather than assume it?
7. How many snapshots do I average for panel b, and how far apart should they be?
8. How do I average octave vectors of **different lengths**?
9. Do both initial conditions need their own burn-in? Can panel a's runs double as the burn-in for panel b?

**Constraints**
10. How does runtime grow with J and T? What is the largest J that fits in one minute, and what should the code do if the parameters would take longer?
11. Where do I set the seed so the PDF is **exactly** reproduced every time the file is sourced?
12. What goes in the parameter block at the top, and which values should be **derived** from J, ν and T rather than fixed numbers?
13. Should panel a show a single run, or several runs (or an average) per initial condition?
14. Which functions might I reuse in **Part 3**, and how should I name and document them now so that's easy?

**Interpretation (for the 150 words)**
15. Why does the minimum-richness community gain species, and the maximum-richness one lose them?
16. Why do both reach a similar equilibrium richness and SAD, so the starting point is "forgotten"?
17. What does the SAD shape say about rare vs common species, and how does it compare with Hubbell's tropical tree data (L4)?

---

## 8b. Design decisions so far (updated 27/11)

### Structure: a flat set of functions
- **No function is defined inside another.** Every function is standalone, so each can be tested on its own.
- Functions can still **call** each other. For example, the generation function calls the step function J/2 times.
- Build and test from the bottom up: **1–5** (no randomness, so easy to test), then **6–8**, then **9–10**, then the plots and the script.

| # | Function (working name) | Input | Output | Settles |
|---|---|---|---|---|
| 1 | `init_community_max` | J | vector 1 … J | – |
| 2 | `init_community_min` | J | vector of J ones | – |
| 3 | `species_richness` | community | one number | Q2 |
| 4 | `species_abundance` | community | abundances, largest first | – |
| 5 | `octaves` | abundances | octave counts | section 4 |
| 6 | `neutral_step` | community, ν, next_label | community **and** next_label (both returned) | Q1, Q3 |
| 7 | `neutral_generation` | community, ν, next_label | community **and** next_label | Q4 |
| 8 | `neutral_time_series` | community, ν, generations, next_label | richness at each generation | Q5 |
| 9 | `sum_vect` | two vectors, maybe different lengths | their sum, the shorter one padded with zeros | Q8 |
| 10 | `equilibrium_octaves` | community, ν, burn-in, number of snapshots, gap between them | averaged octaves | Q6, Q7, Q9 |
| 11 | `plot_panel_a`, `plot_panel_b` | results | one panel each | Q13 |
| 12 | top-level script | parameter block, seed, timer | PDF in `results/` | Q10–Q12 |
| stretch | `coalescence_abundances` | J, ν | abundances | section 7 |

### Q1. Unique labels for new species: decided
- **Decision:** a **counter** that only goes up (`next_label`). Each new species takes the current value, then the counter goes up by 1. A label is never reused.
- **Consequence:** a function can't change a variable outside itself, so the counter is **passed in and returned** by every function that runs steps (6, 7, 8).
- **Start value:** J + 1 for **both** initial conditions. That's safe whichever labels the start uses.
- **Rejected:** "largest label in the community + 1".
    - It can reuse an extinct species' label. Example: [1, 2, 3] → species 3 dies out → [1, 1, 2] → 3 is used again.
    - It scans the whole vector every step, which is slower.

### Q2. Counting richness: decided
- **Richness** = the number of **different** labels. Repeats don't matter. [1, 1, 2, 3, 3, 3] has richness 3.
- **How often each label repeats** = that species' **abundance**. Abundances are needed for the octaves (function 4), not for richness.
- **Tests to write:** richness of the max start = J; of the min start = 1; of [1, 1, 2, 3, 3, 3] = 3.

### Q3. The parent is never the one that died: decided
- **Decision:** cross the dead individual's **position** off the list, then pick the parent at random from the remaining J − 1 **positions**.
- **Pick positions, not species labels.** Every *individual* must be equally likely to be the parent.
    - Example: [1, 1, 1, 1, 2] and the individual in position 5 dies. The parent must be species 1, because the only individual of species 2 is the one that died.
    - Example: [1, 1, 1, 2, 2] and position 1 dies. The parent is species 1 with chance 2/4 and species 2 with chance 2/4.
    - Picking among the *distinct labels* {1, 2} would give each species 1/2 regardless of how common it is. Rare species would reproduce far too often, and the model would no longer be neutral.
- **R trap:** if only one position is left (J = 2), `sample(x, 1)` with a single number x picks from 1 … x, not x itself.
- **Edge case:** J = 1 has no possible parent. The code should stop with a clear message.
- **Tests to write:**
    - Over many steps, the replaced position never equals the parent's position.
    - With ν = 0, the newborn always has a label that was already present.

### Q4. Odd J (J/2 is not a whole number): mostly harmless, but decide deliberately
- **For the results it barely matters.** With J = 101, rounding to 50 or 51 steps per generation is a 1% difference in the length of a generation. Panel a's time axis would be stretched or squeezed by 1%, which is invisible.
- **Where it does matter:**
    - **Tiny J.** J = 3 → 1 or 2 steps instead of 1.5, a 33% error. J = 1 → 0 steps, and nothing ever happens.
    - **Silent loop behaviour.** Check what your loop does when told to run 50.5 times. It may quietly run 50 times, so the choice gets made for you without your noticing.
- **Options:**
    - round **down** each generation (always at least 1 step);
    - round **up**;
    - work out the **total** number of steps for the whole run once (T × J / 2, rounded), so the rounding error doesn't add up over generations.
- **Over 200 generations, rounding down loses 0.5 step per generation = 100 steps.** That's one generation's worth out of 200 (0.5%), still negligible.
- **Decision (29/11): round UP.** One generation = J/2 steps rounded up (e.g. J = 101 → 51 steps). Write this in a comment next to the code.
    - It always gives at least 1 step per generation.
    - For odd J, generations run very slightly long (J = 101: 51 instead of 50.5 steps, 1% longer). That's negligible.
- **Smallest J accepted:** 2 (see Q3). Smaller values stop with a clear message.

### Q5. What to record for panel a: decided
- **Decision:** record richness at **generation 0** (the starting community, before any steps), then after **every** generation.
- **That gives T + 1 values, not T.** With T = 200: one value at generation 0, plus one after each of generations 1 … 200 = **201 values**. (It's like fence posts: 200 gaps between generations need 201 posts.)
- **Why it matters in the code:**
    - If you set up the results vector in advance, it needs length T + 1.
    - Panel a's x-axis is generations **0 … T**. If the x and y vectors have different lengths (200 vs 201), `plot()` stops with an error.
    - Generation 0 is the first entry, and R counts from 1. So "richness at generation g" is entry **g + 1**.
- **Tests to write:**
    - The output has length T + 1.
    - Entry 1 is J (max start) or 1 (min start).
    - T = 0 gives just the one starting value.

### Q6. Length of the burn-in: decided (30/11)
- **First decision: burn-in = 4/ν + J/8 generations** (rounded up). *Replaced later on 30/11: see FINAL LOGIC below.* For the defaults that's 53 generations, which panel a's 200 generations already cover (Q9).
- **What the course says:** only that the time to equilibrium is **∝ J** (Lecture 7, slide 12). It gives no constant and doesn't mention ν. The brief just says to use a burn-in followed by a data-collection period.
- **Experiment** (both starts run for 500 generations, seeds 1–5; "settled" judged by eye from the plots):

| J | ν | First meeting, seeds 1–5 | Median | Settled by eye | 4/ν + J/8 | Margin |
|---|---|---|---|---|---|---|
| 100 | 0.1 | 15, 15, 34, 22, 18 | 18 | ~30 | 53 | 1.8× |
| 200 | 0.1 | 26, 15, 29, 24, 21 | 24 | ~35 | 65 | 1.9× |
| 400 | 0.1 | 36, 30, 46, 37, 28 | 36 | ~50 | 90 | 1.8× |
| 100 | 0.05 | 28, 32, 21, 18, 29 | 28 | ~50 | 93 | 1.9× |
| 100 | 0.02 | 32, 32, 49, 25, 76 | 32 | ~100 | 213 | 2.1× |

- **Findings:**
    - **ν has a strong effect**, roughly ∝ 1/ν: 5× rarer speciation gave about 3× longer settling.
    - **J has a weaker effect than "∝ J" over this range** (4× J gave about 1.7× longer). The lecture's ∝ J is what happens when drift alone does the forgetting, which dominates for big J or small ν, so the J term is kept for safety.
    - "First meeting" is too early and too noisy to use directly. Design around "settled by eye".
- **Why about a 2× margin:** a too-short burn-in **biases** panel b (the starting community is still remembered), while a too-long one only costs time. The settling times are also rough (one seed, judged by eye). The rejected alternative 5/ν + J/4 gave an uneven 2.5–3× margin.
- **Runtime:** irrelevant for the defaults (about 0.6 s in total). It only matters at extremes (J ≳ 3000 or ν ≲ 0.0001; see Q10).

#### FINAL LOGIC (decided 30/11, to implement on 01/12)
**IMPLEMENTED 01/12** in `code/part2_neutral_model.R` (66 tests passing in `code/test_part2.R`, about 2 s).
- New functions: `check_parameters`, `seconds_since`, `run_until_forgotten`, `coalescence_time`, `coalescence_reference`.
- Changed: `neutral_time_series` (label check + saved state + deadline), `equilibrium_octaves` (photos until a deadline; its burn-in loop does the catch-up to B), `plot_panel_a` (dashed and dotted lines, label "a"), `plot_panel_b` (subtitle, label "b", headroom, x-axis title moved).
- **Defaults, seed 2026:** coalescence mean 62.2 generations (5,000 runs, 0.5 s); max start forgot at generation 100, min start at 66, so **B = 100** (inside panel a); about 3,000–3,800 snapshots per run (varies between runs); about 49 s in total.
- **Why B = 100 and not the 51 quoted on 30/11:** the coalescence reference now runs *before* panel a and uses up random numbers, so with the same seed the forward runs follow a different history. Each seed is still exactly one run.
- **Edge cases checked:**
    - T = 20: B = 80, photos after panel a ✓
    - J = 1,000, ν = 0.01: B = 653, coalescence mean 626 ✓
    - ν = 0: error ✓
    - ν = 0.0001: "still not forgotten … too extreme" error after the time ran out ✓
    - J = 2: runs (B = 16) ✓
    - J = 1: error ✓
- **Figure labels added (01/12):**
    - Panel a's legend gives the number of coalescence runs behind the mean ("62 gen., 5,000 runs").
    - Panel b's subtitle gives the snapshot counts and the last generation for each run: B + snapshots × gap, e.g. "max start: 3,795 (to gen. 19,075)".
    - Both are taken from the actual run, so they show the real numbers every time.
    - Panel b's axes now read "Individuals per species (abundance class)" and "Mean number of species in class".
- **Error bars on panel b (01/12): ± 1 standard deviation across snapshots.**
    - `equilibrium_octaves` also keeps a running total of the **squared** photos, and calculates SD = √((Σx² − n·mean²)/(n − 1)) per octave. Tested: it gives exactly the same values as R's `sd()` on the same 30 snapshots. One snapshot gives SD = 0.
    - **SD, not standard error:** the snapshots come from one continuous run, 5 generations apart, so neighbouring snapshots are related (autocorrelation). A standard error would assume independent samples and make the means look too precise. The SD just describes how much each class fluctuates at equilibrium.
    - The bars are cut off at 0, since there can't be a negative number of species.
    - **Defaults:** octave 1 ≈ 10 ± 3 species, so at any moment there are typically about 7–13 singleton species. The classes fluctuate a lot even though the averages for the two starts are almost identical. This shows the "fluctuations around dynamic equilibrium" (brief), and why panel b must be an average.
    - Caption wording: "Error bars show ± 1 SD across snapshots."
    - Tests: 72 passing.
- **How the 5,000 coalescence runs work:**
    - Each run is J random waits, one per N, added up. No lines need tracking, because every event removes exactly one line, so a run always has exactly J events.
    - Each run's total is stored, and the mean of all of them is the reference line.
    - The seed is set **once**: R reads its random numbers from one long sequence, and each run uses the next numbers along, so every run is different, but the whole set repeats exactly with the same seed.
    - The coalescence runs before panel a and uses about 500,000 random numbers first. That's why panel a's history (and B) changed from 30/11.
- **A test I got wrong (and fixed):** I expected the coalescence time with ν = 1 to be exactly 2 generations. But a line only ends when *its own* individual is the newborn (chance N/J per step), so the mean is 2 × (1 + 1/2 + … + 1/J), the "coupon collector" result. The code was right; the test now checks this.

This replaces the percentile-based burn-in described further down (kept as a record of how the idea developed).

**Exact burn-in, measured in the run itself (one seed = one analysis):**
- Starting species have labels 1 … J (max start: 1 … J; min start: all 1). Every new species gets a label above J, because the counter starts at J + 1.
- So a run has **completely forgotten its start at the first generation where every label is above J**: `all(community > J)`, checked once per generation.
- This is the same criterion the coalescence measures (every lineage has ended in a speciation since the start). Forward and backward agreed: 59.5 vs 58.3 generations median, J = 100, ν = 0.1.
- **The burn-in B = the later of the two runs' forgetting generations.** Seed 2026: max start forgot at 51, min start at 44, so B = 51. (Seed 1: 99 and 63 → 99; seed 2: 48 and 73 → 73.)
- **Why the coalescence can't give one run's burn-in:** it rolls its own dice and invents a new possible history, so it describes *a* run, not *this* run. Many coalescence runs give the average over possible runs.

**Coalescence reference line:**
- The mean forgetting time over 5,000 coalescence runs, or as many as fit in **3 s**, whichever comes first. Defaults: **62 generations** (repeating the 5,000 runs gave 61.8 to 62.9).
- Mean rather than 99%: it's what the line represents ("a typical run"), and it's estimated more precisely (the 99% value wandered from 133 to 143).

**Order of the run:**
1. Check the inputs. ν = 0 → error (the start is never forgotten). Also J < 2, ν outside (0, 1], T < 0, gap < 1.
2. Coalescence reference: up to 5,000 runs or 3 s → mean. Message.
3. Run both communities forward from generation 0: richness every generation (panel a) plus the label check every generation. Save each community's state at generation B (the later forgetting time). Continue panel a to T. If a run hasn't forgotten by T, keep running it until it has.
4. If a run still hasn't forgotten when the time budget runs out → error message ("parameters too extreme for the time limit").
5. Panel b: from the saved states at B, take photos every `gap` generations until the time runs out. Half the remaining time for each run, keeping about 1 s for drawing. Message with the number of photos.
6. Figure: a two-panel PDF (11 × 4.8 inches). Panel a: richness lines, a **dashed line at B** (this run's exact burn-in) and a **dotted line at the coalescence mean**. Panel b: bars with a subtitle giving the number of snapshots. Bold "a" and "b" labels.
7. Final message: total time and where the PDF was saved.

**Budget and messages:** 50 s in total. Photos are time-based (the number varies a little between runs; OK'd by the professor). Messages every run: parameters, coalescence mean (and number of runs), B for each run and the later one, where the photos start (inside or after panel a), number of photos per run, total time.

**Tests:** the test file sets `run_part2 <- FALSE` so sourcing the script for testing doesn't run the 50 s simulation. New checks for the label-based forgetting check, the coalescence function, the time-based photos and the ν = 0 error.

**Wording for the caption/paragraph:** "Snapshots for panel b begin at generation B, when no species from either starting community remained (dashed line). The coalescence-expected forgetting time, averaged over 5,000 simulations, is 62 generations (dotted line)."

#### How `coalescence_time` simulates the forgetting time (in depth, 01/12)

![One coalescence run with 4 individuals, and the 4 waits the function draws](images/coal_time_explained.png)

**1. What is being simulated.** The **family tree of J individuals alive "today"**, traced **backwards** until every line of ancestry has ended. It is an *imaginary* community at equilibrium, not the forward run in the figure. Only one number is kept from each tree: **how far back the last line ended**.

**2. Where it starts: "today", with J lines.**
- Each individual alive today has one **line of ancestry**: itself, its parent, its grandparent, and so on. So the start is **J lines** (100 for the defaults).
- Time is measured **backwards from today**: 0 = today, and counting up into the past. There's no generation number like "generation 200". The answer means "this many generations before today".
- No species are known at the start, and none are needed.

**3. The two things that can happen to the lines (going back in time).**

| Event | What it means | Lines |
|---|---|---|
| **Merge** | two of today's individuals turn out to share an ancestor (one line's newborn had another of our lines as its parent) | 2 lines become 1: **one fewer** |
| **End** | a line reaches the birth of its species (its newborn was a speciation) | that line stops: **one fewer** |

**4. Why there are exactly J waits.** Every event, merge or end, removes **exactly one** line. Going from J lines to 0 therefore always takes **exactly J events**, whatever the mix. Before each event there is a **wait** (how many steps back until it happens), so **J lines → J events → J waits**. With J = 4 (figure, panel A):

| Event | Lines before → after | Wait before it (this run) |
|---|---|---|
| B and C merge | 4 → 3 | 1 step |
| A ends | 3 → 2 | 2 steps |
| (B,C) and D merge | 2 → 1 | 4 steps |
| the last line ends | 1 → 0 | 37 steps |
| | **total** | **44 steps = 22 generations** |

This is also why nothing needs to *check* when a run is finished: it's always over after J events.

**5. What the last line ending means.**
- Each line ends at the birth of its species. Lines from young species end early (going back); lines from old species end late.
- So the **last** line to end belongs to the **oldest species alive today**, and it ends at **that species' birth**.
- **Forgetting time = the age of the oldest species alive today.** If even the oldest species was born after the start, every species is newer than the start, and nothing from the start is left.
- That's exactly what the forward label check measures (the first generation where all labels are newer than the start). Read forwards, the coalescence says "a community needs to be at least this many generations past its start before none of the starting species survive".

**6. The chance that something happens in one step back (p_N).** One step back undoes one death and birth. It matters to our N lines only if:
- (a) the newborn is one of our N individuals: chance **N / J**; **and**
- (b) either it was a **new species** (chance **ν**, so the line ends), or its **parent was another of our lines** (chance (1 − ν) × (N − 1)/(J − 1), so a merge).

Together: **p_N = (N/J) × [ν + (1 − ν)(N − 1)/(J − 1)]**.

| N lines left | J = 4, ν = 0.1: p_N | average wait 1/p_N | J = 100, ν = 0.1: p_N | average wait |
|---|---|---|---|---|
| J (all) | 1 | 1 step | 1 | 1 step |
| 3 | 0.525 | 1.9 steps | 0.0035 | 282 steps |
| 2 | 0.2 | 5 steps | 0.0022 | 458 steps |
| 1 | 0.025 | 40 steps | 0.001 | 1,000 steps |

With many lines, a random birth almost always involves one of them, so the waits are short. With one line left, its individual has to be the newborn (1 in J) **and** it has to be a speciation (ν), so the wait is long: J/ν steps = **2/ν generations** on average, whatever J is.

**7. Two ways to simulate it, with the same result.**
- **Literal version:** go back one step at a time and roll dice each step. Is the newborn one of our lines? If so, is it a speciation (end)? If not, is the parent one of our lines (merge)? Most rolls are "nothing happens": with 1 line left out of 100, you'd roll about 1,000 times before anything happens.
- **What the function does:** skip the "nothing happens" rolls. Think of a coin that lands heads with chance p. Counting flips until the first heads one by one (slow) gives exactly the same odds as asking R directly "how many flips until the first heads?" (fast). `rgeom()` is that direct question. So for each line count N, the function draws **the number of steps until the next event** in one go, with chance p_N per step.
- **Why it can ignore which lines merge:** the waits only depend on *how many* lines are left, not *which* ones. Every event removes one line either way.
- **Evidence the two agree:**
    - forward simulations counted step by step until no starting species was left gave a median of 59.5 generations, against 58.3 from the coalescence (J = 100, ν = 0.1);
    - a loop version drawing one wait at a time gave the same distribution as the all-at-once version used in the code (median 57.2 vs 58.0; 99% 139.8 vs 137.6).
- This is the "skip the boring steps" idea from Lecture 7: Gillespie's *"how long until the next event?"*.

**8. The code, line by line** (values for J = 4, ν = 0.1, the run in the figure):

```r
coalescence_time <- function(J, nu) {
  N <- 1:J                                                  # lines left: 1, 2, ..., J
  p <- (N / J) * (nu + (1 - nu) * (N - 1) / (J - 1))        # equation 1
  p <- pmin(p, 1)                                           # rounding can push N = J just above 1
  waits <- rgeom(J, p) + 1                                  # equation 2: steps until each event
  return(sum(waits) / (J / 2))                              # equation 3, in generations
}
```

| Line | What it does | J = 4 value | J = 100 (defaults) |
|---|---|---|---|
| `N <- 1:J` | every line count that will occur: one wait is needed for each | `1 2 3 4` | `1 2 … 100` |
| `p <- (N / J) * (...)` | the chance per step that something happens, for each N (section 6). R calculates all J at once. | `0.025 0.2 0.525 1` | `0.001 0.0022 … 1` |
| `p <- pmin(p, 1)` | safety: computer rounding can give 1.0000000001 for N = J, which `rgeom` rejects as a probability. `pmin` caps it at 1. | unchanged | unchanged |
| `waits <- rgeom(J, p) + 1` | draws one wait for each N. `rgeom` counts the "tails" *before* the first "heads", so + 1 includes the step where the event happens. | e.g. `37 4 2 1` | 100 waits, e.g. 2,008 for N = 1 |
| `sum(waits)` | the total number of steps back until the last line ended | 44 | e.g. 3,769 |
| `/ (J / 2)` | converts steps to generations (J/2 steps = 1 generation) | 44 / 2 = **22** | 3,769 / 50 = **75.4** |

**9. `coalescence_reference`, line by line.** One run is as random as one forward run, so the reference line averages many.

```r
coalescence_reference <- function(J, nu, max_runs, time_limit) {
  start <- Sys.time()                                   # start a stopwatch
  times <- numeric(max_runs)                            # an empty slot for each run's result
  n_runs <- 0                                           # runs done so far
  while (n_runs < max_runs && seconds_since(start) < time_limit) {   # until 5,000 runs or 3 s
    n_runs <- n_runs + 1
    times[n_runs] <- coalescence_time(J, nu)            # one run's forgetting time
  }
  return(list(mean = mean(times[1:n_runs]), n_runs = n_runs))        # mean of the runs actually done
}
```

- Each run's forgetting time is stored (e.g. 75.4, 48.0, 91.2, …), and only the runs actually done are averaged (`times[1:n_runs]`).
- **Defaults: 5,000 runs in about 0.5 s, mean ≈ 62 generations.** That's the dotted line on panel a, and its legend states the number of runs.
- **The seed** is set once, at the top. Each run uses the next random numbers in R's sequence, so every run is different, but the whole set repeats exactly with the same seed.

**10. What it is not.** It is not the lecture's slide-58 algorithm. That one tracks **which** lines merge and records their counts, giving the **species abundances** (panel b's shape) but no timing. This one tracks **when** events happen and ignores which lines, giving the **forgetting time** but no abundances. Both simulate the same backwards process. Whether this counts towards the stretch goal is the question sent to the professor. **Answered 02/12: yes, it counts (see section 7).**

#### Update (30/11): burn-in from coalescence instead of a fixed rule. (Later replaced the same day: see FINAL LOGIC above)
- **Decision:** the burn-in comes from a new function `coalescence_time(J, nu)`, run **3,000 times**; burn-in = its 99th percentile, minus the T generations panel a already ran (never below 0). This replaces the 4/ν + J/8 rule.
- **How panel a, the burn-in and panel b fit together:** it's one continuous run per starting community.
    - Panel a = generations 0 → T (richness recorded every generation).
    - The burn-in is a **requirement**, not an extra stretch: no photos before generation B (the 99% forgetting time).
    - Panel b's photos start at the **later** of B and T. With the defaults, B ≈ 140 < T = 200, so photos start straight after panel a, from the same community and counter.
    - Panel b's length = n_snapshots × gap (100 × 5 = 500 generations at the moment; set by the step budget later).
    - Photos could in principle start at B even inside panel a (157 → 200). That would gain only about 8 photos, so it's not worth splitting the code.
- **99% is not an absolute maximum.** There isn't one: 20,000 runs gave 95% = 107, 99% = 140, 99.9% = 187, longest = 275 generations. "Completely forgotten" (no starting species left) is also much stricter than "richness at equilibrium" (about 30 generations).
- **How `coalescence_time(J, nu)` works (decided 30/11):**
    - Every event removes exactly one line, so one run = exactly **J waits**, one for each N = J … 1.
    - For each N: p_N = (N/J)[ν + (1 − ν)(N − 1)/(J − 1)], and the wait = the number of steps until something happens (random, mean 1/p_N).
    - Forgetting time = (sum of the J waits) ÷ (J/2) generations.
    - There's no need to track *which* lines merge, because only the waits matter for the time, so it's fast. Checked against the line-by-line version: 99% = 138 vs 140 generations.
    - **B = the 99th percentile of 1,000 runs.** Inputs are only J and ν, calculated fresh on each run, so it works for any values.

| J | ν | B (99%) | Time for 1,000 runs |
|---|---|---|---|
| 100 | 0.1 | 134 | 0.04 s |
| 1,000 | 0.1 | 187 | 0.2 s |
| 10,000 | 0.1 | 230 | 1.8 s |
| 100 | 0.5 | 33 | instant |
| 100 | 0.01 | 1,198 | instant |
| 100 | 0.001 | 9,402 | instant |

    - **Edge cases to handle in code:**
        - ν = 0 means the start is never forgotten: stop with a message.
        - A very small ν (e.g. 0.0001, B ≈ 90,000 generations) makes the burn-in alone exceed the 45 s budget: stop with a message.
        - J < 2 is already stopped by `neutral_generation`.
- **Plan confirmed (30/11):**
    1. The script calculates B from J and ν with `coalescence_time`.
    2. It runs panel a.
    3. Panel b's photos start at generation B.
    - Error messages for ν = 0 (never forgets) and for a burn-in too long for the budget.
- **Why a percentile if B is "the same every time":**
    - The *calculated* B is fixed: same seed, same 1,000 coalescence runs, same 99th percentile (134 for the defaults).
    - But the *actual* forward run's forgetting time is random (anywhere from about 20 to 275 generations), and can't be known in advance.
    - B is chosen so it covers 99% of possible runs: B = median (57) would leave a 50% chance the start isn't yet forgotten; 95% (107) leaves 5%; 99% (134) leaves 1%.
    - Analogy: a bus journey varies daily (usually 20 min, rarely 50). To be on time 99 days in 100 you plan for 45 min: one fixed number chosen from the variation.
    - It's a **percentile**, not a confidence interval. Write-up wording: *"the burn-in was set to the 99th percentile of 1,000 simulated coalescence times."*
- **3,000 coalescence runs (decided 30/11):** across 30 different seeds, B ranged from 130 to 157 with 1,000 runs, and from 133 to 147 with 3,000 runs. The true value (100,000 runs) is 140. Cost: 0.12 s for the defaults, about 5 s for J = 10,000.
- **Why the calculated B is the same every run:** `set.seed()` makes the 3,000 coalescence runs identical each time, so their 99th percentile is too (e.g. seed 2026 → B = 137, every time). A different seed gives a slightly different B (seeds 1, 2, 3 → 140, 139, 134). (The "134" quoted earlier was just one example run.)
- **Final approach: time-based (30/11).**
    - **Burn-in:** run `coalescence_time` as many times as fit in **5 seconds** (about 125,000 runs for the defaults; about 2,700 for J = 10,000), then B = the 99th percentile. Proposed minimum: 1,000 runs, otherwise an error message.
    - **Photos:** keep taking photos until the 45 s budget is used. Proposed: the 45 s is the total, including the burn-in calculation and panel a, leaving 15 s spare.
    - **Consequence:** with time-based stopping, B and the number of photos vary slightly between runs even with the same seed (a different number of runs fits each time), so the figure is very close but not identical run to run. The professor said this is acceptable.
- **Why B is always close to 140 (for J = 100, ν = 0.1):** 140 is a property of the model's rules, like the average of a die being 3.5. Each coalescence run is one "roll"; more runs give a 99th percentile closer to the true value. Different J or ν have a different true value (J = 1,000: 187; ν = 0.01: about 1,200).
- **Seeds vs presets:** the parameters (J, ν, T) set the *rules*. The seed sets *which* random numbers R produces: R reads "random" numbers from a fixed list, and `set.seed()` chooses where to start. Same seed → same rolls; different seed → different rolls, but the same rules, so B still lands near 140.
- **Why 1,000 coalescence runs, not 200:** the 99% value depends on the rare long runs, so it's noisy. Estimated from 200 runs it ranged from 117 to 170 across 30 repeats (the earlier "157" was one of these). From 1,000 runs it ranged from 127 to 152. The precise value is 140. 1,000 runs cost about 0.35 s.
![One coalescence run, and the spread of forgetting times over 3000 runs](images/coal_burnin.png)

- **Idea:** the start is *completely* forgotten once **every** lineage of today's individuals, traced back, has ended in a speciation. After that, no species alive today was present at the start. A coalescence run that keeps track of time (counting the steps skipped between events) gives this **forgetting time** directly.
- **Burn-in = the 95th percentile of the forgetting time over many coalescence runs** (95% of runs have fully forgotten the start by then).
- **Checked against the forward model.** With the max start, labels 1 … J are the starting species, so "no label ≤ J left" is the forward forgetting time. The two methods agree:

| J | ν | Forward median | Coalescence median | Forward 95% | Coalescence 95% |
|---|---|---|---|---|---|
| 100 | 0.1 | 59.5 | 58.3 | 110.1 | 108.9 |
| 100 | 0.05 | 94.0 | 93.1 | 194.0 | 191.1 |
| 400 | 0.1 | 85.0 | 82.8 | 133.1 | 134.6 |

  (300 forward runs took 2.5 minutes; 2000 coalescence runs took under a second.)
- **Why it's better than 4/ν + J/8:**
    - The fixed rule is about the coalescence *median*, so it fully forgets the start only about half the time.
    - The eyeball "settled" times were too early: the richness curves meet before the last lineages (the commonest species) have been replaced.
    - It adapts to any J and ν automatically, with no constants chosen by hand.
- **For the defaults:** the burn-in is about 106 generations, less than panel a's 200, so it still costs nothing extra.

#### The maths of the forgetting time (30/11)
**Set-up.** J individuals today. **N** = the number of lines still being traced back (it starts at J). ν = speciation rate. One backwards step = one forward step (one death + one birth), viewed in reverse.

**Equation 1: what can happen in one step.** The step's newborn is one of the J individuals, each equally likely.

| Event | Probability per step | Why |
|---|---|---|
| the newborn is on one of our lines | N / J | N of the J individuals are ours |
| … and is a new species → **line ends** | **(N/J) × ν** | speciation chance ν |
| … and its parent is another of our lines → **merge** | **(N/J) × (1 − ν) × (N − 1)/(J − 1)** | not a speciation, and the parent is one of the other N − 1 lines out of the J − 1 possible parents |
| anything else → **nothing changes** | the rest | |

So the chance that something happens to our lines in a step is

  **p_N = (N/J) × [ ν + (1 − ν)(N − 1)/(J − 1) ]**

**Equation 2: the wait for the next event.** If something happens with probability p per step, the number of steps you wait is random (a *geometric* distribution, like flipping a coin until heads) with **mean 1/p steps**. Dividing by J/2 converts steps to generations.

**Equation 3: total forgetting time.** Each event (an end *or* a merge) removes exactly one line, so there are always exactly J events: N = J, J − 1, …, 1. The forgetting time is the sum of the J waits:

  **T = W_J + W_(J−1) + … + W_1**,  with mean **E[T] = (2/J) × Σ (1/p_N) generations** (sum over N = 1 … J)

**Numbers for the defaults (J = 100, ν = 0.1):**

| Lines left N | P(end) | P(merge) | P(something), p_N | Mean wait | Of the events, share that are ends |
|---|---|---|---|---|---|
| 100 | 0.100 | 0.900 | 1.000 | 1 step = 0.02 gens | 10% |
| 50 | 0.050 | 0.223 | 0.273 | 3.7 steps = 0.07 gens | 18% |
| 10 | 0.010 | 0.008 | 0.018 | 55 steps = 1.1 gens | 55% |
| 5 | 0.005 | 0.002 | 0.007 | 147 steps = 2.9 gens | 73% |
| 2 | 0.002 | 0.0002 | 0.0022 | 458 steps = 9.2 gens | 92% |
| **1** | **0.001** | 0 | **0.001** | **1000 steps = 20 gens** | 100% |

- **With many lines, events come almost every step** and are mostly merges.
- **With few lines, you wait a long time,** and events are mostly endings.
- **The last line alone waits on average 20 generations,** a third of the total.

**Equation 4: the last line.** With N = 1: p₁ = (1/J) × ν, so the mean wait is J/ν steps = (J/ν)/(J/2) = **2/ν generations**. **J cancels out.** This explains the experiment: ν matters a lot and J very little, because the slowest part of forgetting (the last line) doesn't depend on J at all.

**Scenarios (mean and spread of T, from the equations):**

| J | ν | Mean T (gens) | SD | Last line alone (2/ν) | 2nd-last line | All other lines |
|---|---|---|---|---|---|---|
| 100 | 0.1 | 62 | 24 | 20 | 9 | 33 |
| 200 | 0.1 | 74 | 24 | 20 | 10 | 45 |
| 400 | 0.1 | 87 | 25 | 20 | 10 | 57 |
| 1000 | 0.1 | 105 | 25 | 20 | 10 | 75 |
| 100 | 0.05 | 103 | 46 | 40 | 17 | 47 |
| 100 | 0.02 | 199 | 108 | 100 | 33 | 65 |
| 100 | 0.001 | 2185 | 2002 | 2000 | 90 | 94 |

- 10× the J (100 → 1000) only adds about 40 generations, because only the "all other lines" part grows.
- Halving ν doubles the last-line wait, and the spread too.

**Why a percentile, not "every time":** T is a sum of random waits, so it has no maximum. Like waiting for heads, there's always a tiny chance it takes longer. The burn-in therefore uses a stated level of confidence (95% or 99%). The distribution is skewed: a long tail to the right from the slow last lines. That's why the mean (62) is above the median (57). The variance is Σ (1 − p_N)/p_N² (in steps²).

#### Earlier reasoning
- **Idea considered: burn-in = θ generations. Rejected.**
    - θ = ν(J − 1)/(1 − ν) describes **how much diversity** the community holds. It is not a length of time.
    - It does grow with J, which is the right direction.
    - **But it gets ν backwards.** A smaller ν gives a smaller θ, so a *shorter* burn-in, yet a smaller ν makes equilibrium take *longer* (see below).
    - For the defaults θ = 11, so 11 generations. That's probably too short to forget the starting community (check this with panel a).
- **Agreed so far:**
    - **Bigger J → longer to equilibrium.** Drift (species randomly drifting to extinction) is slower in a bigger community. Lecture 7: the time in generations is roughly proportional to J.
    - **Smaller ν → longer to equilibrium.**
        - From the **minimum** start (one species), diversity can only come from speciation, so rare speciation builds it up slowly.
        - From the **maximum** start, the original J species have to be lost by drift and replaced. That replacement also relies on speciation.
    - So the burn-in should **grow with J** and **grow as ν shrinks**. A fixed number (e.g. "always 200 generations") will be too short for some parameter values.
- **Tension with the 1-minute limit:** the number of steps grows like J², so a burn-in that is "safe" for huge J may not fit in a minute (Q10).
- **How to check (to do):**
    - Run panel a for several combinations of J and ν.
    - Note roughly when the two curves meet and start fluctuating around the same level.
    - Then choose a rule for the burn-in that comfortably covers those times. Write down the evidence in the diary.
- **One alternative to a fixed rule:** let the run *detect* equilibrium. For example, run both starting communities until their richness curves have met, then add a safety margin. Decide whether that's worth the extra complexity.

### Q7. Snapshots for panel b: in progress
- **Not every step, and the main reason is that neighbouring snapshots are nearly identical.**
    - One step changes **one** individual out of J. Two snapshots one step apart share J − 1 individuals.
    - Averaging near-copies adds almost no information. It's like asking the same person a survey question 50 times instead of asking 50 people.
    - (This is called **autocorrelation**: each reading is strongly correlated with the one before it.)
    - Cost is the second reason. Counting abundances and octaves looks at all J individuals, which is much more work than one step. Doing it every step would slow the run down a lot.
- **Better framing than "a fraction of the total steps":** choose two things, and the total follows from them.
    1. **The gap** between snapshots, in **generations**. It should be long enough for the community to change substantially. Like the burn-in, it should grow with J and as ν shrinks. **At least 1 generation** is a natural minimum, since you already have a one-generation function.
    2. **How many snapshots.** More snapshots give a smoother average: noise falls roughly like 1/√(number of snapshots), so 4× as many halves the noise. Each one costs (gap × steps per generation), though, so the 1-minute limit (Q10) caps it.
    - Then **data-collection time = gap × number of snapshots**.
- **Two starting communities:** after burn-in, both are samples from the same equilibrium. Panel b shows both, so average each one's snapshots separately.
- **How to check:**
    - Plot the average octaves using, for example, 10, 50 and 200 snapshots, and see when the bars stop changing noticeably.
    - Try gaps of 1 vs 5 generations.

### Q8. Averaging octave vectors of different lengths: decided
- **Why lengths differ:** the length depends on the biggest species. If the top abundance is 20 there are 5 octaves (octave 5 is 16–31). If it's 40 there are 6 (octave 6 is 32–63).
- **A missing entry means 0 species in that bin.** So pad the shorter vector **with zeros at the end**, then add position by position.

| Octave | 1 | 2 | 3 | 4 | 5 | 6 |
|---|---|---|---|---|---|---|
| A `c(3,2,1,1,1)` padded | 3 | 2 | 1 | 1 | 1 | **0** |
| B `c(4,2,2,1,0,1)` | 4 | 2 | 2 | 1 | 0 | 1 |
| Sum | 7 | 4 | 3 | 2 | 1 | 1 |
| Average (÷ 2) | 3.5 | 2 | 1.5 | 1 | 0.5 | 0.5 |

- **R trap:** `c(3,2,1,1,1) + c(4,2,2,1,0,1)` does **not** stop. R **recycles** the shorter vector (reuses its first value), giving `7 4 3 2 1 4` plus an easy-to-miss warning. The last 4 is wrong.
- **Pad at the end, not the start.** Zeros at the front would shift every count into the wrong octave.
- **For many snapshots:** keep a running total (add each new snapshot with `sum_vect`), then divide by the number of snapshots at the end.
- **Panel b plot:** pad the max-start and min-start averages to the same length, so the bars line up on the same octaves.
- **Tests to write:**
    - `sum_vect(c(3,2,1,1,1), c(4,2,2,1,0,1))` gives `7 4 3 2 1 1`.
    - The order of the inputs doesn't matter.
    - Two vectors of equal length are added normally.

### Q9. Reusing panel a's runs for panel b: decided (details depend on Q6)
- **Decision:** don't start panel b from scratch. **Carry on from panel a's two runs.** Their T generations count towards the burn-in, so that computing isn't wasted.
- **This shortens the burn-in; it doesn't remove it.** Panel a's generations *are* (part of) the burn-in. Snapshots still only count once the community is at equilibrium.
- **Idea considered: "start collecting at generation 150, analyse 150 to 350". Rejected as a fixed rule.**
    - 150 is a fixed number. Q6 decided the burn-in must **grow with J and as ν shrinks**, so 150 could be too short for, say, J = 1000.
    - **T is a parameter too.** If the marker runs it with T = 50, "start at 150" refers to generations that panel a never ran.
- **General rule** (B = burn-in length from the Q6 rule, in generations):
    - If **T ≥ B**: equilibrium is reached inside panel a's run. Snapshots can start at generation B (including ones taken during panel a's own run), and continue after T if more are needed.
    - If **T < B**: keep running both communities from generation T up to B, then start the snapshots.
    - Either way, **snapshots start at generation B**, and panel a's work is never thrown away.
- **For the defaults** this may well work out close to "about 150": check with panel a (Q6). The point is that the code works it out from J, ν and T instead of hard-coding 150.
- **"Look where equilibrium actually starts"** is the adaptive option from Q6. It can be combined with this rule.

### Q10. Runtime and the 1-minute limit: in progress
- **What takes the time:** the **neutral steps**, in every phase (panel a, burn-in, the gaps between snapshots). Computing a snapshot's octaves happens at most once per gap and is fast in R.
- **How the cost grows with J:**
    - Steps per generation = J/2, so each generation costs **∝ J**.
    - Generations to equilibrium **∝ J** (Lecture 7).
    - So the burn-in costs **∝ J²**: 10× the J means **100×** the time.

| J | Steps per generation | Burn-in generations (placeholder: J) | Burn-in steps | vs J = 100 |
|---|---|---|---|---|
| 100 | 50 | 100 | 5,000 | 1× |
| 200 | 100 | 200 | 20,000 | 4× |
| 500 | 250 | 500 | 125,000 | 25× |
| 1000 | 500 | 1000 | 500,000 | 100× |

  (The burn-in of J generations is a placeholder until Q6 is settled; the ratios hold whatever the constant.) If the defaults take 0.5 s, J = 1000 takes about 50 s and J = 2000 about 200 s.
- **Trap: per-step cost must not grow with J.** Building a fresh "every position except the dead one" list in every step costs about J work per step, making the total ∝ J³ (J = 1000 becomes 1000× slower). Instead, pick from 1 … J − 1 and add 1 if the pick is at or past the dead position.
- **Rejected: "error if the run takes longer than 1 minute".**
    - An error after 60 s produces no figure, and the brief rewards code that *runs correctly* across a wide range of parameters.
    - Timing *during* the run only discovers the problem when it's too late.
- **Plan: predict, then adapt.**
    1. Time a short trial run at the start to measure seconds per step on this computer.
    2. Estimate the total steps (panel a + burn-in + collection) from the formulas.
    3. If the estimate is too long, cut back gracefully (fewer snapshots, or coalescence for panel b) and print a message saying what was changed.
    4. Stop with a clear error only if even the minimum settings can't fit.
    - Target 30–40 s on the laptop, since the marking computer may be slower.
- **To do:** time the defaults; time J = 200 and 500 to confirm the ∝ J² growth (4× and 25×).
- **Decision (29/11): predict, then adapt. Cut the number of snapshots first.**
    - Keep the **gap** between snapshots: shrinking it makes snapshots near-copies of each other (Q7), so it saves time without really cutting cost per unit of information.
    - Set a **minimum** number of snapshots. Below it, panel b would be too noisy to mean anything, so stop with a clear message instead.
- **Reproducibility trap: base the decision on step counts, not on measured seconds.**
    - The brief says the code must reproduce **exactly** the figure handed in.
    - If the number of snapshots depends on how fast *this* computer is, a slower marking computer would choose fewer snapshots and draw a **different** panel b.
    - Fix: choose a fixed **step budget** (the maximum total number of steps), worked out once from timing on the laptop with a safety margin. The cut-back decision then depends only on J, ν and T, so it's identical on every computer.
    - Check that the **defaults** never trigger a cut-back.
    - Measured time can still be printed as information. It just shouldn't change what gets simulated.
- **Timings measured on the laptop (30/11, defaults):**

| Part | Time |
|---|---|
| Panel a (2 runs × 200 generations = 20,000 steps) | 0.32 s |
| Coalescence burn-in (200 runs) | 0.07 s (99% value = 157 generations < 200, so no extra burn-in) |
| Panel b (2 × 100 snapshots × 5 generations = 50,000 steps) | 0.93 s |
| Whole script so far | about 1.3 s |

  - **One step ≈ 19 µs.** One snapshot pair (both starts, gap 5, J = 100) ≈ 0.0093 s.
- **Plan: choose the number of snapshots from a fixed step budget.**
    - Budget ≈ 30 s on the laptop ÷ 19 µs ≈ **1.6 million steps**, leaving headroom for a slower marking computer.
    - n_snapshots = (budget − panel a steps − extra burn-in steps) ÷ (2 × gap × ceiling(J/2)). It depends only on J, ν and T, so it's the same on every computer.
    - Defaults: about 3,000 snapshots. Bigger J automatically gets fewer.
    - **Diminishing returns:** noise ∝ 1/√(snapshots): 100 → 1×, 1,000 → 0.32×, 3,000 → 0.18×. Still to decide: use the full budget, or cap at about 1,000 (~10 s).
- **Discussed 30/11:**
    - **The burn-in and the time budget are separate.** The burn-in (when photos can start) comes from coalescence and doesn't depend on computer speed. The budget only sets *how many* photos.
    - **"Stop when 50 s have passed" was rejected.** A slower marking computer would collect fewer photos and draw a different panel b (breaking "reproduce exactly"). 50 s on the laptop also becomes over 60 s on a computer 25% slower.
    - **Same idea, done reproducibly:** convert a target time into a fixed **number of steps** using the laptop's measured speed (19 µs per step). 30 s ≈ 1.6 million steps ≈ 3,100 photos; 40 s ≈ 2.1 million ≈ 4,200 photos; 50 s ≈ 2.6 million ≈ 5,200 photos (risky).
    - **Photos between the burn-in and T (inside panel a) are valid,** but with the defaults they'd add only about 12 photos (140 → 200 at gap 5), about 0.4% of ~3,000. To decide: keep it simple (photos start at the later of B and T) or cut into panel a.
- **Decisions (30/11, after discussing with the professor):**
    - **Budget = 45 s.** The professor said run-to-run or computer-to-computer differences in the number of photos are acceptable. Trade-offs noted: a clock-based stop gives a slightly different number of photos even between two runs on the same laptop, and 45 s leaves about 30% headroom for a slower marking computer. A step budget calibrated to 45 s would avoid the run-to-run wobble.
    - **What "a step budget calibrated to 45 s" means:** measure once how fast the laptop is (≈ 19 µs per step ≈ 52,000 steps/s); 45 s × 52,000 ≈ **2,350,000 steps** goes in the parameter block. The script shares them out: defaults → panel a 20,000 steps, extra burn-in 0, leaving 2,330,000 ÷ 500 steps per photo pair = **4,660 photos**. Unlike stopping on the clock, this gives exactly the same photos (and PDF) every run, though it takes longer than 45 s on a slower computer. To decide: clock or step budget.
    - **Photos start immediately after the burn-in B,** even if that's inside panel a. Implementation: split each run at generation min(B, T).
        - If **B < T** (defaults: B ≈ 134, T = 200): run 0 → B and save that state; continue B → T for panel a (join the two parts); panel b **also** continues from the saved state at B. Two futures from the same point, both statistically valid.
        - If **B ≥ T**: run panel a 0 → T, then B − T extra burn-in generations, then the photos.
- **Three separate "how many" numbers:**
    - panel a runs: 1 per start, because it shows one trajectory (Q13);
    - coalescence runs for the burn-in: 200 (could be 1,000 for 0.35 s);
    - panel b snapshots: set by the budget above.

### Q11. Where to set the seed: decided
- **Decision:** call `set.seed()` **once**, near the top of the script (after the parameter block), before anything random happens. **No function calls `set.seed()` itself.**
- **Why not inside the step function: it breaks the simulation, not just the speed.**
    - Setting the same seed resets R's random numbers to the same starting point.
    - Every step would then make the **same** "random" choices: the same position dies, the same parent is picked, the same speciation roll.
    - The community would stop behaving randomly at all.
- **Functions without seeds stay reusable:** tests (and Part 3) can set their own seeds before calling them.
- **Watch out:** anything random that runs before the main simulation (e.g. a timing trial from Q10) uses up random numbers. That's fine as long as it always uses the **same amount**. A trial that runs "until 1 second has passed" would use a different amount on different computers and change the results. Use a fixed number of trial steps, or set the seed again after the trial.
- **Test:** source the script twice and check the two PDFs, or the numbers behind them, are identical.

---

## 9. Related notes
- [`Communities.md`](Communities.md): Lectures 4–5 in full (neutral theory, variations, uses, islands, habitat loss)
- [`Coalescence.md`](Coalescence.md): Lecture 7 in full, with a worked example and a self-test
- [`Intro.md`](Intro.md): Lecture 1 (coding practice, seeds, expected findings, assessment checklist)
