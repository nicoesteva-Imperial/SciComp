# Lecture 7 – Coalescence algorithms

*James Rosindell (with Rampal Etienne)*

> **How to use these notes.** Read **Part A** first. It explains the idea with **no maths**, using one tiny example of 4 individuals. Don't move on until Part A makes sense. Part B turns the idea into the algorithm from the slides. Part C maps the lecture slides onto the ideas. Parts D–F cover pros and cons, links to other methods (Gillespie, Bayes, ...) and the coursework.
>
> The figures (`images/coal_*.png`) were drawn for these notes; they are not from the slides. Their R code is deliberately not in the repo, because one contains a forward neutral simulation (Part 2 is assessed).

## Contents
- **Part A – The idea, with no maths**
    - A1. Every word you need
    - A2. The model: what happens in one step
    - A3. The question we want to answer
    - A4. A 4-individual example, forwards
    - A5. The same example, backwards
    - A6. The confusing bit: how can we go backwards without the history?
    - A7. Why bother? (two reasons)
- **Part B – The algorithm**
    - B1. The three things that can happen
    - B2. Throwing away "nothing happened": where θ comes from
    - B3. The pseudocode, line by line
    - B4. A full worked example
- **Part C – The lecture slide by slide**
- **Part D – Speed, pros and cons**
- **Part E – Links to Gillespie, Bayes, Markov chains, Monte Carlo, genetics**
- **Part F – Coursework, summary, self-test**

---

# Part A – The idea, with no maths

## A1. Every word you need

Read this table once. Every later section uses these words with exactly these meanings.

**The model**

| Word | Meaning |
|---|---|
| **Individual** | One organism (one tree, one lizard). |
| **Species** | A label each individual carries ("Red", "Blue", ...). A child normally gets its parent's label. |
| **Community** | All the individuals together. |
| **Site** | A place where exactly one individual lives. Every site is always full. |
| **J** | The number of sites = number of individuals. It **never changes**. |
| **Step** | One death plus one birth (defined in A2). |
| **Parent / offspring (child)** | The individual that reproduces / the newborn that fills the empty site. |
| **Speciation** | A newborn that is a **brand-new species**, never seen before, instead of its parent's species. |
| **ν ("nu")** | The **speciation rate**: the probability that a newborn is a new species. E.g. ν = 0.1 means 1 in 10 births. |
| **Neutral** | Species labels have **no effect** on anything. Who dies and who reproduces is pure chance. |

**Describing the community**

| Word | Meaning |
|---|---|
| **Abundance** of a species | How many individuals it has. |
| **Species richness** | How many species there are. |
| **Species abundance distribution (SAD)** | The list of all abundances, e.g. [2, 2] means "two species, each with 2 individuals". |
| **Today / the observation** | The moment we look at the community. This is the thing we want to know about. |

**Ancestry**

| Word | Meaning |
|---|---|
| **Ancestor** | Your parent, your parent's parent, and so on. |
| **Descendant** | Your child, your child's child, and so on. |
| **Lineage** | **One line of ancestry, traced backwards from today.** Start with an individual alive today, go to its parent, then that parent's parent, and so on. Picture it as a line drawn back through time. |
| **Coalescence** | When two lineages, traced backwards, **meet at the same ancestor**. From then on (further back) they're one line. *"Coalesce" means "grow together".* |
| **N** | The number of lineages **currently being traced**. It starts at J and drops by 1 whenever a lineage merges or ends. |

**Simulation words**

| Word | Meaning |
|---|---|
| **Forward simulation** | Start with some community and run steps forward in time. This is what you'd write by default for Part 2. |
| **Coalescence simulation** | Start from today and work **backwards**. This lecture. |
| **Equilibrium** | After a long time, the community "forgets" how it started. Species keep appearing and disappearing, but the *statistics* (e.g. typical richness) stop changing. |
| **Burn-in** | In a forward simulation, the early steps you must throw away because the community hasn't reached equilibrium yet. |

---

## A2. The model: what happens in one step

This is the neutral model from Lecture 4 and coursework Part 2. In each **step**:

1. **One individual dies.** It is chosen at random; every individual is equally likely. Its site is now empty.
2. **The empty site is refilled by a newborn.** The parent is chosen at random from the **other** individuals (not the one that just died).
3. **The newborn's species:**
    - usually (probability **1 − ν**) it gets **its parent's species**;
    - occasionally (probability **ν**) it is a **brand-new species** (speciation).

