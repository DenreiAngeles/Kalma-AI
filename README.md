# Kalma-AI: Experience Patterns and Mood Trends, On-Device AI Features for Kalma

**Course:** Artificial Intelligence
**Team:** Denrei Samuel M. Angeles · Eon Maxell P. Busque · Janison Giane A. Bustos · Hubert Ross O. San Gil
**Repository:** fork of [JaredAningalan/Kalma](https://github.com/JaredAningalan/Kalma), a Flutter + Firebase mobile companion for emotional wellness support built by the 3rd-year team we coordinated with throughout this project
**Builds on:** the exploratory analysis of 34,270 DASS-42 responses in our Data Science repository, [Kalma-DS](https://github.com/DenreiAngeles/Kalma-DS)
**Presentation:** [Watch the AI presentation](https://drive.google.com/file/d/1GujsyH9W3wLlXpcSPfnjxDqLXwl1rgok/view)

> **Note:** This is not a diagnosis. Patterns describe common combinations of experiences, and the app never labels anyone with a condition.

<p align="center">
  <img src="docs/screenshots/ds_ai_result_feeling_low.png" width="240" alt="Result: Feeling low">
  &nbsp;
  <img src="docs/screenshots/ds_ai_result_between.png" width="240" alt="Result: somewhere between two patterns">
  &nbsp;
  <img src="docs/screenshots/ds_ai_result_okay_dark.png" width="240" alt="Result: Mostly okay, dark mode">
</p>

---

## 1. What the feature does

Kalma's daily mood check-in asks for one mood and its strength, which says little about the person's week. We added an optional step: *"This past week, did any of these happen often?"*, with **10 tappable cards** (e.g. *Hard to relax*, *Felt worthless*) plus 2 safety cards.

From the taps, Kalma:
1. **recognises which of 4 experience patterns** the week fits: *Mostly okay*, *Stressed & on edge*, *Feeling low* or *Overwhelmed*. It says *"Somewhere between X and Y"* when unsure;
2. **explains why**, naming the cards that pointed to that pattern and how closely the answers fit;
3. shows **"You're not alone"**: how many people in the data, or people the user's age, had a similar week, and which other experiences are common in that pattern;
4. suggests **matched Kalma tools** (breathing, grounding, journaling, Kasama, Linawin, Silent Mode);
5. tracks the **pattern over time** in Mood History (*getting lighter / about the same / getting heavier*);
6. sends any **safety card** straight to the Safety page, without running the model.

Everything runs **on the phone**, from a ~10 KB model file. Gemini, which Kalma already uses for chat, **never scores anything**. It only receives the pattern label for wording.

## 2. Algorithms used

All are established algorithms from scikit-learn (Pedregosa et al., 2011). Nothing is invented.

| Step | Algorithm | Type of AI | Where |
|---|---|---|---|
| 1. Discover the patterns | **K-means clustering** (Lloyd, 1982; k-means++ start, Arthur & Vassilvitskii, 2007) | Unsupervised learning | Notebook |
| 2. Check the patterns are stable | Bootstrap resampling + **Adjusted Rand Index** (Hubert & Arabie, 1985) | Model validation | Notebook |
| 3. Choose the 10 cards | **Greedy forward feature selection** (Guyon & Elisseeff, 2003) | Feature selection | Notebook |
| 4. Recognise a pattern from taps | **Multinomial logistic regression**, chosen over Naive Bayes, Decision Tree, Random Forest (Breiman, 2001) and a nearest-pattern baseline | Supervised learning | Notebook → phone |
| 5. Explain one result | **Leave-one-out** feature contribution (Robnik-Šikonja & Kononenko, 2008) | Explainable AI | Phone |
| 6. Safety, suggestions, trend | **IF–THEN rules** | Rule-based reasoning | Phone |
| 7. Friendly wording only | Gemini (already in Kalma) | Generative AI | Phone → Google |
| 8. What usually comes next for you | **Markov chain** with a population prior (Dirichlet smoothing) | Probabilistic model | Notebook → phone (§8) |
| 9. Notice a rough patch early | **CUSUM change-point detection** (Page, 1954) on a personal **EWMA** baseline (Roberts, 1959) | Sequential anomaly detection | Notebook → phone (§8) |

## 3. How it was built, with results

All of the steps below are in [`analysis/02_patterns_model.ipynb`](analysis/02_patterns_model.ipynb).

### 3.1 Preparing the data
- **Data:** 34,270 cleaned responses (the cleaning is described in the [Kalma-DS repository](https://github.com/DenreiAngeles/Kalma-DS); `analysis/dass_utils.py` here is the same cleaning code).
- **Inputs:** each of the 42 items becomes **1 if it applied "a good part of the time" or more** (answer 3–4), otherwise 0. That matches a card, which you either tap or don't.
- **Clustering and classifier inputs:** K-means uses all 42 binary items to define the survey-based patterns. DASS items 21 and 38 are excluded from the candidate cards for the phone classifier. In the app, a separate safety rule handles those two cards.
- **Held-out test set:** 20% of people (6,854) are kept aside from the start, and nothing in training sees them.

### 3.2 Discovering patterns with K-means, and why k = 4
We first tried **k = 5**, then tested **stability**: refit K-means on 8 bootstrap resamples and compared the groupings with the Adjusted Rand Index (ARI; 1 = identical).

| k | Worst-case ARI | Verdict |
|---|---|---|
| 4 | **0.966**: 98.6% of people keep the same pattern | Stable |
| 5 | 0.535: the middle pattern changed with the sample | Unstable, dropped |
| 6 | 0.903 | Fairly stable, but harder to tell apart |
| 7 / 8 | 0.672 / 0.777 | Unstable |

The four patterns are named automatically from their profiles: lowest overall → *Mostly okay*; highest → *Overwhelmed*; most depression relative to stress → *Feeling low*; the remaining one → *Stressed & on edge*.

| Pattern | Share of respondents | What stands out |
|---|---|---|
| Mostly okay | 34% | Few experiences of any kind |
| Stressed & on edge | 22% | Stress and anxiety high, mood less affected |
| Feeling low | 19% | Sadness, worthlessness, nothing to look forward to |
| Overwhelmed | 25% | High on everything |

**Validation:** the patterns line up with official DASS scoring. For example, 98% of *Feeling low* score severe on depression, but only 25% on stress.

**Caveat:** silhouette scores are low (Rousseeuw, 1987). Feelings sit on a spectrum, so the patterns are a stable, useful summary, not natural categories.

<p>
  <img src="analysis/charts/10_choosing_k.png" width="49%" alt="Choosing k">
  <img src="analysis/charts/11_pattern_profiles.png" width="49%" alt="Pattern profiles">
</p>

### 3.3 Choosing 10 cards
Greedy forward selection adds, one at a time, the item that most improves cross-validated accuracy. **10 cards reach 81%**, and each card after that adds about 1 point. Ten fits on one screen.

> Felt sad and down · Close to panic · Nothing to look forward to · Got upset easily · Felt shaky · Hard to relax · Felt hopeless about the future · Felt worthless · Over-reacted to things · Worried I'd mess up new things

<img src="analysis/charts/13_card_selection.png" width="70%" alt="Card selection curve">

### 3.4 Choosing the classifier
Tested on the **6,854 held-out people**:

| Model | Accuracy | Numbers stored on the phone |
|---|---|---|
| Nearest-pattern baseline | 79.2% | 40 |
| Naive Bayes | 79.6% | 44 |
| Decision Tree | 75.4% | 381 |
| **Logistic Regression (chosen)** | **79.8%** (macro F1 0.78) | **44** |
| Random Forest | 79.4% | ~975,000 |

**Finding:** all models score about the same, so what limits accuracy is how much 10 cards can say, not the algorithm. Logistic regression was chosen because it is the smallest accurate model, it is easy to explain (one weight per card per pattern), and it outputs a **probability for each pattern**. The app needs those probabilities for the confidence rule and the explanation.

<p>
  <img src="analysis/charts/14_model_comparison.png" width="49%" alt="Model comparison">
  <img src="analysis/charts/16_model_weights.png" width="49%" alt="Model weights">
</p>

### 3.5 Knowing when it's unsure
If the top probability is below **0.65**, the app shows *"Somewhere between X and Y"* instead of one pattern. At that threshold, **79% of check-ins get a confident answer, and those are right 87% of the time**.

| Threshold | Share answered confidently | Accuracy when confident |
|---|---|---|
| 0.50 | 93% | 82% |
| **0.65** | **79%** | **87%** |
| 0.80 | 57% | 93% |

<img src="analysis/charts/18_confidence_threshold.png" width="70%" alt="Confidence threshold">

### 3.6 "With fixed choices, where is the prediction?"
Ten yes/no cards give 1,024 possible combinations, so a fair question is whether this is just a lookup table. It isn't, because the target is each person's pattern **from all 42 answers**, and the app only sees 10. We tested this directly:
- **Lookup table:** a memorised table of the training data scores nearly the same overall (78.8% vs 79.8%).
- **Rare and new combinations:** on tap combinations seen fewer than 5 times in training (3.5% of test people), the table gets **50.8%** and the model **66.9%**. On combinations never seen in training, the table gets 11.5% and the model 65.4%. The model generalises; the table can only remember.
- **Ceiling:** the best *any* method can reach from these 10 cards is **83%**, because people with identical taps really are in different patterns. That is why the model reports probabilities and "somewhere between" instead of pretending to be certain.

### 3.7 Explaining a single result
For each tapped card, the app asks: **how much less likely would this pattern be if the card hadn't been tapped?** The cards with the biggest drop are shown as *"These cards pointed to it most"*. It reuses the same model, so it costs nothing extra.

We used leave-one-out rather than raw weights because *Stressed & on edge* has small weights. It wins when *only a few* cards are tapped, which leave-one-out captures and raw weights don't.

| Tapped cards (example) | Result | Cards shown as "pointed to it most" |
|---|---|---|
| Felt sad and down, Nothing to look forward to, Felt hopeless, Felt worthless | Feeling low (93%) | Felt sad and down · Felt worthless · Nothing to look forward to |
| Felt sad and down, Close to panic, Got upset easily, Hard to relax, Over-reacted | Stressed & on edge (94%) | Close to panic · Got upset easily · Over-reacted to things |
| Got upset easily, Hard to relax | Mostly okay (61%, *between Mostly okay and Stressed*) | none: the app explains in a sentence instead |

### 3.8 "You're not alone" and common experiences
- **The share line:** the share of each pattern among **all 34,270 respondents**, phrased as *"About 1 in N of the 34,000 people in our data had a week like this."*
- **Age comparison:** age changes the picture a lot (35% of 13–17-year-olds are *Overwhelmed* vs 15% of people aged 35 and over). So the app asks **once** for an age group (*13–17, 18–24, 25–34, 35+* or *Prefer not to say*), stores it **only on the phone**, and compares the user with people their age.
- **Also common:** for each pattern, the share of people who had each of the 42 experiences. The app shows the two most common ones the user did **not** tap (e.g. *"Felt down-hearted: 8 in 10"*). Items about worthlessness, hopelessness or life feeling meaningless are never shown as a statistic.

<p>
  <img src="analysis/charts/19_not_alone.png" width="49%" alt="How common each pattern is">
  <img src="analysis/charts/21_patterns_by_age.png" width="49%" alt="Patterns by age">
</p>

### 3.9 Rules (IF–THEN)
These are decisions we deliberately keep out of the model:

| Rule | Behaviour |
|---|---|
| **Safety** | IF either safety card is tapped → go straight to the Safety page (hotlines, trusted contacts). The model does not run, and which card was tapped is not saved. |
| **Extra support** | IF the pattern is *Overwhelmed* OR *Felt hopeless about the future* was tapped → show *"Need someone now? See support options"*. |
| **Suggestions** | Mostly okay → gratitude journal · Stressed & on edge → breathing, grounding · Feeling low → journal, Kasama · Overwhelmed → Linawin, Silent Mode, Kasama |
| **Trend** | Each pattern has a "heaviness" (0.10, 0.42, 0.50, 0.81). Compare the average of the last ≤3 check-ins with the ≤3 before. More than 0.1 heavier → *getting heavier*; more than 0.1 lighter → *getting lighter*; otherwise *about the same*. |

## 4. Integration with the app

### 4.1 Architecture

```mermaid
flowchart LR
  subgraph Notebook["Python notebook (offline)"]
    D[DASS-42 data] --> K[K-means: 4 patterns]
    K --> L[Logistic regression on 10 cards]
    L --> J[(kalma_patterns_model.json<br/>weights, threshold, shares,<br/>suggestions, test cases)]
  end
  J -->|bundled as app asset| M
  subgraph Phone["Kalma app (Flutter, on the phone)"]
    C[Check-in cards] --> R{Safety card?}
    R -- yes --> S[Safety page]
    R -- no --> M[PatternModel.predict<br/>+ explain]
    M --> U[Result sheet]
    M --> F[(Firestore: pattern label,<br/>confidence, heaviness)]
    F --> H[Mood History: journey + trend]
    F --> G[Gemini: label + trend only,<br/>for wording]
  end
```

The model is exported once from Python as JSON. On the phone it is plain arithmetic, **score = intercept + Σ weight × tap**, then softmax. There is no server call and no ML library, so it works offline.

### 4.2 Files

| File | Role |
|---|---|
| [`analysis/02_patterns_model.ipynb`](analysis/02_patterns_model.ipynb) | Training, evaluation and export |
| [`assets/models/kalma_patterns_model.json`](assets/models/kalma_patterns_model.json) | The model the app loads (copied from `analysis/outputs/`) |
| [`lib/services/pattern_model.dart`](lib/services/pattern_model.dart) | Pure-Dart model: `probabilities`, `predict`, `explain`, `alsoCommonFor`, safety rule, trend rule. No Flutter or Firebase imports, so it can be unit-tested directly. |
| [`lib/services/pattern_service.dart`](lib/services/pattern_service.dart) | Loads the model, maps tool ids to Kalma pages, stores the age group on the phone, summarises history for Gemini |
| [`lib/pages/mood_checkin_page.dart`](lib/pages/mood_checkin_page.dart) | Cards section, safety rule, saving, opening the result |
| [`lib/widgets/pattern_result_sheet.dart`](lib/widgets/pattern_result_sheet.dart) | Result sheet: pattern, *Why this pattern*, *You're not alone*, tools |
| [`lib/widgets/age_group_sheet.dart`](lib/widgets/age_group_sheet.dart) | The one-time age group question |
| [`lib/pages/mood_history_page.dart`](lib/pages/mood_history_page.dart) | *Your weekly patterns*: trend and pattern journey chart |
| [`lib/services/wellness_service.dart`](lib/services/wellness_service.dart) | Saves the pattern fields with the mood |
| [`lib/services/ai_service.dart`](lib/services/ai_service.dart) | Passes the pattern label and trend to Gemini as context |
| [`test/pattern_model_test.dart`](test/pattern_model_test.dart) | Dart-vs-Python parity and rule tests |

### 4.3 User flow

<p>
  <img src="docs/screenshots/ds_ai_checkin_cards.png" width="200" alt="Check-in with cards">
  &nbsp;
  <img src="docs/screenshots/ds_ai_age_question.png" width="200" alt="One-time age question">
  &nbsp;
  <img src="docs/screenshots/ds_ai_result_stressed.png" width="200" alt="Result: Stressed and on edge">
</p>

1. **Check in:** pick a mood and strength (unchanged), then optionally tap cards or *None of these*. If the section is skipped, nothing is predicted.
2. **Save.** If a safety card was tapped, Kalma opens the Safety page immediately while the regular mood save runs in the background. Otherwise the pattern is predicted and saved.
3. **First time only:** Kalma asks for an age group, and *Prefer not to say* is allowed.
4. **The result sheet** shows the pattern, *Why this pattern*, *You're not alone*, *Might help* tools (tap to open), and a "not a diagnosis" note.
5. **Mood History** shows the trend and a chart of the last 12 pattern check-ins. A result that was "somewhere between" two patterns sits halfway between their rows. In the example below, the trend reads *getting heavier* even though the last check-in was lighter, because the trend rule compares the average of the last three check-ins with the three before.

   <img src="docs/screenshots/ds_ai_history_patterns.png" width="360" alt="Mood History: weekly patterns trend and journey chart">

6. **Gemini** wording uses the latest pattern and trend: always for the orb's home greeting, and in chat only if the user turned on Memory.

### 4.4 Data and privacy
Under the Data Privacy Act of 2012 (RA 10173), we store as little as possible.

| Data | Where | Why |
|---|---|---|
| Pattern, confidence, heaviness, model version, runner-up pattern when unsure | Firestore, on the user's mood record | History and trend |
| **Which cards were tapped** | **Not stored anywhere** | Most sensitive data, not needed after prediction |
| Age group | Only on the phone (`shared_preferences`) | Only needed for the comparison line |
| What Gemini receives | Pattern label + trend text | Wording only; no cards, scores or age |

Firestore security rules on `users/{uid}/moods` were updated to accept the five new fields and to validate them: the pattern names must be one of the four, and the numbers must be between 0 and 1. Records without pattern fields are accepted exactly as before.

## 5. Testing

| Test | Result |
|---|---|
| **Parity:** the Dart model vs Python's `predict_proba` on 52 cases (no taps, all taps, each single card, 40 random held-out people) | All probabilities match within 0.0001, and every predicted pattern matches |
| **Explanation:** leave-one-out cards vs the notebook's results | Match |
| **Rules:** safety cards skip the model; no taps → *Mostly okay*; trend cases | Pass |
| **Data:** "1 in N" per age group, sensitive items never shown | Pass |
| **Check-in widget:** safety navigation and save-error message, regular check-in, pattern result sheet | Pass with a simulated mood save |
| **Mood Trend widget:** same-day entries, dated outlook, and alert expiry | Pass with dated sample records |
| **End to end on the iOS simulator:** check-in → save to Firestore → result sheet | Verified |
| **Redmi Android, debug build:** regular check-in with the optional cards skipped | Saved to Firestore and appeared in Mood History |
| **Redmi Android, debug build:** check-in with a regular card | Opened the pattern result with an explanation and a suggested tool |
| **Redmi Android, debug build:** check-in with a safety card | Opened the Safety page directly |

The three Redmi checks were repeated on the merged build that includes Mood Trend, using a signed-in test account and live Firestore. The Mood Trend widget tests use dated sample records, and the check-in widget test simulates a write failure after the Safety page has opened.

```bash
flutter test     # 34 tests, all passing
```

## 6. How to run

**Notebook** (from `analysis/`; the data downloads automatically):
```bash
uv venv --python 3.12 .venv
uv pip install --python .venv/bin/python pandas numpy matplotlib seaborn scikit-learn scipy jupyter pyarrow
.venv/bin/jupyter lab     # run 02_patterns_model.ipynb, then 04_mood_trends.ipynb
cp outputs/kalma_patterns_model.json ../assets/models/     # after retraining
```

**App** (from the repo root, with Flutter installed and Firebase configured as in the original Kalma project):
```bash
flutter pub get
flutter test
flutter run
```

Debug builds need their App Check debug token registered in the Firebase console, or saving will fail.

## 7. Limitations and responsible use

- **Accuracy:** about 80% overall and 87% when confident. The app shows "somewhere between" for the rest and never claims certainty.
- **A spectrum, not types:** the four patterns are a stable simplification of a continuous spectrum.
- **Sample:** the training data comes from self-selected online test-takers (2017–2019), mostly Malaysian. "1 in N" is phrased as "people in our data", not as national figures.
- **Not clinical:** the DASS is a screening tool. The app describes patterns and points to support; it does not diagnose or treat.
- **Safety stays deterministic:** risk-related answers are handled by fixed rules, not by a learned model or by Gemini.

## 8. Mood trend early-warning

The patterns model reads **one** check-in. This feature looks at the **sequence**: from the mood, strength and time that every check-in already saves, it learns what tends to come next *for this person*, and notices when the last stretch has been heavier than *their own* usual. **No new data is collected.** Everything is in [`analysis/04_mood_trends.ipynb`](analysis/04_mood_trends.ipynb).

### 8.1 Data
DASS-42 has one survey per person, so it can't teach anything about change over time. We use **StudentLife** (Wang et al., 2014): 49 Dartmouth students over a 10-week term, asked several times a day *"how do you feel?"* with the **Photographic Affect Meter** (PAM; Pollak et al., 2011), and given the PHQ-9 before and after. We use the open RData copy on Zenodo (Fryer, 2019; CC BY 4.0). Only the two small tables needed are kept in `analysis/data/`, and `analysis/mood_utils.py` can fetch them again.

- Each of the 16 PAM photos is mapped to the closest of Kalma's 9 moods, e.g. *frustrated* → Angry and *sleepy* → Tired. PAM has no strength slider, so the most unpleasant column counts as strength 5 and the rest as 3.
- People open Kalma about once a day, so we keep **the last check-in of each day**, for students with at least 14 such days: **2,273 daily check-ins from 45 students**.
- Each check-in becomes a **state** (*good*: Happy, Calm, Grateful; *neutral*: Okay, Tired; *heavy*: Anxious, Sad, Angry, Overwhelmed) and a **load** between 0 and 1: `base[state] + slope[state] × (strength − 3) / 2`.

### 8.2 "What usually comes next for you": a personal Markov chain
A 3×3 transition matrix gives P(next state | today's state). Each person's own transition counts are blended with a population prior: `P = (counts + α · P_pop) / (n + α)`. A new user gets the population answer, and it becomes theirs as they log. We evaluated with 4-fold cross-validation over students, predicting every next day online from only the earlier days:

| Model | Log-loss (lower is better) | Accuracy |
|---|---|---|
| **Personal Markov chain, α = 10 (chosen)** | **0.985** | **53.0%** |
| This person's mix so far | 0.983 | 52.5% |
| Population only | 1.027 | 48.7% |
| Same as yesterday | 1.294 | 48.5% |

**Honest reading:** blending beats both the population alone and the person alone, and clearly beats "same as yesterday". It only **ties** the person's own mix, so day to day momentum adds little once someone's usual is known. The app therefore words it as *"what usually comes next for you"*, not as a forecast. It still works from the first check-in and becomes personal as the user logs more.

### 8.3 "Has the last stretch been heavier than your usual?": CUSUM
CUSUM adds up how far each check-in's load sits above the person's baseline, minus a slack `k`, and alerts when the total passes `h`. The baseline is an EWMA that freezes while the total is climbing, so a rough patch can't quietly become the new normal.

- **Test design (semi-synthetic):** no one labelled when a student's real downturn began. So, in each real series, from a random point on, we replaced 30% or 50% of days with real heavy check-ins from the data.
- **Scoring:** a method *catches* a downturn if it alerts within 15 check-ins. Every method was tuned on training students to catch as many as possible with **at most 1 false alarm per 30 check-ins**, then scored on held-out students:

| Method (tuned the same way) | Downturns caught | Median delay | False alarms / 30 check-ins |
|---|---|---|---|
| **CUSUM (k = 0.15, h = 1.5, λ = 0.1)** | **87.5%** | 4 check-ins | 0.91 |
| Rolling mean, last 5 vs before | 75.8% | 3 | 0.68 |
| The app's 3-vs-3 trend rule, applied to load | 40.0% | 2 | 0.55 |

Across every setting tried, CUSUM catches more downturns than the other two for the same number of false alarms (`charts/31_detector_tradeoff.png`).

**A real-world check that did not work out:** on the unmodified data, students whose PHQ-9 rose by 3 or more points did **not** get more alerts in the second half of term (Spearman ρ = −0.03; 9 vs 27 students). PHQ-9 is a two-week recall answered once, the sample is small, and PAM is an in-the-moment pick, so this doesn't disprove anything. It does mean an alert must only ever say *"heavier than your usual"*, never anything clinical.

### 8.4 In the app
| File | Role |
|---|---|
| [`lib/services/mood_trend_model.dart`](lib/services/mood_trend_model.dart) | Pure Dart: `loadOf`, `nextStateProbabilities`, `cusum`, `explain` (the check-ins that added most to the alert), `isRoughPatch` |
| [`lib/services/mood_trend_service.dart`](lib/services/mood_trend_service.dart) | Loads [`assets/models/kalma_mood_trend_model.json`](assets/models/kalma_mood_trend_model.json), reduces the last 60 records to one check-in per day (the latest, as in the notebook), summarises them, gives Gemini a one-line label |
| [`lib/widgets/mood_trend_card.dart`](lib/widgets/mood_trend_card.dart) | *Your mood lately* on Mood History: the outlook bars, and when there's a rough patch, a gentle note with breathing / journal / Kasama and a link to Safety |
| [`test/mood_trend_model_test.dart`](test/mood_trend_model_test.dart) | Dart-vs-Python parity on 65 cases, edge cases, and service tests for same-day check-ins and long breaks |

- **One check-in per day:** the model was tuned on the last check-in of each day, so the app uses the latest check-in of each local calendar day. Five check-ins on one bad afternoon count as one day.
- **When it shows:** only after **7 days** with a check-in. A rough patch shows when CUSUM alerted within the last 5 days with a check-in **and** no more than 7 calendar days ago, so an old alert doesn't greet someone back from a break.
- **Real dates in the wording:** the outlook says *like today*, *like yesterday*, or names the date of the last check-in.
- **Privacy:** everything is computed on the phone from moods the app already stores, and nothing new is saved. Gemini gets one sentence (*heavier than this person's own usual* or *around their usual*): for the orb greeting, and in chat only with Memory on, like the pattern label.
- **Safety:** the crisis-word and safety-card rules still run first and are unchanged.
- **Testing:** the Dart model matched Python on all 65 parity cases: 2,758 checks of loads, outlook probabilities, CUSUM values, alerts and explanations, within 0.0001.

<p align="center">
  <img src="docs/screenshots/ai_mood_trend_rough_patch.png" width="260" alt="Mood trend card noticing a rough patch">
  &nbsp;&nbsp;
  <img src="docs/screenshots/ai_mood_trend_after_rough_patch.png" width="260" alt="Outlook bars: what usually comes next for you">
</p>
<p align="center"><sub>Left: a rough patch, with the check-ins that weighed on it most and suggested tools. Right: the outlook after a heavier day.</sub></p>

### 8.5 Limitations
- **Population:** US college students in 2013, not Filipino Kalma users. α, k and h should be re-tuned once there is consented, anonymised Kalma data.
- **Mapping:** the PAM-to-Kalma mapping and the strength rule are assumptions. *Okay* and *Overwhelmed* never appear in the training data.
- **Testing:** detection rates come from injected shifts. The one real-outcome check (PHQ-9) showed no link.
- **Fairness:** no demographic fields were available, so alert rates by group could not be checked.

## Credits

- **Kalma app:** the original Kalma team. See [their README](https://github.com/JaredAningalan/Kalma#readme) for members and acknowledgements.
- **AI project:** Denrei Samuel M. Angeles · Eon Maxell P. Busque · Janison Giane A. Bustos · Hubert Ross O. San Gil
- **Data Science project:** [Kalma-DS](https://github.com/DenreiAngeles/Kalma-DS), the exploratory data analysis, group comparisons and storyboard behind this feature.
- **Data:** Open Source Psychometrics Project (2019), DASS-42 responses. Questionnaire by Lovibond & Lovibond (1995). Mood trends: StudentLife (Wang et al., 2014), RData copy by Fryer (2019) on Zenodo, CC BY 4.0.

## References

Arthur, D., & Vassilvitskii, S. (2007). k-means++: The advantages of careful seeding. In *Proceedings of the Eighteenth Annual ACM-SIAM Symposium on Discrete Algorithms* (pp. 1027–1035). Society for Industrial and Applied Mathematics.

Breiman, L. (2001). Random forests. *Machine Learning, 45*(1), 5–32. https://doi.org/10.1023/A:1010933404324

Efron, B., & Tibshirani, R. J. (1993). *An introduction to the bootstrap*. Chapman & Hall/CRC.

Fryer, D. (2019). *studentlife data in RData format* (Version 1.0.0) [Data set]. Zenodo. https://doi.org/10.5281/zenodo.3529253

Guyon, I., & Elisseeff, A. (2003). An introduction to variable and feature selection. *Journal of Machine Learning Research, 3*, 1157–1182.

Hastie, T., Tibshirani, R., & Friedman, J. (2009). *The elements of statistical learning: Data mining, inference, and prediction* (2nd ed.). Springer. https://doi.org/10.1007/978-0-387-84858-7

Hubert, L., & Arabie, P. (1985). Comparing partitions. *Journal of Classification, 2*(1), 193–218. https://doi.org/10.1007/BF01908075

Lloyd, S. (1982). Least squares quantization in PCM. *IEEE Transactions on Information Theory, 28*(2), 129–137. https://doi.org/10.1109/TIT.1982.1056489

Lovibond, S. H., & Lovibond, P. F. (1995). *Manual for the Depression Anxiety Stress Scales* (2nd ed.). Psychology Foundation of Australia.

Open Source Psychometrics Project. (2019). *Answers to the Depression Anxiety Stress Scales* [Data set]. https://openpsychometrics.org/_rawdata/

Page, E. S. (1954). Continuous inspection schemes. *Biometrika, 41*(1/2), 100–115. https://doi.org/10.2307/2333009

Pedregosa, F., Varoquaux, G., Gramfort, A., Michel, V., Thirion, B., Grisel, O., Blondel, M., Prettenhofer, P., Weiss, R., Dubourg, V., Vanderplas, J., Passos, A., Cournapeau, D., Brucher, M., Perrot, M., & Duchesnay, É. (2011). Scikit-learn: Machine learning in Python. *Journal of Machine Learning Research, 12*, 2825–2830.

Pollak, J. P., Adams, P., & Gay, G. (2011). PAM: A photographic affect meter for frequent, in situ measurement of affect. In *Proceedings of the SIGCHI Conference on Human Factors in Computing Systems* (pp. 725–734). ACM. https://doi.org/10.1145/1978942.1979047

Republic Act No. 10173. (2012). *Data Privacy Act of 2012*. Official Gazette of the Republic of the Philippines. https://www.officialgazette.gov.ph/2012/08/15/republic-act-no-10173/

Roberts, S. W. (1959). Control chart tests based on geometric moving averages. *Technometrics, 1*(3), 239–250. https://doi.org/10.1080/00401706.1959.10489860

Robnik-Šikonja, M., & Kononenko, I. (2008). Explaining classifications for individual instances. *IEEE Transactions on Knowledge and Data Engineering, 20*(5), 589–600. https://doi.org/10.1109/TKDE.2007.190734

Rousseeuw, P. J. (1987). Silhouettes: A graphical aid to the interpretation and validation of cluster analysis. *Journal of Computational and Applied Mathematics, 20*, 53–65. https://doi.org/10.1016/0377-0427(87)90125-7

Wang, R., Chen, F., Chen, Z., Li, T., Harari, G., Tignor, S., Zhou, X., Ben-Zeev, D., & Campbell, A. T. (2014). StudentLife: Assessing mental health, academic performance and behavioral trends of college students using smartphones. In *Proceedings of the 2014 ACM International Joint Conference on Pervasive and Ubiquitous Computing* (pp. 3–14). ACM. https://doi.org/10.1145/2632048.2632054
