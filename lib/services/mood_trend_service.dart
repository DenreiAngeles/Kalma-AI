import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'mood_trend_model.dart';
import 'wellness_service.dart';

/// What the history page and Gemini get from the mood trend model.
class MoodTrendSummary {
  const MoodTrendSummary({
    required this.checkins,
    required this.today,
    required this.next,
    required this.roughPatch,
    required this.reasons,
  });

  /// How many check-ins the summary is based on.
  final int checkins;

  /// State of the latest check-in (good / neutral / heavy).
  final String today;

  /// Probability of each state coming next, e.g. {'good': 0.5, ...}.
  final Map<String, double> next;

  /// An alert fired within the model's alert window.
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

  /// Summary from mood records, newest first (as Firestore returns them).
  /// Records with an unknown mood or no intensity are skipped. Returns null
  /// below the model's minimum number of check-ins.
  static MoodTrendSummary? summarize(
    MoodTrendModel model,
    List<Map<String, dynamic>> moodsNewestFirst,
  ) {
    // Oldest first, keeping each record's position in the newest-first list.
    final kept = <({int index, String state, double load})>[];
    for (var i = moodsNewestFirst.length - 1; i >= 0; i--) {
      final m = moodsNewestFirst[i];
      final mood = m['mood'];
      final intensity = m['intensity'];
      if (mood is! String || intensity is! num) continue;
      final load = model.loadOf(mood, intensity.toInt());
      if (load == null) continue;
      kept.add((index: i, state: model.stateOf(mood)!, load: load));
    }
    if (kept.length < model.minCheckins) return null;

    final states = [for (final c in kept) c.state];
    final loads = [for (final c in kept) c.load];
    final probs = model.nextStateProbabilities(states)!;
    final roughPatch = model.isRoughPatch(loads);

    return MoodTrendSummary(
      checkins: kept.length,
      today: states.last,
      next: {
        for (var j = 0; j < model.states.length; j++) model.states[j]: probs[j],
      },
      roughPatch: roughPatch,
      reasons: roughPatch
          ? [for (final i in model.explain(loads)) kept[i].index]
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