That's all. Repeat for many steps.

---

## A3. The question we want to answer

> **If this process has been running for a very long time, what does the community look like today?**
> How many species are there, and how many individuals does each have (the SAD)?

The answer is random, so really we want the **typical** answer: we generate many possible "todays" and average them. Coursework Part 2, panel b, asks exactly this.

There are two ways to get a "today":
- **Forward:** simulate the whole history step by step until you reach today.
- **Backward (coalescence):** start at today and work out the history backwards, **only as much of it as you need**.

The rest of Part A shows both ways on one tiny example.

---

## A4. A 4-individual example, forwards

![Left: 4 sites over 4 steps, forwards. Right: the same history read backwards from today](images/coal_toy.png)

**Look at the LEFT panel only for now.**

- There are **4 sites** (columns) and **4 steps** (rows, time going **down**).
- Each dot is the individual living in that site at that time. **Colour = species.**
- At the **start**, everyone is Red.

What happens in each step (also written on the figure):

| Step | Who dies | Who is the parent | Newborn's species |
|---|---|---|---|
| 1 | individual in site 2 | individual in site 1 | Red (normal birth) |
| 2 | individual in site 4 | individual in site 3 | **Blue: a new species** (speciation, ⚡) |
| 3 | individual in site 3 | individual in site 4 (the Blue one) | Blue (normal birth) |
| 4 | individual in site 1 | individual in site 2 | Red (normal birth) |

**Today** (bottom row) there are 4 individuals. Call them **P, Q, R, S** (sites 1–4).
- P and Q are Red; R and S are Blue.
- **SAD today: [2, 2]**, two species with 2 individuals each.

Lines on the left panel:
- A **vertical** line means the same individual is still alive at the next step.
- A **diagonal** line goes from a parent to its newborn.
- **Black lines** are the **ancestry lines** of P, Q, R and S: follow any black line upwards and you follow that individual's ancestors.
- **Grey lines** are not on anyone's ancestry line. The individual in site 3 at the start, for example, dies in step 3. Its only child (S) was a *new species*, so it contributes nothing to today's species.

---

## A5. The same example, backwards

**Now look at the RIGHT panel.** It tells the **same story**, but starting from today and going **back in time** (down the page = further into the past).

The key rule for this panel: **we pretend we don't know anyone's species.** P, Q, R and S are drawn as blank circles. We will **work out** who shares a species purely from their ancestry.

Each of today's individuals starts its own lineage. Each lineage carries a **count**: how many of today's individuals it represents. They all start at **1**. Now go back through the steps, most recent first:

1. **Back past step 4.** P was born in step 4, and its parent was **Q** (who is still alive today). So P's lineage and Q's lineage **meet**: a **coalescence**. They are now one line, with **count 1 + 1 = 2**.
   *Meaning:* P is Q's child, so P must have Q's species. Whatever species Q turns out to be, there are now 2 of it.
2. **Back past step 3.** R was born in step 3, and its parent was **S**. **Coalescence:** R's and S's lines become one line, **count 2**.
3. **Back past step 2.** S was born in step 2 **as a brand-new species**. Everything on this line from here onwards (towards today) is that new species, and nothing before it matters. So **this line ends here**. We **record a species with abundance 2** (R and S).
4. **Back past step 1.** Q was born in step 1, and its parent was the old individual in site 1. That individual is **not one of today's individuals** and not on any other line we're tracing. So **nothing changes**: Q's line just continues back through that old individual, still with count 2.
5. **Further back** (dotted line, before the "start" row). Q's line keeps going back until, at some point long ago, it reaches the birth of the very first Red. **This line ends.** We **record a species with abundance 2** (P and Q).

**Result: [2, 2].** That's **the same answer as the forward view**, and we found it without ever being told anyone's species.

### The three things that can happen to a lineage, going backwards
Every event in A5 was one of these three:

| Going backwards, a lineage reaches the birth of its current individual, and... | Name | What we do |
|---|---|---|
| ...the parent is **on another lineage we're tracing** | **Coalescence** | Merge the two lines. **Add their counts.** N goes down by 1. |
| ...the newborn was a **brand-new species** | **Speciation** | The line **ends**. **Record its count** as one species' abundance. N goes down by 1. |
| ...the parent is **someone we're not tracing** | (nothing interesting) | The line just moves to the parent. **Counts don't change.** N stays the same. |

