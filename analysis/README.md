# Kalma — data analysis (Data Science + AI project)

Full write-ups: [README_DS.md](../README_DS.md) (Data Science) and [README_AI.md](../README_AI.md) (AI).

| File | Course | What it is |
|---|---|---|
| `01_dass_eda.ipynb` | Fundamentals of Data Science | EDA on the DASS-42 dataset |
| `02_patterns_model.ipynb` | Artificial Intelligence | K-means experience patterns, card selection, classifier comparison, export for the app |
| `03_group_comparisons.ipynb` | Fundamentals of Data Science | Group comparisons inside each age group: region, gender, ASEAN countries, background, correlations (charts 22–27) |
| `outputs/group_comparisons.json` | DS | Numbers from notebook 03 |
| `04_mood_trends.ipynb` | Artificial Intelligence | Mood trend early-warning: personal Markov chain + CUSUM change-point detection on StudentLife check-ins, export for the app |
| `dass_utils.py` | both | Shared loading, cleaning and scoring |
| `mood_utils.py` | AI | StudentLife PAM / PHQ-9 loading and the PAM → Kalma mood mapping |
| `charts/` | both | Storyboard-ready charts (PNG, 300 dpi); 01–09 EDA, 10–21 AI (patterns), 22–27 DS (group comparisons), 28–33 AI (mood trends) |
| `outputs/insights.json` | DS | Headline EDA numbers |
| `outputs/dass_clean_scores.csv` | DS | Cleaned, scored data (no item-level answers) |
| `outputs/kalma_patterns_model.json` | AI | The model the app uses (cards, weights, threshold, suggestions) |
| `outputs/kalma_patterns_parity_cases.json` | AI | Test cases so the Dart code can be checked against Python |
| `outputs/kalma_mood_trend_model.json` | AI | The mood trend model the app uses (state map, load, Markov prior, CUSUM settings) |
| `outputs/kalma_mood_trend_parity_cases.json` | AI | Parity cases for the Dart mood trend model |

## Run it
```bash
uv venv --python 3.12 .venv
uv pip install --python .venv/bin/python pandas numpy matplotlib seaborn scikit-learn jupyter pyarrow pyreadr
.venv/bin/jupyter lab
```
Run `01`, then `02` and `03`, and `04` for mood trends. The raw data is downloaded automatically if `data/dass_raw.csv` is missing.

**Source:** Open Source Psychometrics Project (2019), DASS-42 responses (https://openpsychometrics.org/_rawdata/). Questionnaire: Lovibond & Lovibond (1995).

**Mood trends source:** StudentLife (Wang et al., 2014), RData copy by D. Fryer on Zenodo (https://doi.org/10.5281/zenodo.3529253, CC BY 4.0). `data/studentlife_pam.csv` and `data/studentlife_phq9.csv` are extracts of its `EMA/PAM` and `survey/PHQ-9` tables.
