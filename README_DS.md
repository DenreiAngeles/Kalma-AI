# Kalma × DASS-42: Exploratory Data Analysis

**Course:** Fundamentals of Data Science
**Team:** Denrei Samuel M. Angeles · Eon Maxell P. Busque · Janison Giane A. Bustos · Hubert Ross O. San Gil
**Repository:** fork of [JaredAningalan/Kalma](https://github.com/JaredAningalan/Kalma), a mobile companion for emotional wellness support
**Companion document:** [README_AI.md](README_AI.md) shows how these findings became a feature inside the app.
**Presentation:** [Watch the Data Science presentation](https://drive.google.com/file/d/1uiwcCdcrsNAkAYisRMR2y5aUp6aQP6nD/view)

[Read the Data Science storyboard (PDF)](docs/kalma-ds-storyboard.pdf). It follows the ASEAN Data Science Explorers landscape storyboard format for this course. See [Reproduce the storyboard](#reproduce-the-storyboard) for the source figures and PDF build steps.

> **Note:** This analysis is not a diagnosis. It describes the people who took an online questionnaire, not whole countries.

---

## 1. The question

Kalma helps people notice and look after how they feel. Before adding anything to the app, we wanted to understand its likely users through real data:

1. How common are depression, anxiety and stress symptoms among people like Kalma's users?
2. Who struggles most, by age, region and field of study?
3. Which everyday experiences are most common, and do they come together?
4. Can these findings support a feature that runs on a phone?

## 2. The dataset

| | |
|---|---|
| **Name** | Depression Anxiety Stress Scales, 42-item version (DASS-42) responses |
| **Source** | Open Source Psychometrics Project, collected 2017–2019, published 2019 ([openpsychometrics.org/_rawdata](https://openpsychometrics.org/_rawdata/)) |
| **Size** | 39,775 responses, 172 columns |
| **Questionnaire** | DASS-42 (Lovibond & Lovibond, 1995): 42 statements, 14 each for depression, anxiety and stress. Each is answered 1–4, from "did not apply to me at all" to "applied to me very much, or most of the time". |
| **Other fields** | Age, gender, country, education, field of study, a short personality test (TIPI), the device used, answer times, and a fake-word check |
| **Access** | Public download. The notebook fetches the file from the source URL itself when it isn't on disk, so anyone can re-run the analysis from scratch. |

**Why this dataset fits Kalma**
- **Credible:** the DASS is a standard, widely validated questionnaire (Antony et al., 1998).
- **Large:** about 34,000 usable responses.
- **Close to Kalma's users:** 63% of respondents are from ASEAN countries, 73% are aged 13–24, and 74% took it on a phone.
- **In English:** no translated or mixed-language text to clean.

## 3. Cleaning: 39,775 → 34,270 responses

| Step | Remaining | Removed |
|---|---|---|
| All responses | 39,775 | |
| Passed the fake-word check (didn't claim to know made-up words) | 34,583 | 5,192 |
| Plausible age (13–80) | 34,573 | 10 |
| Not speeding (at least 1 second per item) | 34,401 | 172 |
| Not straight-lining (not the same answer to all 42 items) | **34,270** | 131 |

Scores use the official DASS method: each item is scored 0–3 and summed per scale, then mapped to the published severity bands (Normal → Extremely severe) from the DASS manual (Lovibond & Lovibond, 1995).

**Reliability after cleaning** (Cronbach's α; above 0.9 is excellent): depression **0.96**, anxiety **0.91**, stress **0.93** (Cronbach, 1951).

![Cleaning funnel](analysis/charts/01_cleaning_funnel.png)

## 4. Who responded

| | |
|---|---|
| ASEAN respondents | 21,540 (63%): mostly Malaysia (19,599), then Indonesia (805), the Philippines (649) and Singapore (265) |
| Aged 13–24 | 73% (median age 21) |
| Gender | 77% female, 21% male, 1% other |
| On a phone | 74% overall; 88% among ASEAN respondents |

![Who responded](analysis/charts/02_who_responded.png)

## 5. Findings

### 5.1 Many test-takers are struggling
About half scored **severe or extremely severe** on depression (50%) and anxiety (50%), and about a third on stress (35%).

| Scale | Normal | Mild | Moderate | Severe | Extremely severe |
|---|---|---|---|---|---|
| Depression | 22% | 10% | 18% | 17% | 33% |
| Anxiety | 24% | 7% | 18% | 16% | 35% |
| Stress | 30% | 13% | 22% | 22% | 14% |

![Severity distribution](analysis/charts/03_severity_distribution.png)

### 5.2 The younger, the harder
Every scale gets worse as age goes down. Severe-or-worse anxiety is **65% at ages 13–17**, compared with 26% at 35 and over.

| Age | Depression | Anxiety | Stress | People |
|---|---|---|---|---|
| 13–17 | 62% | 65% | 47% | 6,038 |
| 18–24 | 50% | 53% | 35% | 18,844 |
| 25–34 | 44% | 41% | 30% | 6,539 |
| 35+ | 39% | 26% | 25% | 2,849 |

![Severity by age](analysis/charts/04_severity_by_age.png)

### 5.3 ASEAN and the Philippines
ASEAN respondents report more anxiety than the rest of the world (53% vs 46% severe or worse). The Filipino respondents score highest of all groups, but they are only 649 people, so their confidence intervals are wide.

| Group | Depression | Anxiety | Stress | People |
|---|---|---|---|---|
| Rest of world | 54% | 46% | 37% | 12,269 |
| ASEAN (all) | 47% | 53% | 35% | 21,540 |
| Philippines | 58% | 63% | 40% | 649 |

![Region comparison](analysis/charts/05_region_comparison.png)

### 5.4 Field of study
Among university-educated respondents, arts, languages, humanities, law and business students score higher than psychology, health, science and engineering students. For example, severe-or-worse anxiety is 49% in arts and humanities, compared with 38% in psychology. Field of study is free text, grouped with keyword rules, so treat this as indicative.

![Field of study](analysis/charts/06_field_of_study.png)

### 5.5 Depression, anxiety and stress come together
The three scales correlate strongly (0.66–0.80), and all three go down as emotional stability goes up (−0.53 to −0.65). People rarely have just one kind of difficulty, which is why the AI part groups people by their *combination* of experiences rather than by one score.

![Correlation heatmap](analysis/charts/07_correlation_heatmap.png)

### 5.6 The most common experiences
Among young ASEAN respondents (13–24, n = 16,450), the experiences most often reported "a good part of the time" or more were:
- getting upset rather easily (64%)
- worrying about panicking and embarrassing oneself (59%)
- being so anxious they were relieved when it ended (58%)
- feeling sad and depressed (57%)

![Most common experiences](analysis/charts/08_most_common_experiences.png)

### 5.7 They are already on their phones
88% of ASEAN respondents and 81% of 18–24-year-olds took the test on a phone. That supports building the feature into a mobile app, and making sure it runs on the phone itself.

![Phone usage](analysis/charts/09_phone_usage.png)

### 5.8 The same picture in everyday patterns
The AI part groups people into four "experience patterns". Looked at by age, the same trend appears: 35% of 13–17-year-olds fall in the heaviest pattern (Overwhelmed), against 15% of people aged 35 and over.

![Patterns by age](analysis/charts/21_patterns_by_age.png)

### 5.9 Is it really region, or age? (group comparisons)
Groups can differ in more than one way. To check the results above, we compared groups **inside each of four age bands** (13–17, 18–24, 25–34, 35+), with only pandas `groupby`, `mean` and `corr`. Ages can still differ inside each band, and the results describe this survey sample. Details are in [`analysis/03_group_comparisons.ipynb`](analysis/03_group_comparisons.ipynb).

- **The ASEAN anxiety gap persisted after standardizing across the four age bands.** It is +6.4 percentage points in each of the three younger bands and +4.3 at 35+; the pooled age-standardized gap is +6.2. ASEAN respondents report *less* depression (−3.9 to −14.4 points by band; pooled −7.0).
- **Gender:** after standardizing across the four age bands, female respondents are 11.7 points higher on anxiety and 10.4 points higher on stress, but only 1.7 points higher on depression. The gap is biggest at ages 13–17.
- **Philippines:** among 18–24-year-olds, Filipino respondents report the most symptoms (anxiety 65% vs 54% in Malaysia), but there are only 366 of them.
- **Background:** where people grew up and family size make only small differences (1–5 points).

| Anxiety, severe or worse | Group A | Group B | Difference | Times the rate |
|---|---|---|---|---|
| Age 13–17 vs 35+ | 65% | 26% | +39 points | 2.5× |
| Female vs male | 53% | 39% | +13 points | 1.3× |
| ASEAN vs rest of world (all ages, not standardized) | 52% | 46% | +6 points | 1.1× |
| Philippines vs Malaysia (18–24) | 65% | 54% | +11 points | 1.2× |

![Region within age](analysis/charts/22_region_within_age.png)
![Gender within age](analysis/charts/23_gender_within_age.png)

## 6. From findings to a feature

| Finding | What it meant for Kalma |
|---|---|
| Difficulties come in combinations (5.5) | Group people by patterns of experiences, not one score → K-means clustering |
| A few experiences are very common (5.6) | A short set of tappable cards can capture most of the picture → feature selection |
| Users are young and on phones (4, 5.7) | The model must be tiny and run on the phone, without a server |
| Struggles are common, especially when young (5.1, 5.2, 5.8) | Show "you're not alone", compared with people the user's age |
| Some answers signal risk | Two safety items always open the Safety page through a rule, never the model |

Details are in [README_AI.md](README_AI.md).

## 7. Limitations

- **Self-selected sample.** People chose to take an online mental-health test, so they probably skew more distressed than the general population. The numbers describe this sample, not countries.
- **Uneven countries.** ASEAN respondents are mostly Malaysian, and the Philippines has only 649 people.
- **Self-report.** The DASS is a screening questionnaire, not a clinical diagnosis.
- **2017–2019 data.** It was collected before the COVID-19 pandemic.
- **Free-text fields.** Field of study is grouped with keyword rules and is missing for 29% of people.

## 8. How to run

### Reproduce the storyboard

1. Set up Jupyter using the commands below. From `analysis/`, run [`01_dass_eda.ipynb`](analysis/01_dass_eda.ipynb) and then [`03_group_comparisons.ipynb`](analysis/03_group_comparisons.ipynb). Notebook 01 downloads the DASS-42 data if needed.
2. Check [`insights.json`](analysis/outputs/insights.json) and charts 01, 02, 04, 07, and 08 for the cleaning, sample, age, correlation, and experience pages. Check [`group_comparisons.json`](analysis/outputs/group_comparisons.json) and chart 22 for the age-standardized regional comparison. If the results change, update the figures and interpretation in [`build_storyboard.py`](analysis/build_storyboard.py).
3. From the repository root, run `python -m pip install reportlab` and then `python analysis/build_storyboard.py`. Open [`docs/kalma-ds-storyboard.pdf`](docs/kalma-ds-storyboard.pdf) and check the regenerated pages.

### Set up Jupyter

From the `analysis/` folder:

```bash
uv venv --python 3.12 .venv
uv pip install --python .venv/bin/python pandas numpy matplotlib seaborn scikit-learn jupyter pyarrow
.venv/bin/jupyter lab        # open 01_dass_eda.ipynb and run all cells
```

The raw data is downloaded automatically into `analysis/data/` on first run.

| File | What it is |
|---|---|
| [`analysis/01_dass_eda.ipynb`](analysis/01_dass_eda.ipynb) | The full EDA: cleaning, scoring, all findings above |
| [`analysis/dass_utils.py`](analysis/dass_utils.py) | Download, cleaning and scoring code shared with the AI notebook |
| [`analysis/charts/`](analysis/charts/) | All charts as 300 dpi PNGs (01–09 are from this notebook) |
| [`analysis/outputs/insights.json`](analysis/outputs/insights.json) | The headline numbers, exported for the storyboard |
| [`analysis/outputs/dass_clean_scores.csv`](analysis/outputs/dass_clean_scores.csv) | Cleaned scale scores and demographics (no item-level answers) |

## References

Antony, M. M., Bieling, P. J., Cox, B. J., Enns, M. W., & Swinson, R. P. (1998). Psychometric properties of the 42-item and 21-item versions of the Depression Anxiety Stress Scales in clinical groups and a community sample. *Psychological Assessment, 10*(2), 176–181. https://doi.org/10.1037/1040-3590.10.2.176

Cronbach, L. J. (1951). Coefficient alpha and the internal structure of tests. *Psychometrika, 16*(3), 297–334. https://doi.org/10.1007/BF02310555

Gosling, S. D., Rentfrow, P. J., & Swann, W. B., Jr. (2003). A very brief measure of the Big-Five personality domains. *Journal of Research in Personality, 37*(6), 504–528. https://doi.org/10.1016/S0092-6566(03)00046-1

Hunter, J. D. (2007). Matplotlib: A 2D graphics environment. *Computing in Science & Engineering, 9*(3), 90–95. https://doi.org/10.1109/MCSE.2007.55

Lovibond, P. F., & Lovibond, S. H. (1995). The structure of negative emotional states: Comparison of the Depression Anxiety Stress Scales (DASS) with the Beck Depression and Anxiety Inventories. *Behaviour Research and Therapy, 33*(3), 335–343. https://doi.org/10.1016/0005-7967(94)00075-U

Lovibond, S. H., & Lovibond, P. F. (1995). *Manual for the Depression Anxiety Stress Scales* (2nd ed.). Psychology Foundation of Australia.

McKinney, W. (2010). Data structures for statistical computing in Python. In *Proceedings of the 9th Python in Science Conference* (pp. 56–61). https://doi.org/10.25080/Majora-92bf1922-00a

Open Source Psychometrics Project. (2019). *Answers to the Depression Anxiety Stress Scales* [Data set]. https://openpsychometrics.org/_rawdata/
