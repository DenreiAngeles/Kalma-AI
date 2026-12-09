import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'mood_trend_model.dart';
import 'wellness_service.dart';

/// What the history page and Gemini get from the mood trend model.
class MoodTrendSummary {
  const MoodTrendSummary({
    required this.days,
    required this.lastState,
    required this.lastCheckin,
    required this.daysSinceLast,
    required this.next,
    required this.roughPatch,
    required this.reasons,
  });

  /// How many days with a check-in the summary is based on (one check-in,
  /// the latest, per local calendar day).
  final int days;

  /// State of the latest check-in (good / neutral / heavy).
  final String lastState;

  /// Local time of the latest check-in.
  final DateTime lastCheckin;

  /// Calendar days from the latest check-in to now (0 = today).
  final int daysSinceLast;

  /// Probability of each state coming next, e.g. {'good': 0.5, ...}.
  final Map<String, double> next;

  /// An alert fired on one of the last [MoodTrendModel.alertWindow] days with
  /// a check-in, and no more than [MoodTrendService.alertMaxAgeDays] calendar
  /// days ago.
  final bool roughPatch;

  /// The check-ins that added most to the alert, newest-first indices into
  /// the records given to [MoodTrendService.summarize]. Empty when there is
  /// no rough patch.
  final List<int> reasons;
}

/// App-side glue for the mood trend model: loads the bundled model and turns
/// saved mood records into a summary. Everything runs on the phone; Gemini
/// only ever receives a one-line label.
class MoodTrendService {
  MoodTrendService._();
  static final MoodTrendService instance = MoodTrendService._();

  static const String assetPath = 'assets/models/kalma_mood_trend_model.json';
  static const int historyLimit = 60;

  /// A rough-patch alert stops showing once it is this many calendar days
  /// old, so a person who takes a break doesn't come back to an old alert.
  static const int alertMaxAgeDays = 7;

  MoodTrendModel? _model;

  Future<MoodTrendModel?> load() async {
    if (_model != null) return _model;
    try {
      final raw = await rootBundle.loadString(assetPath);
      _model = MoodTrendModel.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (e) {
      debugPrint('Mood trend model load error: $e');
    }
    return _model;
  }

  static DateTime? _dateOf(Object? v) => switch (v) {
        Timestamp t => t.toDate(),
        DateTime d => d,
        _ => null,
      };

  /// Calendar day as a UTC date, so day differences ignore daylight saving.
  static DateTime _day(DateTime local) =>
      DateTime.utc(local.year, local.month, local.day);

  /// Summary from mood records, newest first (as Firestore returns them).
  ///
  /// The model was trained and tuned on **one check-in per day** (the last
  /// one of each day, see analysis/04_mood_trends.ipynb), so the records are
  /// reduced the same way: the latest valid check-in per local calendar day.
  /// Records with an unknown mood or no intensity are skipped. A record
  /// without a date yet (a pending server timestamp) counts as now.
  /// Returns null below the model's minimum number of days.
  static MoodTrendSummary? summarize(
    MoodTrendModel model,
    List<Map<String, dynamic>> moodsNewestFirst, {
    DateTime? now,
  }) {
    final clock = (now ?? DateTime.now()).toLocal();

    // Newest first; the first valid record seen for a day is that day's latest.
    final seen = <DateTime>{};
    final newestFirst =
        <({int index, String state, double load, DateTime at})>[];
    for (var i = 0; i < moodsNewestFirst.length; i++) {
      final m = moodsNewestFirst[i];
      final mood = m['mood'];
      final intensity = m['intensity'];
      if (mood is! String || intensity is! num) continue;
      final load = model.loadOf(mood, intensity.toInt());
      if (load == null) continue;
      final at = (_dateOf(m['createdAt']) ?? clock).toLocal();
      if (!seen.add(_day(at))) continue;
      newestFirst
          .add((index: i, state: model.stateOf(mood)!, load: load, at: at));
    }
    if (newestFirst.length < model.minCheckins) return null;

    final daily = newestFirst.reversed.toList(); // oldest first
    final states = [for (final c in daily) c.state];
    final loads = [for (final c in daily) c.load];
    final probs = model.nextStateProbabilities(states)!;

    final alerts = model.cusum(loads).alerts;
    final today = _day(clock);
    final roughPatch = alerts.isNotEmpty &&
        alerts.last >= daily.length - model.alertWindow &&
        today.difference(_day(daily[alerts.last].at)).inDays < alertMaxAgeDays;

    final last = daily.last;
    return MoodTrendSummary(
      days: daily.length,
      lastState: last.state,
      lastCheckin: last.at,
      daysSinceLast: today.difference(_day(last.at)).inDays,
      next: {
        for (var j = 0; j < model.states.length; j++) model.states[j]: probs[j],
      },
      roughPatch: roughPatch,
      reasons: roughPatch
          ? [for (final i in model.explain(loads)) daily[i].index]
          : const [],
    );
  }

  Future<MoodTrendSummary?> current() async {
    final model = await load();
    if (model == null) return null;
    final moods = await WellnessService.instance.recentMoods(
      limit: historyLimit,
    );
    return summarize(model, moods);
  }

  /// Short, label-only context for Gemini. Null when there isn't enough
  /// history. Never includes the moods, notes or scores themselves.
  Future<String?> contextForAi() async {
    try {
      final s = await current();
      if (s == null) return null;
      return s.roughPatch
          ? 'Recent mood check-ins have been heavier than this person\'s own '
              'usual (an on-device trend signal, not a diagnosis).'
          : 'Recent mood check-ins are around this person\'s own usual.';
    } catch (e) {
      debugPrint('Mood trend context error: $e');
      return null;
    }
  }
}
