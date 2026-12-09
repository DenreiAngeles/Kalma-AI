import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kalma/services/mood_trend_model.dart';
import 'package:kalma/services/mood_trend_service.dart';

/// Checks that the Dart mood trend model gives the same answers as the
/// Python code it was exported from (cases generated in
/// analysis/04_mood_trends.ipynb).
void main() {
  final model = MoodTrendModel.fromJson(
    jsonDecode(
          File('assets/models/kalma_mood_trend_model.json').readAsStringSync(),
        )
        as Map<String, dynamic>,
  );
  final cases =
      jsonDecode(
            File(
              'test/fixtures/kalma_mood_trend_parity_cases.json',
            ).readAsStringSync(),
          )
          as List;

  group('Mood trend model matches Python', () {
    test('loads 3 states and all 9 Kalma moods', () {
      expect(model.states, ['good', 'neutral', 'heavy']);
      expect(model.stateOfMood.keys, hasLength(9));
      for (final row in model.populationTransitions) {
        expect(row.reduce((a, b) => a + b), closeTo(1, 1e-4));
      }
    });

    test('all ${cases.length} parity cases match', () {
      for (final c in cases) {
        final checkins = [
          for (final m in c['checkins'] as List)
            MoodCheckin(m['mood'] as String, (m['intensity'] as num).toInt()),
        ];
        final why = 'case with ${checkins.length} check-ins';

        final loads = [
          for (final m in checkins) model.loadOf(m.mood, m.intensity)!,
        ];
        final expectedLoads = c['expected_loads'] as List;
        for (var i = 0; i < loads.length; i++) {
          expect(
            loads[i],
            closeTo((expectedLoads[i] as num).toDouble(), 1e-6),
            reason: why,
          );
        }

        final next = model.nextStateProbabilities([
          for (final m in checkins) model.stateOf(m.mood)!,
        ]);
        final expectedNext = c['expected_next'] as List?;
        if (expectedNext == null) {
          expect(next, isNull, reason: why);
        } else {
          for (var j = 0; j < next!.length; j++) {
            expect(
              next[j],
              closeTo((expectedNext[j] as num).toDouble(), 1e-4),
              reason: why,
            );
          }
        }

        final r = model.cusum(loads);
        final expectedS = c['expected_cusum'] as List;
        expect(r.s, hasLength(expectedS.length), reason: why);
        for (var i = 0; i < r.s.length; i++) {
          if (expectedS[i] == null) {
            expect(r.s[i], isNull, reason: why);
          } else {
            expect(
              r.s[i],
              closeTo((expectedS[i] as num).toDouble(), 1e-4),
              reason: '$why, S at $i',
            );
          }
        }
        expect(r.alerts, [
          for (final a in c['expected_alerts'] as List) a,
        ], reason: why);
        expect(model.explain(loads), [
          for (final a in c['expected_explain'] as List) a,
        ], reason: why);
      }
    });
  });

  group('Edge cases', () {
    test('unknown mood has no state or load', () {
      expect(model.stateOf('Confused'), isNull);
      expect(model.loadOf('Confused', 3), isNull);
    });

    test('empty history gives no outlook and no alerts', () {
      expect(model.nextStateProbabilities(const []), isNull);
      final r = model.cusum(const []);
      expect(r.s, isEmpty);
      expect(r.alerts, isEmpty);
      expect(model.explain(const []), isEmpty);
    });

    test('a single check-in falls back to the population prior', () {
      expect(
        model.nextStateProbabilities(['heavy']),
        model.populationTransitions[2],
      );
    });

    test('loads stay within 0 and 1', () {
      for (final mood in model.stateOfMood.keys) {
        for (var i = 1; i <= 5; i++) {
          expect(model.loadOf(mood, i), inInclusiveRange(0, 1));
        }
      }
    });

    test('a sudden heavy stretch after good days is a rough patch', () {
      final loads = [
        ...List.filled(10, model.loadOf('Happy', 4)!),
        ...List.filled(5, model.loadOf('Overwhelmed', 5)!),
      ];
      expect(model.isRoughPatch(loads), isTrue);
      expect(model.isRoughPatch(loads.take(10).toList()), isFalse);
    });
  });

  group('Service summary', () {
    // Firestore order: newest first.
    Map<String, dynamic> m(String mood, int intensity) => {
      'mood': mood,
      'intensity': intensity,
    };

    test('hidden below the minimum number of check-ins', () {
      final few = List.generate(model.minCheckins - 1, (_) => m('Calm', 3));
      expect(MoodTrendService.summarize(model, few), isNull);
    });

    test('skips unknown moods and missing intensity', () {
      final moods = [
        {'mood': 'Confused', 'intensity': 3},
        {'mood': 'Calm'},
        ...List.generate(model.minCheckins, (_) => m('Calm', 3)),
      ];
      final s = MoodTrendService.summarize(model, moods)!;
      expect(s.checkins, model.minCheckins);
      expect(s.today, 'good');
      expect(s.roughPatch, isFalse);
    });

    test('flags a rough patch and points at the newest heavy check-ins', () {
      final moods = [
        ...List.generate(5, (_) => m('Overwhelmed', 5)), // newest
        ...List.generate(10, (_) => m('Happy', 4)), // oldest
      ];
      final s = MoodTrendService.summarize(model, moods)!;
      expect(s.roughPatch, isTrue);
      expect(s.today, 'heavy');
      expect(s.reasons, isNotEmpty);
      for (final i in s.reasons) {
        expect(moods[i]['mood'], 'Overwhelmed');
      }
      expect(s.next.values.reduce((a, b) => a + b), closeTo(1, 1e-9));
    });
  });
}
