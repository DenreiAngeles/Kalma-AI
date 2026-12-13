# Video Presentation Script (AI): Kalma × DASS-42

**Course:** Artificial Intelligence
**Writing standard:** ASD-STE100 Simplified Technical English.
**Use with:** the Data Science script (`VIDEO_PRESENTATION_SCRIPT.md`). The two videos use the same speakers and the same style, but they are two separate videos.
**Time limit:** 10 minutes. The script stops at about 9:30.
**Speed:** about 130 words in one minute. Speak slowly. Stop for one second after each key number.
**Facts:** all numbers come from [README_AI.md](../README_AI.md). Do not change a number.

---

## Speaker plan

| Speaker | Slides | Time | Duration | Section |
|---|---|---|---|---|
| **Denrei Samuel M. Angeles** | 1–5 | 0:00–2:05 | 2:05 | Introduction, goal, the feature, the algorithms |
| **Eon Maxell P. Busque** | 6–8 | 2:05–4:05 | 2:00 | Data, K-means patterns, the 10 cards |
| **Janison Giane A. Bustos** | 9–11 | 4:05–6:30 | 2:25 | The classifier, confidence, explanation |
| **Hubert Ross O. San Gil** | 12–16 | 6:30–9:30 | 3:00 | Integration, demo, mood trend, tests, limits, close |

**Script rules**

1. Say the text in quotation marks. You can change some words, but keep the numbers the same.
2. The text in *[brackets]* is an instruction. Do not say it.
3. Each speaker says the name of the next speaker at the end of the section.
4. Look at the camera, not at the notes, when you say a key number.
5. Do not repeat the Data Science video. Say "our data" and go to the AI work.

---

## Section 1: Introduction, goal, the feature and the algorithms

**Speaker: Angeles** · 0:00–2:05

### Slide 1: Title · 0:00–0:20

*[Show the title slide. All four speakers are on camera.]*

> "Good day. We are Denrei Angeles, Eon Busque, Janison Bustos and Hubert San Gil.
> This is our project for the Artificial Intelligence course.
> We added an AI feature to Kalma, a mobile app for emotional wellness."

### Slide 2: Outline · 0:20–0:35

> "Our talk has five parts.
> First, the problem and the feature. Second, the algorithms. Third, how we built and tested them.
> Fourth, how the feature works in the app. Fifth, the limits of our work."

### Slide 3: Goal · 0:35–1:05

*[Point to the old check-in: one mood and one strength.]*

> "Kalma already has a mood check-in. The user picks one mood and one strength.
> But one mood does not show how the whole week was.
> Our goal is to let Kalma understand a week from a few taps.
> The app must also say why, and it must say, 'You are not alone.'
> We use existing algorithms only. We did not invent a new one."

### Slide 4: The feature at a glance · 1:05–1:35

*[Show the four steps one at a time.]*

> "The user taps ten cards. For example, 'Hard to relax' or 'Felt worthless'.
> Kalma finds which of four experience patterns fits the week.
> Then it shows why, how many people had a similar week, and tools that can help.
> Two extra safety cards send the user to the Safety page, without the model."

### Slide 5: The algorithms · 1:35–2:05

*[Point to each row of the table.]*

> "We used six standard algorithms.
> K-means finds the patterns. Greedy selection chooses the cards.
> Logistic regression recognizes the pattern. Leave-one-out explains the result.
> IF-THEN rules control safety. And Gemini only writes friendly words.
> Gemini never makes the score.
> Eon will now show how we found the patterns."

---

## Section 2: Data, K-means patterns and the 10 cards

**Speaker: Busque** · 2:05–4:05

### Slide 6: Data and preparation · 2:05–2:35

*[Show the three steps: clean data, 42 items to 0 or 1, test set.]*

> "Thank you, Denrei.
> We use the cleaned DASS-42 data. It has 34,270 responses.
> Each of the 42 statements becomes 1 or 0. It is 1 if the statement was true 'a good part of the time' or more.
> This is the same as a card: the user taps it, or does not tap it.
> We put 20 percent of the people, 6,854, in a test set. The training did not see them."

### Slide 7: Four patterns with K-means · 2:35–3:20

*[Point to the k = 4 and k = 5 rows of the stability table.]*

> "K-means groups people who answered in a similar way. It is unsupervised learning.
> We first tried five groups. Then we tested if the groups are stable.
> We repeated K-means on eight random samples and compared the groups.
> With five groups, the worst score was 0.54. The middle group changed.
> With four groups, the worst score was 0.97. So 98.6 percent of people kept the same pattern.
> We chose four patterns: Mostly okay, Stressed and on edge, Feeling low, and Overwhelmed.
> They agree with the official DASS scores. For example, 98 percent of Feeling low are severe on depression."

### Slide 8: Choosing 10 cards · 3:20–4:05

*[Show the card selection curve. Point to the 10th card.]*

> "A phone screen cannot show 42 statements.
> So we used greedy forward selection. It adds one statement at a time, the one that helps accuracy the most.
> With 10 cards, the accuracy is 81 percent. Each card after that adds only about one point.
> So we stop at 10. Ten cards fit on one screen.
> We also remove two safety statements from the cards. A rule handles them.
> Janison will now explain the classifier."

---

## Section 3: The classifier, confidence and explanation

**Speaker: Bustos** · 4:05–6:30

### Slide 9: Choosing the classifier · 4:05–4:50

