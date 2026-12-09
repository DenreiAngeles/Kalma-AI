import 'dart:math' as math;

/// On-device "experience patterns" model.
///
/// Trained in `analysis/02_patterns_model.ipynb` on the DASS-42 dataset:
/// K-means found 4 patterns, then a multinomial logistic regression learned to
/// recognise the pattern from 10 cards. This file only does the arithmetic the
/// notebook exported: score = intercept + sum(weight x tapped), then softmax.
/// It has no Flutter or Firebase imports so it can be unit-tested directly
/// against the Python results (test/pattern_model_test.dart).
///
/// Describes common patterns of experiences. Not a diagnosis.

class PatternCard {
  final String id;
  final String label;
  final String scale;

  const PatternCard({required this.id, required this.label, this.scale = ''});
}

class PatternSuggestion {
  final String message;
  final List<String> tools;

  const PatternSuggestion({required this.message, required this.tools});
}

class PatternResult {
  /// Most likely pattern.
  final String pattern;

  /// Probability of each pattern, sorted from most to least likely.
  final List<({String pattern, double p})> ranked;

  /// True when the top probability reaches the model's confidence threshold.
  final bool confident;

  final double heaviness;

  const PatternResult({
    required this.pattern,
    required this.ranked,
    required this.confident,
    required this.heaviness,
  });

  double get confidence => ranked.first.p;

  /// Second most likely pattern, used for "somewhere between ..." when not confident.
  String get runnerUp => ranked.length > 1 ? ranked[1].pattern : pattern;
}

enum PatternTrend { lighter, steady, heavier }

/// An experience that is common among people with a pattern, from the
/// DASS-42 data (all 34,270 respondents). [share] is 0..1.
class CommonExperience {
  final String id;
  final String label;
  final double share;

  const CommonExperience(
      {required this.id, required this.label, required this.share});

  /// "7 in 10", rounded to the nearest whole person out of ten.
  String get inTen => '${(share * 10).round()} in 10';
}

/// One tapped card and how much it pushed the result toward its pattern.
class CardReason {
  final PatternCard card;

  /// How much the pattern's probability would drop without this card.
  final double drop;

  const CardReason({required this.card, required this.drop});
}

class PatternModel {
  final int version;
  final List<PatternCard> cards;
  final List<PatternCard> safetyCards;
  final List<String> patterns;
  final List<double> intercepts;
  final List<List<double>> weights; // [pattern][card]
  final double threshold;
  final Map<String, double> heaviness;

  /// Share of all respondents in each pattern, and the same as "1 in N".
  final Map<String, double> share;
  final Map<String, int> oneIn;

  /// Age groups the app can compare with (e.g. "13–17", "35+"), and
  /// "1 in N" per age group and pattern.
  final List<String> ageGroups;
  final Map<String, Map<String, int>> oneInByAge;
  final Map<String, PatternSuggestion> suggestions;

  /// Per pattern, the most common experiences, most common first.
  final Map<String, List<CommonExperience>> alsoCommon;

  const PatternModel({
    required this.version,
    required this.cards,
    required this.safetyCards,
    required this.patterns,
    required this.intercepts,
    required this.weights,
    required this.threshold,
    required this.heaviness,
    required this.share,
    required this.oneIn,
    required this.suggestions,
    this.alsoCommon = const {},
    this.ageGroups = const [],
    this.oneInByAge = const {},
  });

  factory PatternModel.fromJson(Map<String, dynamic> j) {
    List<PatternCard> cardList(Object? raw) => [
          for (final c in (raw as List? ?? const []))
            PatternCard(
              id: c['id'] as String,
              label: c['label'] as String,
              scale: (c['scale'] ?? '') as String,
            ),
        ];

    Map<String, double> doubles(Object? raw) => {
          for (final e in (raw as Map? ?? const {}).entries)
            e.key as String: (e.value as num).toDouble(),
        };

    final model = PatternModel(
      version: (j['version'] as num?)?.toInt() ?? 1,
      cards: cardList(j['cards']),
      safetyCards: cardList(j['safety_cards']),
      patterns: [for (final p in j['patterns'] as List) p as String],
      intercepts: [
        for (final v in j['intercepts'] as List) (v as num).toDouble(),
      ],
      weights: [
        for (final row in j['weights'] as List)
          [for (final v in row as List) (v as num).toDouble()],
      ],
      threshold: (j['confidence_threshold'] as num).toDouble(),
      heaviness: doubles(j['heaviness']),
      share: doubles(j['share']),
      oneIn: {
        for (final e in (j['one_in'] as Map? ?? const {}).entries)
          e.key as String: (e.value as num).toInt(),
      },
      suggestions: {
        for (final e in (j['suggestions'] as Map? ?? const {}).entries)
          e.key as String: PatternSuggestion(
            message: (e.value['message'] ?? '') as String,
            tools: [for (final t in e.value['tools'] as List) t as String],
          ),
      },
      ageGroups: [
        for (final g in (j['age_groups'] as List? ?? const [])) g as String,
      ],
      oneInByAge: {
        for (final g in (j['one_in_by_age'] as Map? ?? const {}).entries)
          g.key as String: {
            for (final e in (g.value as Map).entries)
              e.key as String: (e.value as num).toInt(),
          },
      },
      alsoCommon: {
        for (final e in (j['also_common'] as Map? ?? const {}).entries)
          e.key as String: [
            for (final a in e.value as List)
              CommonExperience(
                id: a['id'] as String,
                label: a['label'] as String,
                share: (a['share'] as num).toDouble(),
              ),
          ],
      },
    );

    if (model.weights.length != model.patterns.length ||
        model.intercepts.length != model.patterns.length ||
        model.weights.any((row) => row.length != model.cards.length)) {
      throw const FormatException('Pattern model shapes do not match.');
    }
    return model;
  }

