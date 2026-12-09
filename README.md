# Kalma: Data Science + AI Final Projects

This repository is a **fork of [Kalma](https://github.com/JaredAningalan/Kalma)**, a Flutter + Firebase mobile companion for emotional wellness support, built by a 3rd-year team at Batangas State University, The National Engineering University, Alangilan Campus.

On top of their app, we analysed 34,270 responses to the DASS-42 questionnaire. We then used that data to add an on-device AI feature: Kalma's check-in now recognises which of four experience patterns a person's week fits, explains why, tells them they're not alone, and suggests matching tools.

| Course | Document | In short |
|---|---|---|
| **Fundamentals of Data Science** | [**README_DS.md**](README_DS.md) | Dataset, cleaning, exploratory findings, limitations |
| **Artificial Intelligence** | [**README_AI.md**](README_AI.md) | Algorithms (K-means, logistic regression, leave-one-out explanation, rules), results, integration into the app, tests |

<p align="center">
  <img src="docs/screenshots/ds_ai_result_feeling_low.png" width="260" alt="Kalma pattern result screen">
</p>

## Where things are

| Path | What it is |
|---|---|
| [`analysis/`](analysis/) | Python notebooks, charts and exported model (DS + AI) |
| [`assets/models/`](assets/models/) | The model file the app loads |
| [`lib/services/pattern_model.dart`](lib/services/pattern_model.dart), [`lib/services/pattern_service.dart`](lib/services/pattern_service.dart) | The feature's logic in the app |
| [`lib/widgets/pattern_result_sheet.dart`](lib/widgets/pattern_result_sheet.dart), [`lib/widgets/age_group_sheet.dart`](lib/widgets/age_group_sheet.dart) | The feature's screens |
| [`test/pattern_model_test.dart`](test/pattern_model_test.dart) | Tests that check the app's model against Python |
| [`docs/`](docs/) | Screenshots and our internal team guide |

Everything else is the original Kalma app. Its full description, features and setup instructions are in the [original repository's README](https://github.com/JaredAningalan/Kalma#readme).

## Credits

- **Kalma app:** the original Kalma team. See [their README](https://github.com/JaredAningalan/Kalma#readme) for members and acknowledgements.
- **Data Science + AI projects:** Denrei Samuel M. Angeles · Eon Maxell P. Busque · Janison Giane A. Bustos · Hubert Ross O. San Gil
- **Data:** Open Source Psychometrics Project (2019), DASS-42 responses. Questionnaire by Lovibond & Lovibond (1995).
