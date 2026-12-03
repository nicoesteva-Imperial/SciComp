# Part 3: habitat loss (paper breakdown, references, ideas)

Started 02/12. Topic chosen: **habitat loss and extinction dynamics** (option 7 in the brief).
The brief needs at least 10 references, in Harvard style.
Main paper (PDF in this folder): de Jager and Pos (2026), *Ecosphere*.

---

## 1. The paper in one paragraph

de Jager, M. and Pos, E.T. (2026) 'Variation in species' dispersal capacities amplifies effects of habitat loss and fragmentation on biodiversity loss', *Ecosphere*, 17(1), e70516. doi:10.1002/ecs2.70516.

**Summary.** Most models of habitat loss assume all species disperse equally well (neutral theory). The authors built a neutral-style individual-based model on a grid of 400 patches. They destroyed 0–95% of the patches in three spatial patterns (clustered, fractal, random), and compared communities where all species disperse the same distance with communities where species differ.
- **Main finding:** when species differ in dispersal, far more species are lost, especially after the community has had time to settle.
- **Second finding:** whether random (scattered) habitat loss is "better" or "worse" depends on **when** you count species. Right after the loss it looks least bad; once the community has settled it's the worst.

---

## 2. The question and hypothesis

- **Question:** how does variation in dispersal ability between species change the effect of habitat loss and fragmentation on species loss?
- **Hypothesis:**
    - In intact habitat, long-distance dispersers dominate. After habitat loss, short-distance dispersers take over, because offspring sent far away land in destroyed habitat and die.
    - Patches then become isolated from each other, and species die out through **ecological drift** (random births and deaths, as in your Part 2 model).
- **Gap they're filling:** Thompson, Chisholm and Rosindell (2019) studied this with a fully neutral model, where all species disperse the same. Nobody had tested species that differ.

---

## 3. Methods, broken down (with their real numbers)

### 3a. The model, compared with my Part 2 model

| Their model | Value | My Part 2 equivalent |
|---|---|---|
| Landscape | 20 × 20 grid = **400 cells**, edges wrap round (a torus, so no cell is on an edge) | one community, no space |
| Individuals per cell | **1,000** (a "subcommunity") | J = 100 |
| Total individuals | 400 × 1,000 = **400,000** | J = 100 |
| Starting community | **1,000 species, one individual each**, in every cell (maximum richness) | `init_community_max` (exactly the same idea) |
| Zero-sum? | **Yes:** an offspring always replaces someone | **Yes** |
| One timestep ("iteration") | every individual sends **one** offspring to its own cell or a nearby one, where it replaces a random individual | one generation = J/2 deaths, so their timestep ≈ **2 of my generations** |
| How new species arrive | **immigration** from an outside "metacommunity", probability **0.0003** per replacement (taken from Pos *et al.*, 2017, Amazon trees) | **speciation**, ν = 0.1 |
| Do species differ? | only in dispersal distance λ (0 < λ ≤ 1) | no, fully neutral |
| Burn-in | **10,000 iterations** in intact habitat ("more than sufficient") | exact burn-in B (≈ 100 generations) |

**Dispersal kernel (their equation 1).** The chance that an offspring from cell i lands in cell j is

P = 1/(2πλ²) × e^(−l/λ)

- l = the distance between the cells; λ = how far that species tends to disperse.
- **Example with numbers:**
    - Small λ = 0.1: a cell 1 step away gets e^(−1/0.1) = e^(−10) ≈ 0.00005, so almost every offspring stays home.
    - Large λ = 0.8: e^(−1/0.8) = e^(−1.25) ≈ 0.29, so many offspring go to neighbouring cells.
- To save computing time, offspring can only reach the nearest 11 × 11 = **121 cells**.

**Two kinds of simulation:**
- **SD (same dispersal):** every species has λ = 0.8, the median from the DD runs. *Careful: in this paper "SD" means "same dispersal", not standard deviation.*
- **DD (different dispersal):** each species has its own λ between 0 and 1.

### 3b. How they destroyed habitat
- Habitat was removed in steps of **5%**, giving 20 levels from 0% to 95%.
- **Three patterns** (their Figure 1):
    - **random** (μ = 1): scattered holes, so lots of small fragments;
    - **fractal** (μ = 3): in between;
    - **clustered** (μ = 5): one big destroyed area, so the habitat left stays in large blocks.
