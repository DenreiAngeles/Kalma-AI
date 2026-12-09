import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kalma/pages/mood_checkin_page.dart';
import 'package:kalma/services/pattern_service.dart';
import 'package:kalma/state/app_state.dart';
import 'package:kalma/theme/palette.dart';
import 'package:kalma/widgets/pattern_result_sheet.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> tapText(WidgetTester tester, String text) async {
  final target = find.text(text);
  await tester.ensureVisible(target);
  await tester.tap(target);
  await tester.pump();
}

void main() {
  for (final flow in ['safety', 'regular', 'pattern']) {
    testWidgets('$flow check-in with a controlled mood save', (tester) async {
      final model = await tester.runAsync(PatternService.instance.load);
      expect(model, isNotNull);
      SharedPreferences.setMockInitialValues({
        PatternService.ageGroupKey: PatternService.everyone,
      });
      final router = AppRouter.instance;
      router.go(KPage.moodCheckin);
      addTearDown(() => router.go(KPage.welcome));
      final save = Completer<void>();
      Map<String, dynamic>? savedFields;

      await tester.pumpWidget(MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: ListenableBuilder(
            listenable: router,
            builder: (context, child) => router.current == KPage.moodCheckin
                ? SingleChildScrollView(
                    child: MoodCheckinPage(
                      saveMood: (
                          {required mood,
                          required intensity,
                          required note,
                          required extra}) {
                        savedFields = extra;
                        return save.future;
                      },
                    ),
                  )
                : Text(router.current.name),
          ),
        ),
      ));
      await tester.pumpAndSettle();
      await tapText(tester, 'Happy');
      await tester.pumpAndSettle();
      if (flow == 'safety') {
        await tapText(tester, model!.safetyCards.first.label);
      } else if (flow == 'pattern') {
        await tapText(tester, 'Felt sad and down');
      }
      await tapText(tester, 'Save check-in');

      if (flow == 'safety') {
        expect(savedFields, isEmpty);
        expect(router.current, KPage.safety);
        expect(find.byType(MoodCheckinPage), findsNothing);
        save.completeError(StateError('Simulated mood save failure'));
        await tester.pumpAndSettle();
        expect(router.current, KPage.safety);
        expect(find.text('Your mood check-in could not be saved.'),
            findsOneWidget);
      } else {
        expect(router.current, KPage.moodCheckin);
        save.complete();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        if (flow == 'regular') {
          expect(savedFields, isEmpty);
          expect(router.current, KPage.home);
        } else {
          expect(savedFields, contains('pattern'));
          expect(find.byType(PatternResultSheet), findsOneWidget);
        }
      }
    });
  }
}