When every line has ended, the recorded counts **are** today's SAD.

> **Check:** the recorded counts always add up to J (here 2 + 2 = 4). Every one of today's individuals starts as a "1" on some line, and every line eventually gets recorded exactly once.

---

## A6. The confusing bit: how can we go backwards without the history?

In A5 we **cheated**: we had the forward history on the left, so going backwards was just reading it in reverse. A coalescence simulation **has no forward history**. So how does it know who P's parent was?

> **It doesn't look it up. It makes it up, randomly, using the correct probabilities.**

A coalescence simulation **invents** a family tree backwards, one event at a time, by rolling dice. The dice are set up so that the invented tree is **statistically identical** to the family tree you'd have got from a real forward simulation. It's not the *same* tree as any particular forward run, but it's an equally likely one. That's all we need, because we only care about the **typical** SAD.

### Why this is allowed: neutrality
In the neutral model, **who dies** and **who is the parent** are pure chance. They never depend on species. So the question

> "Going back, what happened at the most recent birth on one of my lineages?"

can be answered by **rolling dice**, without knowing anything about species:
- Was it a speciation? That has probability **ν**, the same as in the forward model.
- If not, the parent was a **random other individual** (each equally likely), the same as in the forward model.

The forward simulation rolls these exact dice going forwards. The coalescence rolls the same dice in a different order (most recent first), and only the rolls that matter for today's individuals.

### What the dice look like (the same 4 individuals, no history this time)
Suppose ν = 0.1 and we trace all 4 of today's individuals, P Q R S, each with count 1.

1. **Pick one of the lineages at random** (each has chance 1/4). Say we get **R**.
2. **Roll the speciation dice:** 10% chance R's line ends here as a new species.
    - Say it's **not** a speciation. Then R's parent is a random one of the **other 3**: P, Q or S, each 1/3. Say **S**.
    - Merge R into S. **S now has count 2.** Lines left: P(1), Q(1), S(2). **N = 3.**
3. **Repeat:** pick a random line, roll the dice, merge or end, and so on, until every line has ended.

Depending on the dice, you might end with [2, 2], or [4] (everything merged before any speciation), or [3, 1], or [1, 1, 1, 1] (every line ended before merging). The **probabilities** of these outcomes are exactly what a very long forward simulation would give.

> **In one sentence:** forward simulation rolls dice for *everyone* from some arbitrary start and hopes it has run long enough. Coalescence rolls dice only for today's individuals' ancestry, going backwards, and stops when it has the answer.

---

## A7. Why bother? Two reasons

### Reason 1: forward simulation wastes almost all its work
![Forward simulation of 10 individuals for 30 steps, ancestry lines in black](images/coal_forward_ancestry.png)

This is a real forward simulation: 10 sites (columns), 30 steps (rows, time going down), colour = species, today = the bottom row. It's the same kind of picture as the left of the 4-individual figure, just bigger.

- **Black** = ancestry lines of today's 10 individuals. **Grey** = not on any ancestry line.
- **Most of the picture is grey.** A forward simulation has to compute all of it, but none of it affects today's community.
- Going up, the black lines **merge** (coalescences). At the top row, the ancestry of all 10 of today's individuals passes through just **2** individuals (in columns 7 and 10).
- The ⚡ is a speciation. Today's two **pink** individuals (columns 3 and 7) trace back to it, so that's a species with abundance 2.
- Today's species (orange ×4, blue ×4, pink ×2) are **completely determined by the black lines**. Coalescence computes **only** the black lines.

### Reason 2: forward simulation needs a burn-in; coalescence doesn't
A forward simulation must **start** from some community you choose (e.g. "everyone Red"). That start is artificial. You have to run for a long time (the **burn-in**) until the community has forgotten it, and throw those steps away.

Coalescence never has a starting community. It begins **today** and goes back **as far as necessary**: until every line has ended at a speciation, however long ago that was. So its answer is **always a genuine equilibrium community**, as if the forward simulation had run forever.

---

# Part B – The algorithm

## B1. The three things that can happen, with probabilities