  /// Probabilities for each pattern, in [patterns] order.
  /// [taps] has one 0/1 entry per card, in [cards] order.
  List<double> probabilities(List<int> taps) {
    if (taps.length != cards.length) {
      throw ArgumentError('Expected ${cards.length} taps, got ${taps.length}.');
    }

    final scores = <double>[
      for (var k = 0; k < patterns.length; k++)
        intercepts[k] +
            [for (var i = 0; i < taps.length; i++) weights[k][i] * taps[i]]
                .fold(0.0, (a, b) => a + b),
    ];

    // Softmax, shifted by the max score for numerical stability.
    final top = scores.reduce(math.max);
    final exps = [for (final s in scores) math.exp(s - top)];
    final total = exps.reduce((a, b) => a + b);
    return [for (final e in exps) e / total];
  }

  /// Runs the model on the set of tapped card ids.
  PatternResult predict(Set<String> tappedIds) {
    final taps = [for (final c in cards) tappedIds.contains(c.id) ? 1 : 0];
    final probs = probabilities(taps);

    final ranked = [
      for (var k = 0; k < patterns.length; k++)
        (pattern: patterns[k], p: probs[k]),
    ]..sort((a, b) => b.p.compareTo(a.p));

    return PatternResult(
      pattern: ranked.first.pattern,
      ranked: ranked,
      confident: ranked.first.p >= threshold,
      heaviness: heaviness[ranked.first.pattern] ?? 0,
    );
  }

  /// Leave-one-out explanation: for each tapped card, how much less likely
  /// [result]'s pattern would be if that card had not been tapped. Returns
  /// the cards that pushed toward the pattern by at least [minDrop],
  /// strongest first, at most [max]. Empty when no card pushed toward it
  /// (e.g. "Mostly okay", where tapped cards only pull away).
  List<CardReason> explain(Set<String> tappedIds, PatternResult result,
      {double minDrop = 0.02, int max = 3}) {
    final k = patterns.indexOf(result.pattern);
    if (k < 0) return const [];
    final taps = [for (final c in cards) tappedIds.contains(c.id) ? 1 : 0];
    final pk = probabilities(taps)[k];

    final reasons = <CardReason>[];
    for (var i = 0; i < cards.length; i++) {
      if (taps[i] == 0) continue;
      final without = [...taps]..[i] = 0;
      final drop = pk - probabilities(without)[k];
      if (drop >= minDrop) reasons.add(CardReason(card: cards[i], drop: drop));
    }
    reasons.sort((a, b) => b.drop.compareTo(a.drop));
    return reasons.take(max).toList();
  }

  /// The most common experiences for [pattern] that the person did not tap,
  /// skipping any shared by fewer than [minShare] of people.
  List<CommonExperience> alsoCommonFor(String pattern, Set<String> tappedIds,
          {int count = 2, double minShare = 0.15}) =>
      [
        for (final a in alsoCommon[pattern] ?? const <CommonExperience>[])
          if (!tappedIds.contains(a.id) && a.share >= minShare) a,
      ].take(count).toList();

  /// IF-THEN safety rule: any safety card skips the model entirely.
  bool isSafetyTap(Set<String> tappedIds) =>
      safetyCards.any((c) => tappedIds.contains(c.id));

  /// IF-THEN trend rule. [heavinessNewestFirst] holds the heaviness of each
  /// saved pattern check-in, newest first. Compares the average of the most
  /// recent check-ins (up to 3) with the same number just before them.
  /// Returns null when there are fewer than 2 check-ins to compare.
  static PatternTrend? trend(List<double> heavinessNewestFirst,
      {double margin = 0.1}) {
    final n = math.min(3, heavinessNewestFirst.length ~/ 2);
    if (n == 0) return null;

    double avg(Iterable<double> xs) => xs.reduce((a, b) => a + b) / xs.length;
    final recent = avg(heavinessNewestFirst.take(n));
    final before = avg(heavinessNewestFirst.skip(n).take(n));

    if (recent > before + margin) return PatternTrend.heavier;
    if (recent < before - margin) return PatternTrend.lighter;
    return PatternTrend.steady;
  }
}
