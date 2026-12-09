import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kalma/services/mood_trend_service.dart';
import 'package:kalma/theme/palette.dart';
import 'package:kalma/widgets/mood_trend_card.dart';

Map<String, dynamic> checkIn(DateTime date, {bool heavy = false}) => {
      'createdAt': date,
      'mood': heavy ? 'Overwhelmed' : 'Calm',
      'intensity': heavy ? 5 : 3,
    };

Future<void> showCard(
  WidgetTester tester,
  List<Map<String, dynamic>> records,
) async {
  final model = await tester.runAsync(MoodTrendService.instance.load);
  expect(model, isNotNull);
  await tester.pumpWidget(MaterialApp(
    theme: AppTheme.light(),
    home: Scaffold(
      body: SingleChildScrollView(
        child: MoodTrendCard(moodsNewestFirst: records),
      ),
    ),
  ));
  await tester.pumpAndSettle();
}

void main() {
  final now = DateTime.now();
  DateTime day(int daysAgo, [int hour = 12]) =>
      DateTime(now.year, now.month, now.day - daysAgo, hour);

  testWidgets('same-day check-ins keep the mood trend card hidden',
      (tester) async {
    await showCard(tester, [
      for (var hour = 15; hour >= 6; hour--) checkIn(day(0, hour)),
    ]);

    expect(find.text('Your mood lately'), findsNothing);
  });

  testWidgets('enough days show an outlook dated to the last check-in',
      (tester) async {
    await showCard(tester, [
      for (var age = 1; age <= 10; age++) checkIn(day(age)),
    ]);

    expect(find.text('Your mood lately'), findsOneWidget);
    expect(find.textContaining('like yesterday'), findsOneWidget);
    expect(
        find.text('Things have felt heavier than usual lately'), findsNothing);
  });

  testWidgets('a recent rough patch is visible and an expired one is hidden',
      (tester) async {
    List<Map<String, dynamic>> history(int shift) => [
          for (var age = 0; age < 15; age++)
            checkIn(day(age + shift), heavy: age < 5),
        ];
    final alert = find.text('Things have felt heavier than usual lately');

    await showCard(tester, history(0));
    expect(alert, findsOneWidget);

    await showCard(tester, history(MoodTrendService.alertMaxAgeDays));
    expect(alert, findsNothing);
    expect(find.textContaining('like your last check-in'), findsOneWidget);
  });
}