- The first destroyed cell is picked at random. Each next one is more likely to be near cells already destroyed; equation 2 sets the weights, and a bigger μ means more clustering.
- **Note:** the loss is applied **all at once** at each level. Each level is a separate experiment: 25% loss is not "5% then 5% then 5% …".

### 3c. Experimental design (this is their "HPC" sweep)
- 20 loss levels × 3 patterns × 2 dispersal types (SD/DD) = **120 combinations**.
- **10 replicates** each = 1,200 runs, each 10,000 iterations after the loss.
- Everything was done in R, run in parallel with the `future` package.

### 3d. What they measured
1. **Number of species**, at two **scales** (the whole landscape and one cell) and two **times**:
    - **immediately** after the loss;
    - **after the community has stabilised**, 10,000 iterations later.
2. **Backwards species–area relationship (SAR):** in the intact landscape, remove rows of cells from the count and see how many species are left in a smaller area. This is the "naive prediction" of species loss.
3. **Extinction debt** = species actually present − species predicted by the backwards SAR. Positive means more species are still present than the prediction, so the debt is still to be paid.
4. **Effective connectivity:** the % of individuals whose ancestor 50 timesteps ago lived in a **different** cell. A high % means the cells are well mixed; 0% means each cell is isolated.
5. **Bray–Curtis dissimilarity** between pairs of cells: 0 = the same species in the same amounts; 1 = no species in common.

### 3e. Sensitivity analysis
They checked that the results don't depend on their arbitrary choices: the starting λ values, the range of λ, the kernel shape (exponential, Pareto, Gaussian), the size of the neighbourhood, and a simpler 1D model. The results stayed the same qualitatively. **Worth copying:** test that my conclusions don't depend on J or ν.

---

## 4. Results, figure by figure
Numbers read off the figures, so approximate.

**Figure 2: average dispersal ability λ after stabilising.**
- **0% loss:** λ ≈ 0.8, so long-distance dispersers dominate.
- **Just 5% loss:** λ ≈ 0.2. Short-distance dispersers immediately take over.
- **Up to 95% loss:** it falls slowly to ≈ 0.1.
- **Message:** even a little habitat loss flips which species win.

**Figure 3: total species in the landscape (top row: immediately; bottom row: after stabilising; grey line: backwards SAR).**

| | 0% loss | 50% loss | 95% loss |
|---|---|---|---|
| SD, immediately | ≈ 970 | ≈ 950 | ≈ 850 |
| SD, after stabilising | ≈ 880 | ≈ 700 | ≈ 170 |
| DD, immediately | ≈ 850 | ≈ 780 | ≈ 640 |
| DD, after stabilising | ≈ 860 | ≈ 200–350 (random lowest) | ≈ 50 |
| Backwards SAR (prediction) | ≈ 900 | ≈ 850 | ≈ 650–770 |

- **Immediately after the loss,** more species are present than the SAR predicts, so there is a **positive extinction debt** (most species are still there, just rarer).
- **After stabilising,** far **fewer** species are present than the SAR predicts. The debt was paid and then some: the SAR **underestimates** long-term loss.
- **The random pattern flips:** it gives the **smallest** immediate loss but the **largest** long-term loss (in DD).

**Figure 4: per cell.**
- **Species per cell:**
    - SD falls from ≈ 380 to ≈ 60;
    - DD is already only ≈ 80 at 0% loss and falls to ≈ 0. Short dispersers make each cell much poorer.
- **% of ancestors from elsewhere** (connectivity):
    - SD stays ≈ 100% until about 75% loss;
    - DD starts at ≈ 60% and reaches **0% by about 35% loss** under random loss. The cells become isolated islands.
- **Bray–Curtis:**
    - SD stays ≈ 0.4;
    - DD rises to ≈ 1, so every cell ends up with different species.

---

## 5. Their conclusions
1. Assuming all species disperse equally (neutral) **underestimates** species loss from habitat loss.
2. Whether fragmentation looks good or bad depends on **when** and **at what scale** you measure. This helps explain the Fahrig vs Fletcher/Haddad debate.
3. The backwards SAR gives a positive extinction debt immediately, but long-term losses are much bigger than it predicts.
4. For conservation: clustered loss (keeping habitat in large blocks) loses fewer species per patch.

