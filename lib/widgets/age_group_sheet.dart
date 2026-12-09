import 'package:flutter/material.dart';

import '../services/pattern_service.dart';
import '../theme/palette.dart';
import 'common.dart';

/// Asks for an age group so "you're not alone" can compare the person with
/// people their age. Asked once (after the first check-in with cards); the
/// answer stays on the phone. Pops with an age group, or
/// [PatternService.everyone] for "Prefer not to say" / "Everyone".
class AgeGroupSheet extends StatelessWidget {
  final List<String> groups;
  final String? current;
  final bool firstTime;

  const AgeGroupSheet({
    super.key,
    required this.groups,
    this.current,
    this.firstTime = false,
  });

  static Future<String?> show(
    BuildContext context, {
    required List<String> groups,
    String? current,
    bool firstTime = false,
  }) {
    return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: KPalette.of(context).sf,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => AgeGroupSheet(
        groups: groups,
        current: current,
        firstTime: firstTime,
      ),
    );
  }

  /// "13–17" -> "13–17", "35+" -> "35 and over".
  static String label(String group) => group.endsWith('+')
      ? '${group.substring(0, group.length - 1)} and over'
      : group;

  @override
  Widget build(BuildContext context) {
    final colors = KPalette.of(context);
    final muted = colors.ink.withValues(alpha: 0.75);

    Widget option(String value, String text) {
      final selected = value == current;
      return Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () => Navigator.of(context).pop(value),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
              decoration: BoxDecoration(
                color: selected ? colors.soft : null,
                border: Border.all(color: selected ? colors.pr : colors.ln),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(text,
                        style: TextStyle(
                          color: colors.ink,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        )),
                  ),
                  if (selected)
                    Icon(Icons.check_rounded, color: colors.pr, size: 20),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: colors.ln,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            H1(firstTime ? 'One quick question' : 'Compare with'),
            const SizedBox(height: 4),
            Text(
              firstTime
                  ? 'Which age group are you in? Kalma uses it only to compare '
                      'your week with people your age. We only ask once, and '
                      'it stays on this phone.'
                  : 'Choose who Kalma compares your week with. '
                      'This stays on this phone.',
              style: TextStyle(color: muted, fontSize: 14, height: 1.4),
            ),
            const SizedBox(height: 16),
            for (final g in groups) option(g, label(g)),
            option(PatternService.everyone,
                firstTime ? 'Prefer not to say' : 'Everyone'),
          ],
        ),
      ),
    );
  }
}
