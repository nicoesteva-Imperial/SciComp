# Part 3 write-up reference sheet

Built 07/12 from the design log ([Part3_Combined_design.md](Part3_Combined_design.md)), the workflow ([Part3_Workflow.md](Part3_Workflow.md)) and the paper notes ([Part3_Habitat_loss.md](Part3_Habitat_loss.md), [Part3_Campos2012.md](Part3_Campos2012.md)).

**Purpose:** everything needed to write the report quickly, in one place, laid out in the order of the report. This sheet records the choices, numbers and sources; the wording is mine to write.

Every number here comes from our runs or the cited papers. ⚠ = still to verify before citing. Main-run results (HPC, 1,170 runs, 07/12) are in section 3a; the pilot numbers are in 3b.

---

## 0. The report at a glance

| Section | Suggested words (≤ 1,000 total) | Main content | Figures and tables |
|---|---|---|---|
| Introduction | ~200 | habitat loss, extinction debt; neutral vs dispersal-variable models; the gap; question and hypotheses | – |
| Methods | ~300 | model, immigration, scenarios, loss, burn-in, k, runs (HPC), analysis | conceptual figure (`part3_parameters.png`, simplified) |
| Results | ~250 | species lost vs % lost (SD, narrow, wide × 3 patterns); immediate vs delayed; mean λ; which species survive | main figure (`part3_results.png`, 5 panels) + Table 1 (`results/part3_table1.csv`); S1 optional |
| Discussion | ~250 | answer, mechanism, comparison with de Jager and Pos, limitations, implications | – |

**The question (restated 04/12):**
> In a landscape losing habitat 5% at a time, does variation in dispersal distance among species (with the same average dispersal as a uniform community) change how many species are lost, and how quickly, under random, fractal and clustered loss? And within the varied community, do short- or long-distance dispersers survive better?

---

## 1. Introduction

| # | Point to make | Evidence / number | Source |
|---|---|---|---|
| 1 | Habitat loss is a main driver of biodiversity loss; fragments keep losing species long after the loss | Fragmentation effects are lasting and global; species loss continues for decades | Haddad *et al.* (2015) |
| 2 | **Extinction debt:** species that are still present but doomed | Defined and modelled | Tilman *et al.* (1994); Kuussaari *et al.* (2009) |
| 3 | The debt is paid over time, so the timing matters | Bird "half-lives" in fragments; relaxation in microcosms | Brooks, Pimm and Oyugi (1999); Halley *et al.* (2016); Gonzalez (2000) |
| 4 | Neutral theory is a standard tool for predicting species loss after habitat loss | Neutral predictions of debt and relaxation time | Hubbell (2001); Halley and Iwasa (2011); Thompson, Chisholm and Rosindell (2019) |
| 5 | **But neutral models assume every species disperses equally** | Thompson *et al.* used equal dispersal | Thompson, Chisholm and Rosindell (2019) |
| 6 | When species differ in dispersal (DD), far more species are lost than with equal dispersal (SD); short dispersers take over | DD after stabilising: ≈ 50 species at 95% loss vs ≈ 170 for SD; mean λ 0.8 → 0.2 after just 5% loss | de Jager and Pos (2026) |
| 7 | The spatial pattern of loss matters, not just the amount | Scattered vs compact loss give different richness | Campos *et al.* (2012); de Jager and Pos (2026) |
| 8 | **The gap:** loss happened all at once at each level; the timing of loss events was not studied | Quote: *"Time between habitat loss events, as well as the magnitude of habitat loss per event, presumably will also considerably affect community dynamics and biodiversity loss … Further investigation is thus needed."* | de Jager and Pos (2026), Discussion ⚠ page |
| 9 | **My study:** gradual loss (5% every 100 generations), SD vs DD with the **same mean** λ (only the variation differs), 3 patterns, and individual species' fates | – | – |

**Hypotheses** (each with its mechanism):

| Hypothesis | Mechanism |
|---|---|
| H1: DD loses more species than SD, and wide DD loses more than narrow DD | Seeds sent far land in destroyed cells and are lost; species with long dispersal lose more seeds |
| H2: short dispersers survive better, so mean λ falls with loss | The same seed loss, at the species level |
| H3: random (scattered) loss hurts more than clustered loss | Destroyed cells are next to more habitat cells |
| H4: part of the loss is delayed (an extinction debt), and the debt is larger in DD | Drift and isolation after each step |