---

## 6. Limitations and gaps: openings for my project
They list these themselves (Discussion):
- **"Time between habitat loss events, as well as the magnitude of habitat loss per event, presumably will also considerably affect community dynamics and biodiversity loss … Further investigation is thus needed."** ← **A direct, citable gap**: sudden vs gradual habitat loss.
- No speciation: new species only arrive by immigration (0.0003).
- No habitat quality differences, no niches, no species interactions, no edge effects.
- They only measure two times (immediately; 10,000 iterations later). They **don't show how fast** the species are lost (the relaxation curve over time).

My own critical points (useful for the Discussion):
- Extinction debt is defined against the backwards SAR, which is itself a model. In a neutral model with speciation, I can instead compare against the **theoretical equilibrium** for the new J (E[S] = Σ θ/(θ + k), as in Part 2).
- 10,000 iterations "more than sufficient" isn't justified. My exact-burn-in and coalescence tools could check this.

---

## 7. Glossary
- **Subcommunity:** the individuals in one grid cell (1,000 here).
- **Metacommunity:** the large outside species pool that immigrants come from.
- **Dispersal kernel:** the formula for how far offspring land.
- **Torus:** a grid whose edges wrap round (leave on the right, come back on the left).
- **SAR:** species–area relationship, the number of species found in an area of a given size.
- **Backwards SAR:** the SAR from the intact landscape, used to *predict* how many species should survive in a smaller area.
- **Extinction debt:** species still present after habitat loss but doomed to die out later.
- **Relaxation time:** time for richness to settle at its new lower level.
- **Bray–Curtis dissimilarity:** 0 = two communities identical, 1 = nothing in common.
- **Ecological drift:** random changes in abundance from chance births and deaths.
- **Semi-spatially explicit:** cells have positions, but within a cell there is no space.

---

## 8. How this connects to my Part 2 code (ideas, not decided)

### What E[S] means
**E[S] = the expected number of species:** the average richness you'd see at equilibrium if you ran the model many times. It's the theoretical answer to "how many species should my community have?".

**Formula** (Ewens; Lecture 7): E[S] = θ/θ + θ/(θ + 1) + θ/(θ + 2) + … + θ/(θ + J − 1), with θ = ν(J − 1)/(1 − ν).

**Where it comes from (coalescence view).** Build today's community by tracing lineages back. Each time you go back, either:
- two lineages share a parent (no new species), or
- one lineage reaches a speciation event (it founds a new species).

When k individuals are already accounted for, the next one is a **new species** with probability θ/(θ + k). Add up those probabilities and you get the expected number of species.

**With my numbers** (J = 100, ν = 0.1, so θ = 0.1 × 99/0.9 = 11):

| k | term θ/(θ + k) | meaning |
|---|---|---|
| 0 | 11/11 = 1 | the first individual is always a "new" species |
| 1 | 11/12 = 0.917 | |
| 2 | 11/13 = 0.846 | |
| 10 | 11/21 = 0.524 | |
| 50 | 11/61 = 0.180 | |
| 99 | 11/110 = 0.100 | late individuals rarely add a species |

- Running totals: first 10 terms = 7.36, first 50 = 19.26, all 100 = **25.89**.
- This matches Part 2: the panel b octaves added up to 25.85 species.

**Why it matters for Part 3:** cut J from 100 to 50 and θ becomes 0.1 × 49/0.9 = 5.44, so E[S] ≈ 13.1. That's the richness the community should eventually relax to. **Extinction debt at time t = (richness now) − 13.1.**

Key numbers from my model:
- **Before the loss:** J = 100, ν = 0.1 gives θ = ν(J − 1)/(1 − ν) = 11 and E[S] ≈ 26 species.
- **After a 50% loss:** J = 50 gives θ = 5.4 and E[S] ≈ 13 species.
- So the model predicts that losing half the habitat eventually costs about half the species, but not straight away.