*[Point to the accuracy column, then to the last column.]*

> "Thank you, Eon.
> We tested five classifiers on the 6,854 test people.
> Logistic regression has 79.8 percent accuracy. Naive Bayes, the baseline and random forest have almost the same.
> So the limit is the 10 cards, not the algorithm.
> We chose logistic regression, because it is the smallest model. It stores only 44 numbers.
> Random forest needs about 975,000 numbers.
> It is also easy to explain, and it gives a probability for each pattern."

### Slide 10: Is it only a lookup table? · 4:50–5:35

*[Show the confidence rule, then the lookup-table comparison.]*

> "A good question: ten cards have only 1,024 combinations. Is this just a lookup table?
> No. The target is the pattern from all 42 answers. The app sees only 10.
> For combinations that were never seen in training, a table gets 11.5 percent. The model gets 65.4 percent.
> The best possible result from 10 cards is 83 percent. People with the same taps can be in different patterns.
> So the model gives probabilities.
> If the top probability is below 0.65, Kalma says, 'Somewhere between' two patterns.
> 79 percent of check-ins get a confident answer, and 87 percent of those are correct."

### Slide 11: Explanation and 'You are not alone' · 5:35–6:30

*[Show the "Why this pattern" box. Then show the age comparison.]*

> "The app also shows why. For each tapped card, it asks: how much less likely is this pattern without this card?
> The cards with the largest drop are shown. This is called leave-one-out.
> It uses the same model, so it costs nothing extra.
> Then the app shows how common the pattern is.
> The app asks for an age group one time. It stays on the phone.
> For example, Overwhelmed is 35 percent of people aged 13 to 17. For people aged 35 and older, it is 15 percent.
> Hubert will now show how this works inside the app."

---

## Section 4: Integration, demo, mood trend, tests, limits and close

**Speaker: San Gil** · 6:30–9:30

### Slide 12: Integration and privacy · 6:30–7:15

*[Show the diagram: notebook, JSON file, phone. Then show the privacy table.]*

> "Thank you, Janison.
> We train the model in Python. Then we export it as one small JSON file, about 10 kilobytes.
> The app reads this file. On the phone, the model is plain arithmetic. There is no server call.
> We store as little as possible, under the Data Privacy Act.
> The app stores the pattern and the confidence. It does not store which cards the user tapped.
> The age group stays on the phone.
> Gemini receives only the pattern name, for wording. It never receives the cards, the scores or the age."

### Slide 13: Demo · 7:15–8:15

*[Play the screen recording of the app. Speak while it plays.]*

> "Here is the check-in.
> *[Cards on the screen.]* The user taps the cards that were true this past week.
> *[Result on the screen.]* Kalma shows the pattern, here 'Feeling low'.
> It shows the cards that pointed to it, and how many people had a similar week.
> Then it gives tools, for example the journal.
> *[Safety card.]* If the user taps a safety card, the Safety page opens at once. The model does not run.
> *[Mood History.]* Mood History shows the patterns over time."

### Slide 14: Mood trend early warning · 8:15–8:50

*[Show the mood trend card and the detector table.]*

> "We added a second feature. It looks at the daily check-ins over time.
> A Markov chain shows what usually comes next for this person.
> CUSUM finds when the last days were heavier than usual for that person.
> We tested it on the StudentLife data.
> CUSUM found 87.5 percent of simulated downturns. The rule that the app used before found 40 percent.
> We also report a result that did not work. The alerts did not match PHQ-9 scores. So an alert only says 'heavier than your usual'."

### Slide 15: Tests and limits · 8:50–9:20

*[Show the test table, then the limits one at a time.]*

> "We have 34 automatic tests, and all of them pass.
> The Dart model matches Python on all test cases.
> We also tested on a real Android phone, with live data.
> Our limits: the accuracy is about 80 percent. The patterns are a simple view of a spectrum.
> The data is from online test-takers. And Kalma does not diagnose. Safety stays with fixed rules."

### Slide 16: Thank you · 9:20–9:30

*[All four speakers are on camera.]*

> "Kalma does not replace professional help. But it can help people notice how they feel.
> You are not alone. Thank you."

### Slide 17: References · after 9:30

*[Show the references slide for 3 to 5 seconds. Do not speak.]*

---

## Practice checklist

1. Each speaker reads the section aloud and measures the time. The time must not be more than the time in the speaker plan.
2. If a section is too long, remove a sentence. Do not speak faster.
3. Do one full practice with all four speakers, in order, with the slides.
4. Practice each speaker change two times.
5. Record the screen demo before the video. Use the iOS simulator or the Redmi phone, with the check-in, the result, the Safety page and Mood History.
6. Each speaker prepares answers for the questions below that are about their section.

| Likely question | Speaker |
|---|---|
| 1. Why K-means, and why four groups? | Busque |
| 2. How did you choose the 10 cards? | Busque |
| 3. Why logistic regression and not a deeper model? | Bustos |
| 4. Is this only a lookup table? Where is the prediction? | Bustos |
| 5. What does the app do when the model is not sure? | Bustos |
| 6. Does Gemini decide anything? | San Gil |
| 7. How do you protect the privacy of the user? | San Gil |
| 8. How do you handle a user at risk? | San Gil |
| 9. How do you know the app code is correct? | San Gil |
| 10. What are the limits of the mood trend feature? | San Gil |
| 11. Why only existing algorithms? | Angeles |
