import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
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
    ) as Map<String, dynamic>,
  );
  final cases = jsonDecode(
    File(
      'test/fixtures/kalma_mood_trend_parity_cases.json',
    ).readAsStringSync(),
  ) as List;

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
        expect(
            r.alerts,
            [
              for (final a in c['expected_alerts'] as List) a,
            ],
            reason: why);
        expect(
            model.explain(loads),
            [
              for (final a in c['expected_explain'] as List) a,
            ],
            reason: why);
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
    // A fixed "now" so the date logic is reproducible.
    final now = DateTime(2026, 12, 9, 20);

    /// One saved record, [daysAgo] calendar days before [now], at [hour].
    Map<String, dynamic> m(
      String mood,
      int intensity,
      int daysAgo, {
      int hour = 12,
    }) =>
        {
          'mood': mood,
          'intensity': intensity,
          'createdAt': Timestamp.fromDate(
            DateTime(now.year, now.month, now.day - daysAgo, hour),
          ),
        };

    /// One record per day for [moodsOldestFirst], the last one [endDaysAgo]
    /// days ago, returned newest first (Firestore order).
    List<Map<String, dynamic>> daily(
      List<(String, int)> moodsOldestFirst, {
      int endDaysAgo = 0,
    }) {
      final n = moodsOldestFirst.length;
      return [
        for (var k = n - 1; k >= 0; k--)
          m(
            moodsOldestFirst[k].$1,
            moodsOldestFirst[k].$2,
            endDaysAgo + (n - 1 - k),
          ),
      ];
    }

    final good10 = List.filled(10, ('Happy', 4));
    final heavy5 = List.filled(5, ('Overwhelmed', 5));

    test('hidden below the minimum number of days', () {
      final few = daily(List.filled(model.minCheckins - 1, ('Calm', 3)));
      expect(MoodTrendService.summarize(model, few, now: now), isNull);
    });

    test('skips unknown moods and missing intensity', () {
      final moods = [
        {'mood': 'Confused', 'intensity': 3},
        {'mood': 'Calm'},
        ...daily(List.filled(model.minCheckins, ('Calm', 3))),
      ];
      final s = MoodTrendService.summarize(model, moods, now: now)!;
      expect(s.days, model.minCheckins);
      expect(s.lastState, 'good');
      expect(s.roughPatch, isFalse);
    });

    test('flags a rough patch and points at the newest heavy check-ins', () {
      final moods = daily([...good10, ...heavy5]);
      final s = MoodTrendService.summarize(model, moods, now: now)!;
      expect(s.roughPatch, isTrue);
      expect(s.lastState, 'heavy');
      expect(s.daysSinceLast, 0);
      expect(s.reasons, isNotEmpty);
      for (final i in s.reasons) {
        expect(moods[i]['mood'], 'Overwhelmed');
      }
      expect(s.next.values.reduce((a, b) => a + b), closeTo(1, 1e-9));
    });

    group('one check-in per day (as in the notebook)', () {
      test('many heavy check-ins on one day count as one day', () {
        final moods = [
          for (var h = 19; h >= 15; h--) m('Overwhelmed', 5, 0, hour: h),
          ...daily(good10, endDaysAgo: 1),
        ];
        final s = MoodTrendService.summarize(model, moods, now: now)!;
        expect(s.days, 11);
        expect(s.lastState, 'heavy');
        expect(s.roughPatch, isFalse);
      });

      test('a full day of check-ins alone never reaches the minimum', () {
        final moods = [
          for (var h = 20; h >= 8; h--) m('Overwhelmed', 5, 0, hour: h),
        ];
        expect(MoodTrendService.summarize(model, moods, now: now), isNull);
      });

      test('the latest check-in of a day is the one that counts', () {
        final moods = [
          m('Happy', 4, 0, hour: 18), // latest today
          m('Sad', 5, 0, hour: 9),
          ...daily(good10, endDaysAgo: 1),
        ];
        final s = MoodTrendService.summarize(model, moods, now: now)!;
        expect(s.days, 11);
        expect(s.lastState, 'good');
      });

      test('reasons point at the kept record, not same-day extras', () {
        // Heavy evenings with a lighter morning check-in on the same days.
        final moods = <Map<String, dynamic>>[];
        for (var d = 0; d < 5; d++) {
          moods
            ..add(m('Overwhelmed', 5, d, hour: 20))
            ..add(m('Happy', 4, d, hour: 8));
        }
        moods.addAll(daily(good10, endDaysAgo: 5));
        final s = MoodTrendService.summarize(model, moods, now: now)!;
        expect(s.days, 15);
        expect(s.roughPatch, isTrue);
        expect(s.reasons, isNotEmpty);
        for (final i in s.reasons) {
          expect(moods[i]['mood'], 'Overwhelmed');
        }
      });

      test('a record still waiting for its server date counts as now', () {
        final moods = [
          {'mood': 'Sad', 'intensity': 5}, // pending serverTimestamp
          m('Happy', 4, 0, hour: 9),
          ...daily(good10, endDaysAgo: 1),
        ];
        final s = MoodTrendService.summarize(model, moods, now: now)!;
        expect(s.days, 11);
        expect(s.lastState, 'heavy');
      });
    });

    group('dates, not check-in counts, decide recency', () {
      test('an old alert is gone after a long break', () {
        final moods = daily([...good10, ...heavy5], endDaysAgo: 26);
        final s = MoodTrendService.summarize(model, moods, now: now)!;
        expect(s.roughPatch, isFalse);
        expect(s.reasons, isEmpty);
        expect(s.daysSinceLast, 26);

        // The same history, seen on the day of the last check-in, is a rough patch.
        final then = DateTime(now.year, now.month, now.day - 26, 21);
        expect(
          MoodTrendService.summarize(model, moods, now: then)!.roughPatch,
          isTrue,
        );
      });

      test('alerts expire after ${MoodTrendService.alertMaxAgeDays} days', () {
        final s = MoodTrendService.summarize(
            model, daily([...good10, ...heavy5]),
            now: now)!;
        final alertDaysAgo = s.daysSinceLast; // alert sits within the heavy run
        expect(s.roughPatch, isTrue);
        expect(alertDaysAgo, 0);

        bool roughWhenLastWas(int daysAgo) => MoodTrendService.summarize(
              model,
              daily([...good10, ...heavy5], endDaysAgo: daysAgo),
              now: now,
            )!
                .roughPatch;

        // Which day the alert fires on, counted back from the last day.
        final loads = [
          for (final (mood, i) in [...good10, ...heavy5])
            model.loadOf(mood, i)!,
        ];
        final alertAt = model.cusum(loads).alerts.last;
        final alertBeforeLast = loads.length - 1 - alertAt;

        // Still shown on the last allowed day, gone the day after.
        final lastFresh =
            MoodTrendService.alertMaxAgeDays - 1 - alertBeforeLast;
        expect(lastFresh, greaterThanOrEqualTo(0));
        expect(roughWhenLastWas(lastFresh), isTrue);
        expect(roughWhenLastWas(lastFresh + 1), isFalse);
      });

      test('reports how long ago the last check-in was', () {
        final moods = daily(good10, endDaysAgo: 3);
        final s = MoodTrendService.summarize(model, moods, now: now)!;
        expect(s.daysSinceLast, 3);
        expect(s.lastCheckin.day, now.day - 3);
      });
    });
  });
}