---

## 2. Methods: every choice, why, and where it comes from

### 2a. The model
| Choice | Value | Why | Source |
|---|---|---|---|
| Model type | Individual-based, spatially explicit, zero-sum neutral model; species differ only in dispersal (λ) | Isolates the effect of dispersal | Hubbell (2001); de Jager and Pos (2026) |
| Landscape | 10 × 10 cells × 50 trees = 5,000 trees | Small enough for an exact burn-in and fast runs (about 1.5 min); de Jager and Pos used 20 × 20 × 1,000 | own pilots (03–04/12) |
| Edges | **Closed:** seeds leaving the grid are lost | A reserve surrounded by unsuitable land; I rejected a torus | own decision (04/12) |
| One birth attempt | A random tree in a random habitat cell is the parent; its seed lands in a cell drawn from its kernel and replaces a random tree there; seeds landing in destroyed or off-grid cells are lost | Birth-first replacement (zero-sum) | de Jager and Pos (2026) |
| Generation | (trees alive) / 2 attempts = 2,500 when intact | As in Part 2 | Part 2 model |
| Dispersal kernel | P ∝ e^(−distance/λ) over an 11 × 11 window (half_width = 5) | 2-D exponential kernel, window limited for speed | de Jager and Pos (2026), eq. 1 |
| What λ means | λ = 0.6: 38% of seeds stay home, mean distance 1.0 cells; λ = 1.0: 16% stay home, 1.8 cells | – | own calculation |
| SD | Every species λ = 0.8 | The median DD value in de Jager and Pos | de Jager and Pos (2026) |
| DD narrow (main) | λ ~ Uniform(0.6, 1.0), mean 0.8 | **Same mean as SD**, so only the *variation* differs | own decision (04/12) |
| DD wide (extreme) | λ ~ Uniform(0.2, 1.4), mean 0.8 | "Very short vs very long" dispersers | own decision (04/12) |

