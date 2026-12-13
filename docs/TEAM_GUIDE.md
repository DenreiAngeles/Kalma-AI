# Kalma × DASS-42: team guide (internal)

> **For the team, not for submission.** The Data Science and AI work now live in two repositories: [Kalma-DS](https://github.com/DenreiAngeles/Kalma-DS) (Data Science) and this one, Kalma-AI (AI). The README for the professor is [README.md](../README.md). The Data Science notebooks, charts and storyboard moved to Kalma-DS, so some DS rows below describe files that are no longer here. This guide keeps our internal notes: Q&A prep, setup quirks and what's left.

**Repo:** our fork, `DenreiAngeles/Kalma-AI` (renamed from `Kalma-DS-AI`) (the juniors' repo is the `upstream` remote; we don't push there).
**Branch:** `feature/kalma-dass-eda`, built on the juniors' `develop` branch. The fork's `main` is only the juniors' showcase README, with unrelated history, so **make `feature/kalma-dass-eda` the default branch before submitting** (Settings → General → Default branch).

---

## The project in 30 seconds

1. **Data Science.** We explored **34,270 real responses** to the DASS-42, a standard depression, anxiety and stress questionnaire. 63% of respondents are from ASEAN countries and 73% are aged 13–24. Among young ASEAN respondents, about half scored severe or worse on depression or anxiety.
2. **AI.** K-means clustering found **4 common "experience patterns"**: *Mostly okay*, *Stressed & on edge*, *Feeling low* and *Overwhelmed*. A Logistic Regression model then learned to recognise a person's pattern from just **10 tappable cards** instead of all 42 questions. It's right about **80%** of the time on people it never saw.
3. **In the app.** Kalma's daily mood check-in now has optional weekly cards. Kalma tells the person which pattern their week fits and **why** (the cards that pointed to it). It shows how many people in the data, or people their age, share it (*"You're not alone. About 1 in 4…"*), which other experiences are common in that pattern, and which Kalma tools might help. Mood History charts the pattern over time. The model runs **on the phone**: 44 numbers in a ~10 KB file. **Gemini never scores anything**; it only receives the pattern label for wording.

> **Not a diagnosis.** Everywhere in the app and the presentation, patterns are described as common combinations of experiences, not conditions.

---

## Where everything is

| Path | What it is |
|---|---|
| `analysis/01_dass_eda.ipynb` | **DS (now in Kalma-DS):** cleaning + exploratory data analysis |
| `analysis/02_patterns_model.ipynb` | **AI:** clustering, card selection, model comparison, export |
| `analysis/dass_utils.py` | Shared cleaning and scoring code used by both notebooks |
| `analysis/charts/` | 21 storyboard-ready charts (PNG, 300 dpi). 01–09 = DS, 10–21 = AI |
| `analysis/outputs/insights.json` | **DS (now in Kalma-DS):** headline EDA numbers |
| `analysis/outputs/kalma_patterns_model.json` | The trained model the app uses |
| `assets/models/kalma_patterns_model.json` | Same model, bundled into the app |
| `lib/services/pattern_model.dart` | The model in Dart (pure maths, no Firebase) |
| `lib/services/pattern_service.dart` | Loads the model, maps patterns to Kalma tools, builds the Gemini context |
| `lib/widgets/pattern_result_sheet.dart` | The result screen after a check-in |
| `lib/pages/mood_checkin_page.dart` | Check-in page, now with the cards section and safety rule |
| `lib/pages/mood_history_page.dart` | History page, now with "Your weekly patterns" and the trend |
| `test/pattern_model_test.dart` | Checks the Dart model gives the same answers as Python |

---

## Part 1: Data Science (EDA)

### The dataset
- **DASS-42** (Depression Anxiety Stress Scales, Lovibond & Lovibond 1995). It's a widely used, validated questionnaire with 42 items: 14 each for depression, anxiety and stress.
- **Source:** Open Source Psychometrics Project, responses collected 2017–2019 ([openpsychometrics.org/_rawdata](https://openpsychometrics.org/_rawdata/)).
- **Why this one:** it's credible, it's big, it's heavily ASEAN (mostly Malaysia, plus 649 Filipinos), it's mostly young people, and 74% answered on a phone. Those are exactly Kalma's users.

### Cleaning: 39,775 responses down to 34,270
We dropped people who:
1. Claimed to know fake words (a built-in honesty check).
2. Gave an implausible age.
3. Answered faster than 1 second per question.
4. Gave the same answer to every question.

Reliability after cleaning is very high: Cronbach's α is 0.96 for depression, 0.91 for anxiety and 0.93 for stress.

### Key findings
| Finding | Number |
|---|---|
| Severe or worse, everyone | Depression 50% · Anxiety 50% · Stress 35% |
| Severe or worse, **young ASEAN (13–24)** | Depression 50% · Anxiety 56% · Stress 36% |
| Severe or worse, **Philippines** | Depression 58% · Anxiety 63% · Stress 40% |
| Younger is worse | Anxiety severe+: **65%** at age 13–17 vs 26% at 35+ |
| Field of study | Arts, law and business students score higher than engineering and IT |
| The three scales move together | Correlations 0.66–0.80 |
| Most common experiences, young ASEAN | Getting upset easily **64%** · worried about panicking **59%** · so anxious they were relieved when it ended **58%** · sad and depressed **57%** |

**Caveat to say out loud:** these are people who chose to take an online mental-health test, so they likely skew more distressed than the general population. The numbers describe *this sample*, not whole countries.

Charts: `01_cleaning_funnel` to `09_phone_usage`.

---

## Part 2: AI (the experience-patterns model)

Everything uses **existing, standard algorithms**, as the professor asked.

| Step | Technique | Type of AI |
|---|---|---|
| 1. Find the patterns | K-means clustering | Unsupervised learning |
| 2. Pick which 10 cards to show | Greedy forward feature selection | Feature selection |
| 3. Recognise the pattern from taps | Logistic Regression (compared against 4 others) | Supervised learning |
| 4. Safety, suggestions, trend | IF–THEN rules | Rule-based reasoning |
| 5. Friendly wording | Gemini (already in Kalma) | Generative AI, **wording only** |

### Step 1: Why 4 patterns, not 5
We first built it with 5. Then we tested **stability**: we re-ran K-means on resampled groups of people and checked whether the same patterns came back.
- **k = 5:** the middle pattern changed depending on who was sampled. In the worst case, about a third of people switched groups (stability score 0.54).
- **k = 4:** the same patterns came back every time. In the worst case, 99% of people kept their pattern (stability score 0.97).

So we switched to 4. That's a good story for the judges: *we tested it, found a weakness, and fixed it.* Chart: `10_choosing_k`.

| Pattern | Share | What stands out |
|---|---|---|
| Mostly okay | 34% | Few experiences of any kind |
| Stressed & on edge | 22% | Stress and anxiety high, mood less affected |
| Feeling low | 19% | Sadness, worthlessness, nothing to look forward to |
| Overwhelmed | 25% | High on everything |

The patterns match the official DASS scoring: 98% of *Feeling low* are severe on depression, but only 25% are severe on stress. Charts: `11_pattern_profiles`, `12_pattern_validation`.

### Step 2: The 10 cards
Greedy selection picked the cards that work best **together**:

*Felt sad and down · Close to panic · Nothing to look forward to · Got upset easily · Felt shaky · Hard to relax · Felt hopeless about the future · Felt worthless · Over-reacted to things · Worried I'd mess up new things*

Adding more cards beyond 10 barely helps. Chart: `13_card_selection`.

There are also 2 **safety cards**: *"Felt life wasn't worth it"* and *"Felt life was meaningless"*. They are **not** used by the model. They trigger a rule instead (see Step 4).

### Step 3: Model comparison, tested on 6,854 people the model never saw
| Model | Accuracy | Size on the phone |
|---|---|---|
| Nearest-pattern baseline | 79.2% | 40 numbers |
| Naive Bayes | 79.6% | 44 numbers |
| Decision Tree | 75.4% | 381 numbers |
| **Logistic Regression (chosen)** | **79.8%** | **44 numbers** |
| Random Forest | 79.4% | ~975,000 numbers |

**Honest finding:** every model scores about the same. The limit is how much 10 cards can tell you, not the algorithm. We picked Logistic Regression because it is tiny, easy to explain, and gives a **probability for each pattern**, which we need for Step 3b. Charts: `14` to `17`.

**3b. Confidence.** If the model is less than 65% sure, Kalma says *"Somewhere between X and Y"* instead of guessing. When it is confident (79% of check-ins), it's right **87%** of the time. Chart: `18_confidence_threshold`.

### Step 4: Rules
- **Safety:** if a safety card is tapped, Kalma goes straight to the Safety page (hotlines and trusted people). The model doesn't run, and which card was tapped is not saved.
- **Suggestions:** each pattern maps to Kalma tools. For example, *Stressed & on edge* gets breathing and grounding; *Overwhelmed* gets Linawin, Silent Mode and Kasama.
- **Extra support:** a gentle *"Need someone now?"* link appears for *Overwhelmed* or when *"Felt hopeless about the future"* is tapped.
- **Trend:** Kalma compares the last few pattern check-ins with the ones before. The result is *getting lighter*, *about the same* or *getting heavier*.

### Step 5: "You're not alone"
Among all respondents: Mostly okay ≈ **1 in 3**, Stressed & on edge ≈ **1 in 5**, Feeling low ≈ **1 in 5**, Overwhelmed ≈ **1 in 4**. If the user picks an age group (asked once, kept on the phone), the app uses that group's numbers instead, e.g. Overwhelmed is 1 in 3 at 13–17 but 1 in 7 at 35+. Charts: `19_not_alone`, `20_also_common`, `21_patterns_by_age`.

We changed this from "young people in ASEAN" because it felt exclusive, and because it overclaimed: these are online test-takers, not a national sample.

---

## Part 3: The feature in the app

**User flow**
1. Home, then **Check in**: pick a mood and its strength (unchanged).
2. New optional section: *"This past week, did any of these happen often?"* Tap any cards, or *None of these*. If they skip it, nothing is guessed.
3. Save:
   - **Safety card tapped:** goes to the Safety page.
   - **Otherwise:** the first time, a one-time age-group question. Then a **result sheet** shows the pattern, *Why this pattern*, *"You're not alone. About 1 in N…"* with common experiences, matched tools (tap to open), and a "not a diagnosis" note.
4. **Mood history** shows *Your weekly patterns*: the trend plus a chart of the last 12 pattern check-ins.
5. **Gemini** gets only the pattern label and trend, never the cards or any score.
   - The orb's home greeting always gets it.
   - The chat gets it **only if the user turned on Memory** in Profile.

**What's saved in Firestore** (`users/{uid}/moods`): the pattern, confidence, heaviness, model version, and the second-best pattern when Kalma isn't sure. The tapped cards are **not saved**. That's deliberate: less sensitive data under the Data Privacy Act (RA 10173).

---

## Questions we should be ready for

- **"With fixed choices, isn't it just a lookup table? Where's the prediction?"** Each person's pattern is defined by all 42 answers. The app only sees 10, so the model predicts a hidden answer from partial information. We tested this directly: a memorised lookup table scores almost the same overall, because we have lots of data. On rare tap combinations, though, the table gets 51% and the model gets 67%. The best *any* method can do from these 10 cards is 83%, because people with identical taps really are in different patterns. That's why the model outputs probabilities and says "somewhere between".
- **"Why not a fancier model?"** We tried Random Forest, which is about a million numbers. It got the same score. Accuracy is capped by the cards, not the algorithm.
- **"Does Gemini decide anything?"** No. The pattern comes from our model and rules on the phone. Gemini only phrases messages.
- **"Are these real types of people?"** Not exactly. Feelings sit on a spectrum (silhouette scores are low, and the scales correlate 0.66–0.80). The patterns are a useful, stable summary, not diagnoses.

---

## How to run things

**Notebooks** (from `analysis/`; the raw data downloads automatically):
```bash
uv venv --python 3.12 .venv
uv pip install --python .venv/bin/python pandas numpy matplotlib seaborn scikit-learn jupyter pyarrow
.venv/bin/jupyter lab        # run 01, then 02
```

**App tests** (from the repo root):
```bash
flutter test     # 10 tests, including 52 Dart-vs-Python parity cases
```

**Running on the iOS simulator** needs two local fixes that are **not committed**, because the juniors' project doesn't build on iOS / Xcode 27 as-is:
1. In `pubspec.yaml`, under `flutter:`, add `config:` with `enable-swift-package-manager: false`. This works around a Firebase vs Google Sign-In package conflict.
2. In `ios/Podfile`, set `platform :ios, '15.0'`. In `post_install`, also set every pod's `IPHONEOS_DEPLOYMENT_TARGET` to `15.0`.

---

## Status

**Done**
- EDA and AI notebooks, charts 01–21.
- Flutter feature: cards, safety rule, result sheet (*Why this pattern*, *You're not alone*, common experiences, tools), one-time age group, history trend and journey chart, Gemini context, 10 tests.
- Firestore rules for `users/{uid}/moods` updated to allow and validate the pattern fields. Saving was verified end to end on the iOS simulator.
- The simulator's App Check debug token is registered (`A4F923B6-4C37-47FC-83FC-FA379F3C22FC`). A new simulator or a reinstall prints a new token in the log, and that one needs adding too.
- README.md in each repository for the professor (Kalma-DS and Kalma-AI).

**To tell the juniors**
- We changed the moods rule in their Firestore, and why: it allows the five pattern fields.
- The two iOS build fixes above.
- Small existing bug: `sandali_page.dart:253` resets the orb inside `dispose()`, which triggers a debug-mode warning.
- Existing gap: deleting an account doesn't delete the user's subcollections (moods, journal, contacts).

**Still to do**
- [ ] Ask the prof whether a downloadable public dataset is fine, since they said "ideally an API". The notebook downloads the data from the source URL automatically.
- [ ] **Storyboard (DS):** ASEAN Data Science Explorers-style landscape PDF, ≤ 15 pages including the cover (references excluded), ≤ 20 MB.
- [ ] **Two videos, 8–10 minutes each:** one DS, one AI. One presenter is fine.
- [ ] Before submitting: make `feature/kalma-dass-eda` the fork's default branch, and add the prof as a collaborator (the fork is private).
