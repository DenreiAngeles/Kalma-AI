# Kalma-AI: analysis

Full write-up: [README.md](../README.md). The exploratory data analysis of the DASS-42 data is in our Data Science repository, [Kalma-DS](https://github.com/DenreiAngeles/Kalma-DS).

| File | What it is |
|---|---|
| `02_patterns_model.ipynb` | K-means experience patterns, card selection, classifier comparison, export for the app |
| `04_mood_trends.ipynb` | Mood trend early-warning: personal Markov chain + CUSUM change-point detection on StudentLife check-ins, export for the app |
| `dass_utils.py` | Loading, cleaning and scoring of the DASS-42 data (same code as in Kalma-DS) |
| `mood_utils.py` | StudentLife PAM / PHQ-9 loading and the PAM → Kalma mood mapping |
| `charts/` | Charts as 300 dpi PNGs: 10–21 patterns model, 28–33 mood trends |
| `outputs/kalma_patterns_model.json` | The model the app uses (cards, weights, threshold, suggestions) |
| `outputs/kalma_patterns_parity_cases.json` | Test cases so the Dart code can be checked against Python |
| `outputs/kalma_mood_trend_model.json` | The mood trend model the app uses (state map, load, Markov prior, CUSUM settings) |
| `outputs/kalma_mood_trend_parity_cases.json` | Parity cases for the Dart mood trend model |

## Run it
```bash
uv venv --python 3.12 .venv
uv pip install --python .venv/bin/python pandas numpy matplotlib seaborn scikit-learn scipy jupyter pyarrow pyreadr
.venv/bin/jupyter lab
```
Run `02`, then `04`. The raw data is downloaded automatically if `data/dass_raw.csv` is missing.

**Source:** Open Source Psychometrics Project (2019), DASS-42 responses (https://openpsychometrics.org/_rawdata/). Questionnaire: Lovibond & Lovibond (1995).

**Mood trends source:** StudentLife (Wang et al., 2014), RData copy by D. Fryer on Zenodo (https://doi.org/10.5281/zenodo.3529253, CC BY 4.0). `data/studentlife_pam.csv` and `data/studentlife_phq9.csv` are extracts of its `EMA/PAM` and `survey/PHQ-9` tables.