Possible paths, simplest first (the brief rewards iterating):
1. **Non-spatial (Part 2 + one change):** run to equilibrium, remove a fraction of individuals at random (J → J′), record richness every generation. Measure the immediate loss, the debt and the relaxation time against the theoretical E[S] for J′. Sweep loss × ν × replicates on HPC.
2. **Sudden vs gradual loss:** the authors' own stated gap. Lose 50% at once, or 10% every k generations, and compare the final richness and the time to get there.
3. **Semi-spatial (closer to the paper):** a few connected communities with migration between them. Destroy whole communities, clustered vs random.
4. **Non-neutral:** species differ in one trait. That is the paper's main point, but harder.

---

## 9. References

### From the paper (full details taken from its reference list)
★ = most relevant to my project.
- ★ de Jager, M. and Pos, E.T. (2026) 'Variation in species' dispersal capacities amplifies effects of habitat loss and fragmentation on biodiversity loss', *Ecosphere*, 17(1), e70516. doi:10.1002/ecs2.70516.
- ★ Thompson, S.E.D., Chisholm, R.A. and Rosindell, J. (2019) 'Characterising extinction debt following habitat fragmentation using neutral theory', *Ecology Letters*, 22(12), pp. 2087–2096. doi:10.1111/ele.13398.
- ★ Tilman, D., May, R.M., Lehman, C.L. and Nowak, M.A. (1994) 'Habitat destruction and the extinction debt', *Nature*, 371(6492), pp. 65–66. doi:10.1038/371065a0.
- ★ Hubbell, S.P. (2001) *The Unified Neutral Theory of Biodiversity and Biogeography*. Princeton, NJ: Princeton University Press.
- ★ Claudino, E.S., Gomes, M.A.F. and Campos, P.R.A. (2015) 'Extinction debt and the role of static and dynamical fragmentation on biodiversity', *Ecological Complexity*, 21, pp. 150–155. doi:10.1016/j.ecocom.2014.11.011.
- ★ Campos, P.R.A., Neto, E.D.C., de Oliveira, V.M. and Gomes, M.A.F. (2012) 'Neutral communities in fragmented landscapes', *Oikos*, 121(11), pp. 1737–1748. doi:10.1111/j.1600-0706.2011.20336.x.
- ★ Chisholm, R.A., Lim, F., Yeoh, Y.S., Seah, W.W., Condit, R. and Rosindell, J. (2018) 'Species–area relationships and biodiversity loss in fragmented landscapes', *Ecology Letters*, 21(6), pp. 804–813. doi:10.1111/ele.12943.
- ★ Loehle, C. and Li, B.L. (1996) 'Habitat destruction and the extinction debt revisited', *Ecological Applications*, 6(3), pp. 784–789. doi:10.2307/2269483.
- ★ Haddad, N.M. *et al.* (2015) 'Habitat fragmentation and its lasting impact on Earth's ecosystems', *Science Advances*, 1(2), e1500052. doi:10.1126/sciadv.1500052.
- ★ Lande, R. (1993) 'Risks of population extinction from demographic and environmental stochasticity and random catastrophes', *The American Naturalist*, 142(6), pp. 911–927. doi:10.1086/285580.
- MacArthur, R.H. and Wilson, E.O. (1967) *The Theory of Island Biogeography*. Princeton, NJ: Princeton University Press.
- Fahrig, L. (2003) 'Effects of habitat fragmentation on biodiversity', *Annual Review of Ecology, Evolution, and Systematics*, 34, pp. 487–515. doi:10.1146/annurev.ecolsys.34.011802.132419.
- Fahrig, L. (2017) 'Ecological responses to habitat fragmentation per se', *Annual Review of Ecology, Evolution, and Systematics*, 48, pp. 1–23. doi:10.1146/annurev-ecolsys-110316-022612.
- Fletcher, R.J. *et al.* (2018) 'Is habitat fragmentation good for biodiversity?', *Biological Conservation*, 226, pp. 9–15. doi:10.1016/j.biocon.2018.07.022.
- Keil, P., Storch, D. and Jetz, W. (2015) 'On the decline of biodiversity due to area loss', *Nature Communications*, 6, 8837. doi:10.1038/ncomms9837.
- Hanski, I., Zurita, G.A., Bellocq, M.I. and Rybicki, J. (2013) 'Species–fragmented area relationship', *PNAS*, 110(31), pp. 12715–12720. doi:10.1073/pnas.1311491110.
- Gonçalves-Souza, T. *et al.* (2025) 'Species turnover does not rescue biodiversity in fragmented landscapes', *Nature*, 640(8059), pp. 702–706. doi:10.1038/s41586-025-08688-7.
- Pos, E. *et al.* (2017) 'Estimating and interpreting migration of Amazonian forests using spatially implicit and semi-explicit neutral models', *Ecology and Evolution*, 7(12), pp. 4254–4265. doi:10.1002/ece3.2930.
- Grimm, V. *et al.* (2020) 'The ODD protocol for describing agent-based and other simulation models: a second update to improve clarity, replication, and structural realism', *Journal of Artificial Societies and Social Simulation*, 23(2), 7. doi:10.18564/jasss.4259.

