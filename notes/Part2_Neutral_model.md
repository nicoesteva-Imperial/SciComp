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

### Q6. Length of the burn-in: in progress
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