We're tracing **N** lineages in a community of **J** individuals. Pick one lineage. Going back, what happened at the birth of its current individual?

**Notation:** P(something) means "the probability of something".

| Outcome | Probability | Why |
|---|---|---|
| **Speciation** | **ν** | Every birth is a new species with probability ν. |
| **Coalescence** | **(1 − ν) × (N − 1)/(J − 1)** | It's a normal birth (probability 1 − ν), **and** the parent is one of our other lineages. The parent is one of the **J − 1** other individuals, each equally likely, and **N − 1** of them are our other lineages. |
| **Nothing interesting** | **(1 − ν) × (J − N)/(J − 1)** | A normal birth, but the parent is one of the J − N individuals we're not tracing. |

The three always add up to 1.

**Example with J = 4, ν = 0.1:**
- **N = 4** (tracing everyone): coalescence = 0.9 × 3/3 = **0.9**, nothing = 0.9 × 0/3 = **0**. When you trace *everyone*, every parent is one of yours, so "nothing interesting" can't happen.
- **N = 2**: coalescence = 0.9 × 1/3 = **0.3**, nothing = 0.9 × 2/3 = **0.6**. With few lines left, most parents aren't on them.

## B2. Throwing away "nothing happened": where θ comes from

"Nothing interesting" events **don't change any counts**, so they can't change the final SAD. We can **skip them**: every loop of the algorithm jumps straight to the next event that **does** matter (a speciation or a coalescence).

But then we need a slightly different probability:

> "**Given that** something interesting happened, what's the chance it was a speciation?"

**Notation:** P(A | B) means "the probability of A, **given that** B is true". The bar "|" is read as "given".

To get it, **ignore the "nothing" outcomes and rescale the other two so they add up to 1**:

$$P(\text{speciation} \mid \text{something happened}) = \frac{P(\text{speciation})}{P(\text{speciation}) + P(\text{coalescence})} = \frac{\nu}{\nu + (1-\nu)\frac{N-1}{J-1}}$$