### Extra (not cited by the paper; details checked on Crossref 02/12)
- ★ Kuussaari, M. *et al.* (2009) 'Extinction debt: a challenge for biodiversity conservation', *Trends in Ecology & Evolution*, 24(10), pp. 564–571. doi:10.1016/j.tree.2009.04.011. *Review of extinction debt: definitions and evidence. Good for the Introduction.*
- ★ Halley, J.M. and Iwasa, Y. (2011) 'Neutral theory as a predictor of avifaunal extinctions after habitat loss', *PNAS*, 108(6), pp. 2316–2321. doi:10.1073/pnas.1011217108. *Uses neutral theory to predict **how fast** species are lost after habitat loss: the relaxation time. Very close to path 1.*
- Gilbert, B., Laurance, W.F., Leigh, E.G. and Nascimento, H.E.M. (2006) 'Can neutral theory predict the responses of Amazonian tree communities to forest fragmentation?', *The American Naturalist*, 168(3), pp. 304–317. doi:10.2307/3844689. *Tests neutral predictions against real fragmented forest data.*
- Rosindell, J., Hubbell, S.P. and Etienne, R.S. (2011) 'The unified neutral theory of biodiversity and biogeography at age ten', *Trends in Ecology & Evolution*, 26(7), pp. 340–348. doi:10.1016/j.tree.2011.03.024. *Overview of neutral theory and its uses.*
- Rosindell, J., Wong, Y. and Etienne, R.S. (2008) 'A coalescence approach to spatial neutral ecology', *Ecological Informatics*, 3(3), pp. 259–271. doi:10.1016/j.ecoinf.2008.05.001. *Coalescence for neutral models (links to Part 2 and Lecture 7).*

**Count:** 12 ★ references, so the minimum of 10 is covered. **Before citing, read at least the abstract of each to check it says what you claim.**

**Read next, in order:**
1. Thompson *et al.* (2019): neutral extinction debt.
2. Halley and Iwasa (2011): neutral relaxation time.
3. Kuussaari *et al.* (2009): the review.

---

## 10. Similar papers (found 02/12)
I checked the existence, authors, journal, volume and pages on Crossref. The one-line summaries are from Claude's knowledge of the papers. **Check them against each abstract before citing.**

### A. Neutral models of habitat loss (closest to my model)
- ★ Halley, J.M., Sgardeli, V. and Triantis, K.A. (2014) 'Extinction debt and the species–area relationship: a neutral perspective', *Global Ecology and Biogeography*, 23(1), pp. 113–123. doi:10.1111/geb.12098. (Published online 2013.) *A neutral model of how an extinction debt is paid off over time after area loss, and how the speed depends on area. The closest to path 1.*
- ★ Solé, R.V., Alonso, D. and Saldaña, J. (2004) 'Habitat fragmentation and biodiversity collapse in neutral communities', *Ecological Complexity*, 1(1), pp. 65–75. doi:10.1016/j.ecocom.2003.12.003. *Neutral community on a lattice with habitat destroyed step by step. Diversity collapses suddenly past a threshold.*
- He, F. and Hubbell, S.P. (2011) 'Species–area relationships always overestimate extinction rates from habitat loss', *Nature*, 473(7347), pp. 368–371. doi:10.1038/nature09985. *Argues that backwards-SAR predictions (the method de Jager and Pos use) overestimate immediate extinctions. Controversial, so it's good for the Discussion.*
- Rosindell, J. and Cornell, S.J. (2007) 'Species–area relationships from a spatially explicit neutral model in an infinite landscape', *Ecology Letters*, 10(7), pp. 586–595. doi:10.1111/j.1461-0248.2007.01050.x. *Spatial neutral model solved with coalescence (links to Lecture 7).*