### 2b. Immigration from a regional pool
| Choice | Value | Why | Source |
|---|---|---|---|
| New species arrive by | Immigration from a **neutral metacommunity**; no local speciation | Ecological time scale; with only rare new species (ν = 0.001) one species took over (62–98%) in DD | Hubbell (2001); pilot 1 (03–04/12) |
| Immigration rate | **m = 0.03** per birth attempt (about 75 immigrants per generation) | Tested 0.01, 0.03, 0.1: 0.03 stops the takeover and keeps the debt visible; BCI m ≈ 0.1 ⚠ | Etienne (2005) ⚠; own tests (04/12) |
| Pool diversity | **θ = 50**, 100,000 trees → about 381 species (a few common, many rare) | BCI estimate ⚠ | Hubbell (2001) ⚠; Etienne (2005) ⚠ |
| How the pool is built | Neutral sampling rule: tree *i* is a new species with probability θ/(θ + i − 1), otherwise a copy of a random earlier tree | Equilibrium abundances of a neutral metacommunity; same maths as Part 2's E[S] | Hubbell (2001); Part 2 |
| Who arrives | Chance ∝ pool abundance × λ | Immigrants *"selected using weighted random sampling that depended on the species' dispersal capacity"*; "∝ λ" is my assumption (their formula isn't given) | de Jager and Pos (2026), p. 3 |
| Pool per run | New pool per seed; SD and DD with the same seed share abundances | Paired comparison, less noise | own design |
| Meaning of "lost" | Absent from the landscape; pool species can return (rescue) | Same meaning as de Jager and Pos's "species loss" | de Jager and Pos (2026) |

### 2c. Start and burn-in
| Choice | Value | Why | Source |
|---|---|---|---|
| Start | Every cell holds species 1–50, one tree each | Maximum starting diversity | de Jager and Pos (2026) |
| Start species' λ | All 0.8 (`lambda_init = "mean"`) | Removes a priority effect created by the artificial start (founders begin with 100 trees in every cell); results after B don't depend on it (pilot 2) | Fukami (2015) ⚠; own pilot (07/12) |
| Burn-in rule | B = the first generation when no start-species tree is left (every tree is a pool species) | Exact, not an arbitrary length; from Part 2 | Part 2 model |
| Burn-in length | Median 214–302 generations (pilot 2); never failed in 60 runs | – | pilot 2 (07/12) |
| Safety stop | max_gen = 20,000 | – | – |

### 2d. Habitat loss
| Choice | Value | Why | Source |
|---|---|---|---|
| Amount | 5% of cells (5 cells) per step, 19 steps → 95% | Gradual loss: the gap in de Jager and Pos | de Jager and Pos (2026) |
| Time between steps | **k = 100 generations** | 87% of the debt is paid within 100 generations (pilot 2) | own pilot (07/12) |
| Patterns | μ = 1 random, 3 fractal, 5 clustered; next cell chosen with weight ∝ Σ (distance to destroyed cells)^(−μ) | – | de Jager and Pos (2026), eq. 2 |
| Destroyed cell | All trees die; the cell never recovers and receives no seeds | Permanent loss | – |

### 2e. What is recorded and analysed
| Response | Measured as | Answers |
|---|---|---|
| Species lost vs % lost | Richness just before, right after and 100 generations after each step | H1, H3 |
| Immediate vs delayed loss | Right after (direct) vs 100 generations later (debt) | H4, "how quickly" |
| Who wins | Mean λ of the trees vs % lost | H2 |
| Individual fates | Each species alive at B: its λ, pool abundance, first absence, present at the end | H2, "short vs long" |

### 2f. Verification and computing
| Item | Detail |
|---|---|
| Tests | 95 automated checks (`code/test_part3.R`). Key ones: kernel shares; zero-sum; pool against theory (152.5 species vs E[S] = 152.7; 47.5 singletons vs 47.7); arrival weights (9.6× for 10× abundance; 1.69× for λ 1.0 vs 0.6, expected 1.67); m = 1 sampling check (31.83 vs 31.80); reproducibility |
| Pilot 2 | 90 runs: start independence (Part A) and debt timing (Part B) |
| HPC | Imperial CX3, PBS array jobs (Part 1 template); ≤ 100 jobs × 12 h for all of Part 3 (course rule) |
| Software | R; base graphics; scripts in `code/part3_*.R` |

---

## 3. Results

### 3a. Main results: checklist for writing the Results
Main block: m = 0.03, k = 100, 50 replicates per scenario × pattern (450 runs). Sensitivity: 4 blocks × 180 runs. **1,170/1,170 runs finished, 0 failed** (CX3, 20 array jobs).
- **Values:** mean (95% CI).
- **"% remaining":** species 100 generations after a step, as % of richness just before the first step.
- **Paired differences:** same seed, so the same pool.
- **Sources:** `results/part3_analysis.rda`, `results/part3_table1.csv`; the design log, sections 13 and 13a.

**Order to write them in:** answer each part of the question in turn (✔ = supported).

| # | Claim to write | Numbers | Figure |
|---|---|---|---|
| R0 | Setup worked: same starting richness in every pattern (patterns differ only after B), so comparisons are paired | Richness before loss: SD 131.3 (128.5–134.1), narrow 127.4 (124.7–130.1), wide 113.2 (110.6–115.8) | Table 1 |
| R1 | **How many (H1 ✔):** DD loses more species than SD, and wide more than narrow, in every pattern | % remaining at 95% loss: SD 30.6–33.0, narrow 21.4–23.0, wide 10.8–10.9 (CIs ±1) | a, Table 1 |
| R2 | The gap is large and certain (paired by seed) | SD − narrow: +9.3 to +10.1 points; narrow − wide: +10.5 to +12.1 points (every CI excludes 0) | Table 1 |
| R3 | DD loses species earlier along the gradient | Half the species gone at (median L50): SD 87–90% habitat lost, narrow 78–81%, wide 61–64%. Paired L50 difference: SD − narrow 8–9 points, narrow − wide 14–20 points | a, Table 1 |
| R4 | Wide DD tracks the habitat line most closely | At 50% loss: SD 84–88% of species remain, narrow 75–79%, wide 60–64% | a |
| R5 | **Pattern (H3 ✘, weak):** the loss pattern matters little | At 95%, patterns differ by ≤ 2.4 points within a scenario. At 50%: clustered slightly *worse* than random for SD (84.1 vs 88.2) and narrow (74.8 vs 78.7), slightly *better* for wide (64.3 vs 59.6). **Opposite to H3 for SD and narrow** | a |
| R6 | **How quickly (H4 ✔):** about half the species are lost immediately in every scenario, but DD adds more delayed loss | Immediate: SD 49–50%, narrow 53–55%, wide 51–53%. Delayed (within 100 generations): SD 17–20%, narrow 22–25%, wide 36–38% | b |
| R7 | The delayed share (the extinction debt) grows with dispersal variation | Delayed as a share of all losses: SD 26–29%, narrow 28–32%, wide 41–43%. Paired narrow − wide delayed: −12 to −15 points | b |
| R8 | **Short vs long (H2 ✔):** short dispersers take over as habitat is lost | Mean λ of the trees, B → 95%: narrow 0.726 → 0.653; wide 0.494 → 0.265 (random), 0.274 (fractal), 0.280 (clustered). Already below the range mean (0.8) before loss | c |
| R9 | The species that persist are the shortest dispersers | Only 481 of 36,495 DD species (1.3%) were never absent from B to the end (others turned over by drift and immigration). Survival by the species' λ rank in its run: rank 1 = 39% (narrow), 27% (wide); ranks 2–5 = 14–30%; past rank 10 ≈ 0. Survivors' median λ: narrow 0.61, wide 0.24 (none above 0.32) | d |
| R10 | Short dispersal helps beyond abundance | Logistic regression, odds ratio per +0.1 λ: 0.004–0.09; adjusted for trees at B and pool abundance: 0.002–0.05 (all CIs < 1) | text |
| R11 | Counting returns by immigration, short dispersers are still most often present at the end | Present at the end: shortest λ bin 33% (narrow), 29% (wide); other bins about 16–23% (narrow) and 6–10% (wide), rising slightly at long λ (immigrants weighted by λ) | e |
| R12 | **Robustness (S1):** SD > narrow > wide at every m and k | % remaining at 95% (patterns pooled), SD / narrow / wide: m = 0.01: 27.1 / 14.0 / 7.8; m = 0.03: 31.9 / 22.1 / 10.9; m = 0.1: 37.4 / 34.7 / 19.5; k = 20: 33.8 / 24.5 / 12.3; k = 500: 30.7 / 22.3 / 11.0 | S1 (supplement) or text |
| R13 | Immigration matters more than the pace of loss | m changes SD by 10 points and narrow by 21; k changes any scenario by about 3 or less. Strong immigration (m = 0.1) almost closes the SD-narrow gap but not the gap to wide. Delayed losses fall with m (wide: 44% of species at m = 0.01, 37% at 0.03, 25% at 0.1) | S1 |

**Figure legend notes:**
- **(a)** lines = mean of 50 runs, bands = 95% CI, colour = dispersal, line type = loss pattern, dotted = % habitat remaining.
- **(b)** side by side: solid = immediate (lost at the step), light = delayed (within the next 100 generations), each with a 95% CI.
- **(c)** DD only (SD is fixed at 0.8); line type = loss pattern.
- **(d)** proportion of species never absent from B to the end, by λ rank in their run (1 = shortest disperser), with patterns pooled; bands = Wilson 95% CI.
- **(e)** proportion present at the end, by λ (12 bins), with patterns pooled.

### 3b. Pilots (support the Methods choices)
| Finding | Numbers | Where |
|---|---|---|
| The ranking SD > DD narrow > DD wide holds at every m tested | Equal pool test at 95% loss: m = 0.01: 18 / 10 / 5%; m = 0.03: 18 / 11 / 5%; m = 0.1: 25 / 19 / 10% | design log, 04/12 |
| Mild edge advantage even before loss | DD mean λ settles below the mean of the range (narrow 0.72, wide 0.47) | pilot 2 |
| Start doesn't matter after B | Differences between start types within 2 SE (richness and mean λ) | pilot 2, Part A |
| Debt paid quickly | 87% within 100 generations; half-life 7–21 generations | pilot 2, Part B |

---

## 4. Discussion: points prepared

| Topic | Point | Source |
|---|---|---|
| Agreement | DD loses more than SD, and short dispersers take over, as in de Jager and Pos (R1, R8) | de Jager and Pos (2026) |
| Mechanism | Seeds aimed at destroyed or off-grid cells are lost (model rule); long dispersers send more seeds there, so they lose more as habitat shrinks and holes multiply | model; H1 |
| "How quickly" | DD doesn't only lose more, it loses them *later* after each step (larger debt, R7): forecasts made right after a loss event underestimate DD's losses | Kuussaari *et al.* (2009) |
| Pattern | Pattern mattered little and, for SD and narrow, clustered loss was slightly worse at 50%, against H3. A possible reason: in a small 10 × 10 grid with closed edges, the remaining habitat is near an edge either way | Campos *et al.* (2012); de Jager and Pos (2026) |
| Difference | In their **pristine** landscape long dispersers dominated (*"short-distance dispersing species are outcompeted by the long-distance dispersing species"*); in ours short dispersers have a mild edge. Cause: their torus vs our closed edges (a reserve) | de Jager and Pos (2026) |
| Debt and immigration | Immigration rescues species: at m = 0.1, SD and narrow nearly converge, while at m = 0.01 all lose more and the delayed share is largest (R12, R13) | Halley and Iwasa (2011); Hanski and Ovaskainen (2002) |
| Why selection matters | With N·s ≫ 1 (5,000 × ~0.03 ≈ 150), even small fitness differences dominate: random trait variation loses species | Purves and Turnbull (2010); Zhou and Zhang (2008) |
| Fragmentation debate | Effects depend on when and how we measure | Fahrig (2017); Fletcher *et al.* (2018) |
| Limitations | Small world (5,000 trees); closed edges; no fecundity–dispersal trade-off (Muller-Landau 2010; Thomson *et al.* 2011 complicate it); λ-weighting of immigrants assumed; start λ fixed (shown not to matter); m and k are model choices (sensitivity runs) | as listed |
| Implications | Neutral (equal-dispersal) forecasts underestimate species loss, by about 10 points of richness for modest variation and about 20 for wide variation; and much of the extra loss arrives late | de Jager and Pos (2026) |

---

## 5. Figures available
| File | Shows | Use in the report? |
|---|---|---|
| `images/part3_parameters.png` | The model and every parameter | Methods (simplified) |
| `images/part3_simulation.png` | One real run: maps, richness, mean λ | Possibly a supplement |
| `images/part3_pilot2.png` | Start independence; debt timing | Methods justification (supplement) |
| `images/part3_loss_patterns.png` | Random, fractal, clustered loss | Methods |
| `images/part3_seed_kernel.png` | Kernels for λ 0.6 and 1.0; edge and hole losses | Methods |
| `images/part3_results.png` (`results/part3_figure.pdf`) | a % remaining; b immediate vs delayed; c mean λ; d survival by λ rank; e present at end | **Results (main figure)** |
| `results/part3_figure_vertical.png` (7.2 × 10 in, 300 dpi) | The same 5 panels in a portrait layout (a / b c / d e) | **Results: use this in the document** |
| `results/part3_panels/part3_panel_[a-e].png` (300 dpi) | Each panel on its own | If the panels are placed separately |
| `results/part3_figure_S1.pdf` / `.png` | % remaining at 95% vs m and vs k | Supplement |

---

## 6. References (Harvard; ⚠ = verify before citing)
**Core (planned citations):**
1. Brooks, T.M., Pimm, S.L. and Oyugi, J.O. (1999) 'Time lag between deforestation and bird extinction in tropical forest fragments', *Conservation Biology*, 13(5), pp. 1140–1150. doi:10.1046/j.1523-1739.1999.98341.x.
2. Campos, P.R.A., Neto, E.D.C., de Oliveira, V.M. and Gomes, M.A.F. (2012) 'Neutral communities in fragmented landscapes', *Oikos*, 121(11), pp. 1737–1748. doi:10.1111/j.1600-0706.2011.20336.x.
3. de Jager, M. and Pos, E.T. (2026) 'Variation in species' dispersal capacities amplifies effects of habitat loss and fragmentation on biodiversity loss', *Ecosphere*, 17(1), e70516. doi:10.1002/ecs2.70516.
4. Etienne, R.S. (2005) 'A new sampling formula for neutral biodiversity', *Ecology Letters*, 8(3), pp. 253–260. doi:10.1111/j.1461-0248.2004.00717.x. ⚠ (θ and m values for BCI)
5. Fukami, T. (2015) 'Historical contingency in community assembly: integrating niches, species pools, and priority effects', *Annual Review of Ecology, Evolution, and Systematics*, 46, pp. 1–23. ⚠ (check the details and doi)
6. Haddad, N.M. *et al.* (2015) 'Habitat fragmentation and its lasting impact on Earth's ecosystems', *Science Advances*, 1(2), e1500052. doi:10.1126/sciadv.1500052.
7. Halley, J.M. and Iwasa, Y. (2011) 'Neutral theory as a predictor of avifaunal extinctions after habitat loss', *PNAS*, 108(6), pp. 2316–2321. doi:10.1073/pnas.1011217108.
8. Hubbell, S.P. (2001) *The Unified Neutral Theory of Biodiversity and Biogeography*. Princeton, NJ: Princeton University Press. ⚠ (page for θ ≈ 50 at BCI)
9. Kuussaari, M. *et al.* (2009) 'Extinction debt: a challenge for biodiversity conservation', *Trends in Ecology & Evolution*, 24(10), pp. 564–571. doi:10.1016/j.tree.2009.04.011.
10. Purves, D.W. and Turnbull, L.A. (2010) 'Different but equal: the implausible assumption at the heart of neutral theory', *Journal of Animal Ecology*, 79(6), pp. 1215–1225. doi:10.1111/j.1365-2656.2010.01738.x.
11. Thompson, S.E.D., Chisholm, R.A. and Rosindell, J. (2019) 'Characterising extinction debt following habitat fragmentation using neutral theory', *Ecology Letters*, 22(12), pp. 2087–2096. doi:10.1111/ele.13398.
12. Tilman, D., May, R.M., Lehman, C.L. and Nowak, M.A. (1994) 'Habitat destruction and the extinction debt', *Nature*, 371(6492), pp. 65–66. doi:10.1038/371065a0.

**Optional (Discussion or Methods detail):**
- Fahrig, L. (2017) 'Ecological responses to habitat fragmentation per se', *Annual Review of Ecology, Evolution, and Systematics*, 48, pp. 1–23. doi:10.1146/annurev-ecolsys-110316-022612.
- Fletcher, R.J. *et al.* (2018) 'Is habitat fragmentation good for biodiversity?', *Biological Conservation*, 226, pp. 9–15. doi:10.1016/j.biocon.2018.07.022.
- Gonzalez, A. (2000) 'Community relaxation in fragmented landscapes: the relation between species richness, area and age', *Ecology Letters*, 3(5), pp. 441–448. doi:10.1046/j.1461-0248.2000.00171.x.
- Halley, J.M., Monokrousos, N., Mazaris, A.D., Newmark, W.D. and Vokou, D. (2016) 'Dynamics of extinction debt across five taxonomic groups', *Nature Communications*, 7, 12283. doi:10.1038/ncomms12283.
- Hanski, I. and Ovaskainen, O. (2002) 'Extinction debt at extinction threshold', *Conservation Biology*, 16(3), pp. 666–673. doi:10.1046/j.1523-1739.2002.00342.x.
- Muller-Landau, H.C. (2010) 'The tolerance–fecundity trade-off and the maintenance of diversity in seed size', *PNAS*, 107(9), pp. 4242–4247. doi:10.1073/pnas.0911637107.
- Thomson, F.J., Moles, A.T., Auld, T.D. and Kingsford, R.T. (2011) 'Seed dispersal distance is more strongly correlated with plant height than with seed mass', *Journal of Ecology*, 99(6), pp. 1299–1307. doi:10.1111/j.1365-2745.2011.01867.x.
- Zhou, S.-R. and Zhang, D.-Y. (2008) 'A nearly neutral model of biodiversity', *Ecology*, 89(1), pp. 248–258. doi:10.1890/06-1817.1.

---

## 7. Symbols and terms
| Symbol / term | Meaning | Value |
|---|---|---|
| λ | A species' dispersal scale (kernel e^(−d/λ)) | SD 0.8; DD 0.6–1.0 or 0.2–1.4 |
| m | Chance that a birth attempt is an immigrant from the pool | 0.03 (sensitivity 0.01, 0.1) |
| θ | Fundamental biodiversity number: the pool's diversity ("the tap"); about the number of single-tree species | 50 |
| μ | Clumping of the habitat loss | 1, 3, 5 |
| k | Generations between loss steps | 100 (sensitivity 20, 500) |
| B | Burn-in: the generation when the start is forgotten | measured each run |
| SD / DD | Same / different dispersal | – |
| Extinction debt | Species lost *after* a step (doomed but still present right after it) | delayed losses: 17–38% of species by 95% loss |
