import 'dart:math' as math;

/// One saved mood check-in, as the model sees it.
class MoodCheckin {
  const MoodCheckin(this.mood, this.intensity);
  final String mood;
  final int intensity;
}

/// Result of running CUSUM over a person's loads (oldest first).
class CusumResult {
  const CusumResult({
    required this.s,
    required this.baseline,
    required this.alerts,
  });

  /// S after each check-in; null during the warm-up.
  final List<double?> s;

  /// The personal baseline used at each check-in; null during the warm-up.
  final List<double?> baseline;

  /// Indices of the check-ins where S went over the threshold.
  final List<int> alerts;
}

/// Mood trend early-warning, exported from analysis/04_mood_trends.ipynb.
///
/// * A personal Markov chain: what state (good / neutral / heavy) usually
///   follows today's, blending the person's own transitions with a
///   population prior worth [alpha] check-ins.
/// * CUSUM change-point detection: adds up how far each check-in's load sits
///   above the person's own EWMA baseline (minus a slack [k]) and flags a
///   "rough patch" once the total passes [h].
///
/// Pure Dart so it can be tested against the Python parity cases.
class MoodTrendModel {
  MoodTrendModel._({
    required this.version,
    required this.states,
    required this.stateOfMood,
    required this.loadBase,
    required this.loadSlope,
    required this.populationTransitions,
    required this.alpha,
    required this.warmup,
    required this.k,
    required this.h,
    required this.ewmaLambda,
    required this.minCheckins,
    required this.alertWindow,
  });

  final int version;
  final List<String> states;
  final Map<String, String> stateOfMood;
  final Map<String, double> loadBase;
  final Map<String, double> loadSlope;
  final List<List<double>> populationTransitions;
  final double alpha;
  final int warmup;
  final double k;
  final double h;
  final double ewmaLambda;
  final int minCheckins;
  final int alertWindow;

  static double _d(Object? v) => (v as num).toDouble();

  factory MoodTrendModel.fromJson(Map<String, dynamic> json) {
    final load = json['load'] as Map<String, dynamic>;
    final markov = json['markov'] as Map<String, dynamic>;
    final cusum = json['cusum'] as Map<String, dynamic>;

    final model = MoodTrendModel._(
      version: (json['version'] as num).toInt(),
      states: [for (final s in json['states'] as List) s as String],
      stateOfMood: (json['state_of_mood'] as Map<String, dynamic>).map(
        (m, s) => MapEntry(m, s as String),
      ),
      loadBase: (load['base'] as Map<String, dynamic>).map(
        (s, v) => MapEntry(s, _d(v)),
      ),
      loadSlope: (load['slope'] as Map<String, dynamic>).map(
        (s, v) => MapEntry(s, _d(v)),
      ),
      populationTransitions: [
        for (final row in markov['population_transitions'] as List)
          [for (final p in row as List) _d(p)],
      ],
      alpha: _d(markov['alpha']),
      warmup: (cusum['warmup'] as num).toInt(),
      k: _d(cusum['k']),
      h: _d(cusum['h']),
      ewmaLambda: _d(cusum['ewma_lambda']),
      minCheckins: (json['min_checkins'] as num).toInt(),
      alertWindow: (json['alert_window'] as num).toInt(),
    );

    final n = model.states.length;
    if (model.populationTransitions.length != n ||
        model.populationTransitions.any((row) => row.length != n) ||
        model.stateOfMood.values.any((s) => !model.states.contains(s)) ||
        model.states.any(
          (s) =>
              !model.loadBase.containsKey(s) || !model.loadSlope.containsKey(s),
        )) {
      throw const FormatException('Mood trend model shapes do not match.');
    }
    return model;
  }

  /// good / neutral / heavy, or null for a mood the model doesn't know.
  String? stateOf(String mood) => stateOfMood[mood];

  /// Load in [0, 1]: base[state] + slope[state] * (intensity - 3) / 2.
  double? loadOf(String mood, int intensity) {
    final s = stateOf(mood);
    if (s == null) return null;
    final v = loadBase[s]! + loadSlope[s]! * (intensity - 3) / 2;
    return v.clamp(0.0, 1.0).toDouble();
  }

  /// Probabilities of the next state (in [states] order), given the person's
  /// states oldest first. Null when there is no history.
  List<double>? nextStateProbabilities(List<String> statesOldestFirst) {
    if (statesOldestFirst.isEmpty) return null;
    final idx = [for (final s in statesOldestFirst) states.indexOf(s)];
    if (idx.any((i) => i < 0)) {
      throw ArgumentError('Unknown state in $statesOldestFirst');
    }

    final today = idx.last;
    final counts = List<double>.filled(states.length, 0);
    for (var t = 0; t + 1 < idx.length; t++) {
      if (idx[t] == today) counts[idx[t + 1]] += 1;
    }
    final n = counts.fold(0.0, (a, b) => a + b);
    final prior = populationTransitions[today];
    return [
      for (var j = 0; j < states.length; j++)
        (counts[j] + alpha * prior[j]) / (n + alpha),
    ];
  }

  /// One-sided CUSUM on a personal EWMA baseline. The baseline starts as the
  /// mean of the first [warmup] loads and only moves while S is 0, so a rough
  /// patch can't quietly become the new normal. S resets after each alert.
  CusumResult cusum(List<double> loadsOldestFirst) {
    final x = loadsOldestFirst;
    final w = math.min(warmup, x.length);
    final s = List<double?>.filled(w, null, growable: true);
    final baseline = List<double?>.filled(w, null, growable: true);
    final alerts = <int>[];
    if (x.length <= warmup) {
      return CusumResult(s: s, baseline: baseline, alerts: alerts);
    }

    var mu = x.take(warmup).fold(0.0, (a, b) => a + b) / warmup;
    var sum = 0.0;
    for (var t = warmup; t < x.length; t++) {
      baseline.add(mu);
      sum = math.max(0.0, sum + x[t] - mu - k);
      s.add(sum);
      if (sum > h) {
        alerts.add(t);
        sum = 0.0;
      }
      if (sum == 0.0) mu = (1 - ewmaLambda) * mu + ewmaLambda * x[t];
    }
    return CusumResult(s: s, baseline: baseline, alerts: alerts);
  }

  /// Indices of the check-ins that pushed S up most in the run that ended in
  /// the latest alert, strongest first. Empty when there was no alert.
  List<int> explain(List<double> loadsOldestFirst, {int max = 3}) {
    final r = cusum(loadsOldestFirst);
    if (r.alerts.isEmpty) return const [];
    final end = r.alerts.last;
    var start = end;
    while (start - 1 >= warmup &&
        r.s[start - 1] != null &&
        r.s[start - 1]! > 0 &&
        !r.alerts.contains(start - 1)) {
      start--;
    }

    final contrib =
        [
          for (var i = start; i <= end; i++)
            (i: i, c: loadsOldestFirst[i] - r.baseline[i]! - k),
        ]..sort((a, b) {
          final byC = b.c.compareTo(a.c);
          return byC != 0 ? byC : a.i.compareTo(b.i);
        });
    return [
      for (final e in contrib)
        if (e.c > 0) e.i,
    ].take(max).toList();
  }

  /// True when an alert fired within the last [alertWindow] check-ins.
  bool isRoughPatch(List<double> loadsOldestFirst) {
    final alerts = cusum(loadsOldestFirst).alerts;
    return alerts.isNotEmpty &&
        alerts.last >= loadsOldestFirst.length - alertWindow;
  }
}