### B. Theory: speed of species loss and thresholds
- ★ Hanski, I. and Ovaskainen, O. (2002) 'Extinction debt at extinction threshold', *Conservation Biology*, 16(3), pp. 666–673. doi:10.1046/j.1523-1739.2002.00342.x. *The debt is largest, and paid most slowly, when the habitat left is just above the minimum needed.*
- Rybicki, J. and Hanski, I. (2013) 'Species–area relationships and extinctions caused by habitat loss and fragmentation', *Ecology Letters*, 16(s1), pp. 27–38. doi:10.1111/ele.12065. *Compares SAR predictions with model results for loss vs fragmentation.*
- Kitzes, J. and Harte, J. (2015) 'Predicting extinction debt from community patterns', *Ecology*, 96(8), pp. 2127–2136. doi:10.1890/14-1594.1. *Predicts the debt from the species abundance distribution (links to Part 2's octaves).*

### C. Real data: how fast species are lost after habitat loss
Useful for checking whether my relaxation times are realistic.
- ★ Halley, J.M., Monokrousos, N., Mazaris, A.D., Newmark, W.D. and Vokou, D. (2016) 'Dynamics of extinction debt across five taxonomic groups', *Nature Communications*, 7, 12283. doi:10.1038/ncomms12283. *Measures the speed of extinction debt payment across taxa; bigger areas relax more slowly.*
- Brooks, T.M., Pimm, S.L. and Oyugi, J.O. (1999) 'Time lag between deforestation and bird extinction in tropical forest fragments', *Conservation Biology*, 13(5), pp. 1140–1150. doi:10.1046/j.1523-1739.1999.98341.x. *Estimates the "half-life" of bird species loss in Kenyan forest fragments.*
- Ferraz, G. *et al.* (2003) 'Rates of species loss from Amazonian forest fragments', *PNAS*, 100(24), pp. 14069–14073. doi:10.1073/pnas.2336195100. *How many years fragments of different sizes take to lose half their bird species.*
- Wearn, O.R., Reuman, D.C. and Ewers, R.M. (2012) 'Extinction debt and windows of conservation opportunity in the Brazilian Amazon', *Science*, 337(6091), pp. 228–232. doi:10.1126/science.1219013. *Most extinctions caused by past deforestation haven't happened yet, so there's still time to act.*
- Gonzalez, A. (2000) 'Community relaxation in fragmented landscapes: the relation between species richness, area and age', *Ecology Letters*, 3(5), pp. 441–448. doi:10.1046/j.1461-0248.2000.00171.x. *Moss microcosm experiment: richness falls over time after fragmentation, faster in small fragments.*

**Most useful for paths 1 → 2:** Halley, Sgardeli and Triantis (2014), Solé *et al.* (2004), Hanski and Ovaskainen (2002) and Halley *et al.* (2016).

### Parameter sources (added 03/12, for choosing ν)
- ★ Condit, R., Chisholm, R.A. and Hubbell, S.P. (2012) 'Thirty years of forest census at Barro Colorado and the importance of immigration in maintaining diversity', *PLoS ONE*, 7(11), e49826. doi:10.1371/journal.pone.0049826. *The observed arrival rate of species new to a 50 ha tropical plot: about 1 × 10⁻⁴ per recruit.*
- Jabot, F. and Chave, J. (2009) 'Inferring the parameters of the neutral theory of biodiversity using phylogenetic information and implications for tropical forests', *Ecology Letters*, 12(3), pp. 239–248. doi:10.1111/j.1461-0248.2008.01280.x. *Immigration rates about 100× lower than earlier estimates; m reflects long-distance dispersal.*
- Etienne, R.S. (2005) 'A new sampling formula for neutral biodiversity', *Ecology Letters*, 8(3), pp. 253–260. doi:10.1111/j.1461-0248.2004.00717.x. *Earlier BCI estimate: m ≈ 0.1.*
- Etienne, R.S., Alonso, D. and McKane, A.J. (2007) 'The zero-sum assumption in neutral biodiversity theory', *Journal of Theoretical Biology*, 248, pp. 522–536. *Zero-sum isn't crucial (cited by Campos et al. 2012; check the DOI).*
