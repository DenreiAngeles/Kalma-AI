# Kalma — data analysis (Data Science + AI project)

Full write-ups: [README_DS.md](../README_DS.md) (Data Science) and [README_AI.md](../README_AI.md) (AI).

| File | Course | What it is |
|---|---|---|
| `01_dass_eda.ipynb` | Fundamentals of Data Science | EDA on the DASS-42 dataset |
| `02_patterns_model.ipynb` | Artificial Intelligence | K-means experience patterns, card selection, classifier comparison, export for the app |
| `03_group_comparisons.ipynb` | Fundamentals of Data Science | Group comparisons inside each age group: region, gender, ASEAN countries, background, correlations (charts 22–27) |
| `outputs/group_comparisons.json` | DS | Numbers from notebook 03 |
| `dass_utils.py` | both | Shared loading, cleaning and scoring |
| `charts/` | both | Storyboard-ready charts (PNG, 300 dpi); 01–09 EDA, 10–21 AI |
| `outputs/insights.json` | DS | Headline EDA numbers |
| `outputs/dass_clean_scores.csv` | DS | Cleaned, scored data (no item-level answers) |
| `outputs/kalma_patterns_model.json` | AI | The model the app uses (cards, weights, threshold, suggestions) |
| `outputs/kalma_patterns_parity_cases.json` | AI | Test cases so the Dart code can be checked against Python |

## Run it
```bash
uv venv --python 3.12 .venv
uv pip install --python .venv/bin/python pandas numpy matplotlib seaborn scikit-learn jupyter pyarrow
.venv/bin/jupyter lab
```
Run `01`, then `02` and `03`. The raw data is downloaded automatically if `data/dass_raw.csv` is missing.

**Source:** Open Source Psychometrics Project (2019), DASS-42 responses (https://openpsychometrics.org/_rawdata/). Questionnaire: Lovibond & Lovibond (1995).