That formula is correct but messy. Multiply the top and the bottom by the same number, $\frac{J-1}{1-\nu}$ (which doesn't change the fraction), and it becomes:

$$P(\text{speciation} \mid \text{something happened}) = \frac{\theta}{\theta + N - 1}, \qquad \textbf{where } \theta = \nu \times \frac{J-1}{1-\nu}$$

- **θ ("theta") is not a new parameter.** It's just ν and J combined into one number, **calculated once** at the start.
- **Bigger θ** (higher speciation rate or bigger community) means lines tend to end before they merge, so you get **more species**.

![Bar chart of speciation, coalescence and nothing-happens probabilities, before and after removing nothing-happens](images/coal_probabilities.png)

**How to read this chart** (J = 14, ν = 0.1, so θ = 1.44):
- Each pair of bars is one value of N.
- **"All outcomes"** shows the three probabilities from B1. **Yellow** = speciation (always 10% = ν), **blue** = coalescence, **grey** = nothing interesting.
- **"Given something happened"** is the same bar with the grey **removed** and the rest stretched back to 100%. **That yellow share is θ/(θ + N − 1).** It's the number the algorithm uses.
- Notice that as N gets smaller, there's more grey and the yellow share after removal gets bigger. **The last few lineages usually end by speciation rather than by merging**, because there's hardly anyone left to merge with.

**Check with numbers** (N = 7): the long way gives 0.1 / (0.1 + 0.9 × 6/13) = 0.1 / 0.515 = **0.194**. The θ way gives 1.444 / (1.444 + 6) = **0.194**. ✓ (That's the 19% in the chart.)

## B3. The pseudocode (slide 58), line by line

**Two programming words first:**
- A **vector** is an ordered list of numbers, e.g. `c(1, 1, 2)` in R.
- An **index** is a position in a vector: in `c(5, 8, 2)`, index 2 holds the value 8.

The algorithm keeps two vectors:
- **`lineages`**: one entry per lineage still being traced. The **value** is that lineage's **count**.
- **`abundances`**: one entry per species found so far (the recorded counts).

| Line | Pseudocode | In plain words |
|---|---|---|
| a | `lineages` = J ones | Every one of today's J individuals starts its own lineage, with count 1. |
| b | `abundances` = empty | No species found yet. |
| c | N = J | We're tracing J lineages. |
| d | θ = ν(J − 1)/(1 − ν) | Work out θ once (B2). |
| e | pick a random index **j** | Pick one of the lineages, each equally likely. |
| f | `randnum` = random decimal between 0 and 1 | A random number for the "speciation or coalescence?" decision. |
| g | if `randnum` < θ/(θ + N − 1): add `lineages[j]` to `abundances` | **Speciation:** this lineage ends. Its count becomes one species' abundance. |
| h | otherwise: pick a different random index **i**, and set `lineages[i]` = `lineages[i]` + `lineages[j]` | **Coalescence:** lineage j merges into lineage i. Add j's count onto i. |
| i | delete entry j from `lineages` | Either way, lineage j is finished: it ended (g) or was absorbed into i (h). |
| j | N = N − 1 | One fewer lineage. |
| k | if N > 1, go back to line e | Repeat while there's more than one lineage. |
| l | add the last remaining entry to `abundances` | The very last lineage must end in a speciation eventually, so record it. |
| m | done: `abundances` is the SAD | One number per species, adding up to J. |

**Why line (g) works:** `randnum` is uniform between 0 and 1, so the chance it's below a number p is exactly p. "`randnum` < θ/(θ + N − 1)" happens with probability θ/(θ + N − 1). It's a weighted coin flip.

**Where is "nothing interesting"?** It isn't in the pseudocode at all. That's the point of B2: every loop is guaranteed to be either a speciation or a coalescence.

## B4. A full worked example

**Set-up:** J = 5, ν = 0.2. So θ = 0.2 × 4/0.8 = **1**, and the speciation threshold is θ/(θ + N − 1) = **1/N**. Today's individuals are called A, B, C, D, E. The random numbers are made up.

![The J = 5 example drawn as a coalescence tree, step by step](images/coal_worked_example.png)

| Loop | N | lineages before | pick j | randnum | randnum < 1/N? | What happens | lineages after | abundances |
|---|---|---|---|---|---|---|---|---|
| 1 | 5 | A1 B1 C1 D1 E1 | B | 0.60 | no (0.60 ≥ 0.20) | coalescence: B merges into D (random i) | A1 C1 **D2** E1 | – |
| 2 | 4 | A1 C1 D2 E1 | A | 0.10 | **yes** (0.10 < 0.25) | speciation: A ends | C1 D2 E1 | **1** |
| 3 | 3 | C1 D2 E1 | E | 0.70 | no (0.70 ≥ 0.33) | coalescence: E merges into D | C1 **D3** | 1 |
| 4 | 2 | C1 D3 | D | 0.40 | **yes** (0.40 < 0.50) | speciation: D ends | C1 | 1, **3** |
| end | 1 | C1 | – | – | – | line (l): record the last one | – | 1, 3, **1** |

**Result:** 3 species, with abundances **[1, 3, 1]**: A on its own, {B, D, E} together, C on its own. **1 + 3 + 1 = 5 = J** ✓

In the figure, today is at the top and going down is going back in time. Blue dots are merges and ⚡ are speciations. The circles at the top are coloured **at the end**: the species are an **output** of the tree.

**Always exactly J − 1 loops** (here 4), whatever the random numbers. That is why it's fast.

### Practical R gotchas (my notes, not from the slides)
- `sample(x, 1)` when `x` is a **single number** like `5` picks from `1:5`, not "5". Be careful when picking i ≠ j with only 2 lineages left.
- An easy way to get i ≠ j: pick i from `1:(N-1)`, then add 1 if `i >= j`.
- `lineages[-j]` copies the whole vector, which is slow for huge J. Since the order doesn't matter, you can instead copy the last entry into position j and drop the last entry.
- To get octaves, apply your Part 2 octave function directly to `abundances`.

---

# Part C – The lecture slide by slide

What each group of slides is showing, in the words of Part A.

| Slides | What's on them | What it means |
|---|---|---|
| 1–2 | Title; *"If a tree falls in a forest and none of its seeds survived, does it need to be simulated?"* | Reason 1 in A7: individuals with no descendants today don't matter, so don't simulate them. |
| 3–8 | Grid of trees: one dies (blue square), replaced by a neighbour's seed (blue arrow) or a new species (lightning) | The model rules (A2). |
| 9–11 | Island with Immigration/Speciation and Extinction arrows; graph with red and green shading | **Dynamic equilibrium**: richness stays roughly constant while species turn over. In the graph, **red = burn-in** (wasted) and **green = equilibrium** (useful). Several short runs (top) waste far more than one long run (bottom). Coalescence has no red at all (A7, reason 2). |
| 12–14 | "Time complexity"; tea/bike/car/house price table | Forward simulation cost grows like J² (Part D). |
| 15–22 | Rows of lizards with blue arrows | A **forward** simulation: each row is one moment, arrows are parent → child, yellow lizards are a new species. |
| 23–31 | Black lines drawn up from the bottom row; some lizards crossed out, then vanish | The **ancestry lines** of today's individuals (the black lines in A4/A7). Lizards not on any line are deleted, because they're wasted work. |
| 32–36 | Picture flipped (today at the top); lizards turn grey; a "1" under each | Going **backwards** (A5). Grey = **we don't know the species yet**. Each lineage starts with count 1. |
| 37–43 | Lines merge with numbers adding (1+1 = 2); lightning bolts end lines; numbers collected in a bracket [2, ...] | **Coalescence** (merge, add counts) and **speciation** (line ends, record count) (A5). |
| 44–45 | Full tree; bracket [2, 5, 7], "Total 14" | Every line has ended. The SAD is [2, 5, 7], adding to J = 14. |
| 46–47 | Purple brace over part of the community; lizards coloured in | **Sampling**: you can trace just some of today's individuals. Colours are worked out at the end. |
| 48–52 | J = 14, N = 14; "each has 1/14 chance"; speciation with ν; coalescence with 1 − ν, "each has 1/13 chance"; N becomes 13 | The dice of A6, tracing **everyone**: pick a lineage, speciation with probability ν, otherwise merge with one of the other 13 (B1 with N = J). |
| 53–57 | J = 14, N = 7; coalescence probability (N−1)/(J−1) × (1−ν); "each has 1/6 chance" | The same, tracing a **sample** of 7. Now the parent might be someone you're not tracing (B1). |
| 58 | Pseudocode | B3. |
| 59 | Complexity again | Part D. |
| 60 | Advantages / disadvantages | Part D. |

---

# Part D – Speed, pros and cons

## What "O(n)" and "O(n²)" mean
**Big-O notation** says how the running time **grows** as the problem gets bigger. It's not the exact time.
- **O(n)**: double the size → double the time.
- **O(n²)**: double the size → **4×** the time. 10× the size → **100×** the time.

Slides 13–14 make the point with prices. If prices grew like O(n²) with weight, a cup of tea would cost £0.01, but a house would cost £400 million. O(n²) looks cheap for small things and explodes for big ones.

## Forward simulation is O(J²)
- One **generation** = J/2 steps (the course convention, also used in the Part 2 brief).
- Reaching equilibrium takes a number of generations **proportional to J**: bigger communities take longer to forget their start.
- So: (J/2 steps per generation) × (∝ J generations) = **O(J²)** steps.

## Coalescence is O(J)
Exactly **J − 1 loops** (B4). If you only trace a **sample** of s individuals, it's **O(s)**. A forward simulation can't do that: it has to simulate all J to see any of them.

| J | Forward ≈ J² steps | Coalescence ≈ J loops |
|---|---|---|
| 100 (Part 2 default) | 10,000 | 100 |
| 10,000 | 100,000,000 | 10,000 |
| 1,000,000 | 10¹² (impractical) | 1,000,000 (seconds) |

## Advantages (slide 60)
| Advantage | Why (in Part A terms) |
|---|---|
| **Always at equilibrium** | No artificial starting community, so no burn-in (A7, reason 2). |
| **Much faster** | Only today's ancestry is computed (A7, reason 1), and "nothing" events are skipped (B2). |
| **Sampling based** | You can trace just the individuals you'd actually observe. |

## Disadvantages (slide 60)
| Disadvantage | Why (in Part A terms) |
|---|---|
| **Not ideal for time series** | It only produces "today". It skipped the timing of events (B2) and has no starting community, so it can't show how richness changes over time from a chosen start. |
| **Complex to program** | Thinking backwards is hard (as you've noticed!). |
| **Fewer ways to change the model** | It **relies on neutrality** (A6). If species affected who reproduces, you'd need to know species *while* rolling the dice, but coalescence only finds out species at the **end**. |

---

# Part E – Links to other methods (not in the slides)

## Gillespie algorithm
**What Gillespie is:** a standard way to simulate random events without wasting time on moments when nothing happens. Each iteration it:
1. draws **how long** until the next event, and
2. chooses **which** event happens, each with probability (its rate) / (total rate).

**The link:** B2 is exactly step 2 without step 1. Coalescence jumps straight from one interesting event to the next (skipping "nothing interesting"), and chooses speciation vs coalescence by their relative weights: **θ vs N − 1**, so P(speciation) = θ/(θ + N − 1). We skip step 1 because we don't need *when* things happened, only *in what order*.

![87 forward steps of which only 6 affect the traced lineages; the coalescence algorithm only performs those 6](images/coal_gillespie.png)

**How to read it:** 7 lineages traced back in a community of 14. **Top row:** every single step, 87 in total. Grey ticks = nothing happened to our lineages; coloured = speciation (S) or coalescence (C). **Bottom row:** the coalescence algorithm only does the **6 coloured ones**, in the same order. Note the long grey gap at the end. With only 2 lines left, it takes ages for anything to happen to them.

*(If you did want timing, you'd add Gillespie's step 1: the number of steps until the next event is random, with mean 1/P, where P = (N/J) × [ν + (1 − ν)(N − 1)/(J − 1)] is the chance a step affects our lines.)*

## Bayes' rule
**Bayes' rule:** P(A | B) = P(B | A) × P(A) / P(B). It updates a probability when you learn something.

**The link:** the θ formula in B2 is Bayes' rule.
- A = "it was a speciation"; B = "something interesting happened".
- **P(A) = ν** is the **prior**: the probability before we learn anything (10%).
- **P(B | A) = 1**, because a speciation always counts as "something interesting".
- **P(B) = ν + (1 − ν)(N − 1)/(J − 1)**, the probability that anything interesting happens.
- **P(A | B) = θ/(θ + N − 1)** is the **posterior**: the updated probability once we know something happened (19% when N = 7 in the chart).

**Two more Bayesian links:**
- **Burn-in** is the same idea as in **MCMC**, the method behind most Bayesian statistics: run a random process, throw away the start, then collect samples. Coalescence avoids burn-in altogether.
- In Bayesian evolutionary biology software (e.g. BEAST), the coalescent is used as the **prior on family trees of genes**. It's the same backwards process.

## Markov chains
A **Markov chain** is a random process where the next state depends only on the current state. The forward neutral model is one: the next community depends only on the current community. **Equilibrium** is the chain's **stationary distribution**: the long-run probabilities of each kind of community. Forward simulation **approximates** a draw from it (better with longer burn-in). Coalescence draws from it **exactly**.

## Monte Carlo and HPC (like Part 1)
**Monte Carlo** means estimating something by averaging many random runs. One coalescence run gives **one** random equilibrium community. To get the **typical** SAD, average many runs. That's the same logic as Part 1 panel b (many runs → fraction extinct). Runs are independent, so they're easy to split across HPC jobs.

## Population genetics: where coalescence comes from
Coalescent theory was invented for **genes** (Kingman, 1982) and borrowed for ecology. The translation:

| Ecology | Genetics |
|---|---|
| individual | gene copy |
| species | allele (gene variant) |
| speciation | mutation to a brand-new allele |
| ecological drift | genetic drift |

"Two individuals share an ancestor, so they share a species" is the same as "two gene copies share an ancestor, so they share an allele".

## A forwards way to get the same answer: the "Chinese restaurant"
Run the B4 algorithm in reverse and you get a way to build the SAD **forwards, one individual at a time**:
1. The 1st individual is a new species.
2. The (k + 1)th individual is a **new species** with probability **θ/(θ + k)**. Otherwise it **copies the species of a random earlier individual**.
3. Stop after J individuals.

(The name: customers entering a restaurant either start a new table or join a random earlier customer's table. Big tables attract more people, which is why neutral communities have a few common species and many rare ones.)

**A useful consequence.** Each individual adds a new species with probability θ/(θ + k), so the **average species richness at equilibrium** is

$$E[S] = \sum_{k=0}^{J-1} \frac{\theta}{\theta + k}$$

(E[S] means "the average number of species"; Σ means "add up over k = 0, 1, ..., J − 1".)

| J | ν | θ | Average species richness |
|---|---|---|---|
| 5 | 0.2 | 1.00 | 2.28 |
| 14 | 0.1 | 1.44 | 3.93 |
| **100** | **0.1** | **11.0** | **25.89** (Part 2 defaults) |
| 100 | 0.2 | 24.75 | 40.44 |

---

# Part F – Coursework, summary, self-test

## How this maps onto coursework Part 2 (my suggestions, not from the slides)
- **Panel b** (average SAD at equilibrium, in octaves): coalescence is ideal. Run it many times, convert each `abundances` to octaves, and average. No burn-in to choose. This is the **stretch goal**.
- **Panel a** (richness over time from two starting communities): needs the **forward** simulation. Coalescence has no time axis and no starting community.
- **Checks you can do:**
    - With the defaults (J = 100, ν = 0.1), your forward simulation's richness should wobble around **≈ 25.9** once it's at equilibrium.
    - Coalescence octaves (averaged) should match forward-simulation equilibrium octaves (averaged), up to noise.
    - Every coalescence run's `abundances` must add up to J.

## Summary in five sentences
1. Today's species are completely determined by the **ancestry lines** of today's individuals. Everyone else is wasted work.
2. **Coalescence** traces those lines **backwards** from today: lines **merge** when two individuals share an ancestor (add their counts), and a line **ends** when it reaches the birth of its species (record its count).
3. Since the model is **neutral**, the backwards history can be **invented with dice** (it doesn't need a forward simulation), and it is statistically identical to a real one.
4. Skipping "nothing interesting" events gives P(speciation) = **θ/(θ + N − 1)** with **θ = ν(J − 1)/(1 − ν)**, so every loop is a merge or an end: **J − 1 loops in total**.
5. It's fast and always at equilibrium, but it can't do time series and only works for neutral models.

## Self-test (click to reveal answers)

<details><summary><b>1.</b> In your own words, what is a lineage?</summary>

The line of ancestry of one of today's individuals, traced backwards: it, then its parent, then its parent's parent, and so on.
</details>

<details><summary><b>2.</b> In the 4-individual example, why do P and Q end up as the same species, even though we "didn't know" their species?</summary>

Because P is Q's child (their lineages coalesced at step 4), and no speciation happened between them. A child without a speciation has its parent's species.
</details>

<details><summary><b>3.</b> Going backwards, lineages with counts 3 and 4 merge. What's the new count? What happens to N?</summary>

7. N goes down by 1.
</details>

<details><summary><b>4.</b> A lineage with count 5 reaches a speciation. What gets recorded? What happens to N?</summary>

The number 5 is added to `abundances` (one species with 5 individuals). The lineage is removed, so N goes down by 1.
</details>

<details><summary><b>5.</b> How can coalescence know who someone's parent was without simulating the past?</summary>

It doesn't know. It picks the parent at random with the correct probabilities (any other individual, equally likely), exactly as the forward model would. That's only valid because the model is neutral: species never affect who is the parent.
</details>

<details><summary><b>6.</b> J = 100, ν = 0.1. What is θ? What's the chance of speciation when N = 100? When N = 2?</summary>

θ = 0.1 × 99/0.9 = 11. At N = 100: 11/(11 + 99) = 0.1 (= ν, as it must be when tracing everyone). At N = 2: 11/(11 + 1) ≈ 0.92.
</details>

<details><summary><b>7.</b> Why is there no "nothing happens" option in the pseudocode?</summary>

Because those events don't change any counts, so they're skipped, and θ/(θ + N − 1) is the speciation probability **given that** something interesting happened (Bayes' rule / Gillespie's "which event next").
</details>

<details><summary><b>8.</b> Why can't coalescence draw Part 2 panel a?</summary>

Panel a shows richness over time from two chosen starting communities. Coalescence has no starting community (it starts today and goes back) and skips the timing of events. It only produces equilibrium snapshots.
</details>

<details><summary><b>9.</b> Your code returns abundances [3, 1, 2, 2] for J = 10. Is something wrong?</summary>

Yes: 3 + 1 + 2 + 2 = 8, not 10. Some counts were lost, e.g. a lineage deleted without being recorded or merged, or line (l) (recording the last lineage) was forgotten.
</details>
