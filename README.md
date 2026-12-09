# Kalma: Data Science + AI Final Projects

This repository is a **fork of [Kalma](https://github.com/JaredAningalan/Kalma)**, a Flutter + Firebase mobile companion for emotional wellness support built by the 3rd-year team we coordinated with throughout this project.

On top of their app, we analysed 34,270 responses to the DASS-42 questionnaire. We then used that data to add an on-device AI feature: Kalma's check-in now recognises which of four experience patterns a person's week fits, explains why, tells them they're not alone, and suggests matching tools.

A second AI feature, **mood trend early-warning**, looks at the *sequence* of a person's daily check-ins instead of a single one. Trained on the StudentLife daily mood data, it shows what usually comes next for that person and gently notices when the last stretch has felt heavier than their own usual.

| Course | Document | In short |
|---|---|---|
| **Fundamentals of Data Science** | [**README_DS.md**](README_DS.md) · [Storyboard PDF](docs/kalma-ds-storyboard.pdf) | Dataset, cleaning, exploratory findings, limitations |
| **Artificial Intelligence** | [**README_AI.md**](README_AI.md) · [Test results](README_AI.md#5-testing) | Experience patterns, mood trends, app integration, and verification |

## The features

### 1. Experience patterns (DASS-42)

After a check-in, Kalma shows which of four experience patterns the person's week fits, the answers that shaped it, and matching tools. Details: [README_AI.md §1–7](README_AI.md).

<p align="center">
  <img src="docs/screenshots/ds_ai_result_feeling_low.png" width="260" alt="Kalma pattern result screen">
</p>

### 2. Mood trend early-warning (new)

A **Your mood lately** section on the Mood History page, built from the mood, strength and time that every check-in already saves. **No new data is collected** and everything runs on the phone.

- **"What usually comes next for you"**: a personal **Markov chain** blended with a population prior. It shows how this person's next check-in has tended to go after a day like today: a good day, okay or tired, or a heavier day. It's worded as a pattern, not a forecast.
- **"Things have felt heavier than usual lately"**: **CUSUM change-point detection** against the person's own moving baseline. When it fires, the card names the check-ins that weighed on it most and offers a breathing break, the journal, Kasama and a link to Safety.
- **One check-in per day:** the latest check-in of each day is used, so several on one bad afternoon count once. The section appears after 7 days with a check-in, and an old alert is hidden after a break.
- **Results:** on held-out students, CUSUM caught 87.5% of simulated downturns within 15 check-ins at under 1 false alarm per 30 check-ins, against 75.8% for a rolling mean and 40.0% for the app's existing 3-vs-3 trend rule. The Dart code matches the Python notebook on all 65 parity cases.

<p align="center">
  <img src="docs/screenshots/ai_mood_trend_rough_patch.png" width="260" alt="Mood trend card noticing a rough patch, with suggested tools">
  &nbsp;&nbsp;
  <img src="docs/screenshots/ai_mood_trend_after_rough_patch.png" width="260" alt="What usually comes next for you: outlook bars after a heavier day">
</p>
<p align="center"><sub>Left: a rough patch noticed, with the check-ins behind it and tools that might help. Right: what usually comes next for this person after a heavier day.</sub></p>

Method, evaluation and limitations: [README_AI.md §8](README_AI.md#8-mood-trend-early-warning). Notebook: [`analysis/04_mood_trends.ipynb`](analysis/04_mood_trends.ipynb).

## Where things are

| Path | What it is |
|---|---|
| [`analysis/`](analysis/) | Python notebooks, charts and exported models (DS + AI) |
| [`assets/models/`](assets/models/) | The model files the app loads |
| [`lib/services/pattern_model.dart`](lib/services/pattern_model.dart), [`lib/services/pattern_service.dart`](lib/services/pattern_service.dart) | The feature's logic in the app |
| [`lib/widgets/pattern_result_sheet.dart`](lib/widgets/pattern_result_sheet.dart), [`lib/widgets/age_group_sheet.dart`](lib/widgets/age_group_sheet.dart) | The feature's screens |
| [`test/pattern_model_test.dart`](test/pattern_model_test.dart) | Tests that check the app's model against Python |
| [`lib/services/mood_trend_model.dart`](lib/services/mood_trend_model.dart), [`lib/services/mood_trend_service.dart`](lib/services/mood_trend_service.dart) | Mood trend early-warning logic (Markov chain, CUSUM, one check-in per day) |
| [`lib/widgets/mood_trend_card.dart`](lib/widgets/mood_trend_card.dart) | The *Your mood lately* card on Mood History |
| [`test/mood_trend_model_test.dart`](test/mood_trend_model_test.dart) | Mood trend parity tests against Python, plus edge cases |
| [`docs/`](docs/) | Screenshots and our internal team guide |

Everything else is the original Kalma app. Its full description, features and setup instructions are in the [original repository's README](https://github.com/JaredAningalan/Kalma#readme).

## Credits

- **Kalma app:** the original Kalma team. See [their README](https://github.com/JaredAningalan/Kalma#readme) for members and acknowledgements.
- **Data Science + AI projects:** Denrei Samuel M. Angeles · Eon Maxell P. Busque · Janison Giane A. Bustos · Hubert Ross O. San Gil
- **Data:** Open Source Psychometrics Project (2019), DASS-42 responses. Questionnaire by Lovibond & Lovibond (1995). Mood trends: StudentLife (Wang et al., 2014), RData copy by Fryer (2019) on Zenodo, CC BY 4.0.
