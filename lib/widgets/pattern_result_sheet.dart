import 'package:flutter/material.dart';

import '../services/pattern_model.dart';
import '../services/pattern_service.dart';
import '../state/app_state.dart';
import '../theme/palette.dart';
import 'age_group_sheet.dart';
import 'common.dart';

/// Bottom sheet shown after a check-in with pattern cards: the pattern, why
/// the model chose it, "you're not alone" share with experiences common in
/// that pattern, matched tools, and a support link when needed.
/// Pops with the page the person chose, or null for Done.
class PatternResultSheet extends StatefulWidget {
  final PatternModel model;
  final PatternResult result;
  final Set<String> tapped;
  final String ageGroup;
  final bool showSupport;

  const PatternResultSheet({
    super.key,
    required this.model,
    required this.result,
    required this.tapped,
    this.ageGroup = PatternService.everyone,
    this.showSupport = false,
  });

  static Future<KPage?> show(
    BuildContext context, {
    required PatternModel model,
    required PatternResult result,
    required Set<String> tapped,
    String ageGroup = PatternService.everyone,
    bool showSupport = false,
  }) {
    return showModalBottomSheet<KPage>(
      context: context,
      isScrollControlled: true,
      backgroundColor: KPalette.of(context).sf,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => PatternResultSheet(
        model: model,
        result: result,
        tapped: tapped,
        ageGroup: ageGroup,
        showSupport: showSupport,
      ),
    );
  }

  @override
  State<PatternResultSheet> createState() => _PatternResultSheetState();
}

class _PatternResultSheetState extends State<PatternResultSheet> {
  late String _ageGroup = widget.ageGroup;

  Future<void> _changeAgeGroup() async {
    final group = await AgeGroupSheet.show(
      context,
      groups: widget.model.ageGroups,
      current: _ageGroup,
    );
    if (group == null) return;
    await PatternService.instance.setAgeGroup(group);
    if (mounted) setState(() => _ageGroup = group);
  }

  @override
  Widget build(BuildContext context) {
    final model = widget.model;
    final tapped = widget.tapped;
    final showSupport = widget.showSupport;
    final colors = KPalette.of(context);
    final r = widget.result;
    final suggestion = model.suggestions[r.pattern];
    final tools = PatternService.toolsFor(suggestion?.tools ?? const []);
    final byAge = model.oneInByAge[_ageGroup]?[r.pattern];
    final oneIn = byAge ?? model.oneIn[r.pattern];
    final ageLabel = AgeGroupSheet.label(_ageGroup);
    final who = byAge != null
        ? 'people aged $ageLabel in our data'
        : 'of the 34,000 people in our data';
    final title = r.confident
        ? r.pattern
        : 'Somewhere between ${r.pattern} and ${r.runnerUp}';

    final okay = r.pattern == 'Mostly okay';
    final reasons = model.explain(tapped, r);
    final common = model.alsoCommonFor(r.pattern, tapped);

    final muted = colors.ink.withValues(alpha: 0.75);
    final body = TextStyle(color: colors.ink, fontSize: 14, height: 1.4);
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
            Text('YOUR WEEK, AS A PATTERN',
                style: TextStyle(
                  color: colors.pr,
                  fontSize: 12,
                  letterSpacing: 0.8,
                  fontWeight: FontWeight.w700,
                )),
            const SizedBox(height: 6),
            H1(title),
            if (suggestion != null) Sub(suggestion.message),
            const SizedBox(height: 16),
            _WhyBox(
              model: model,
              result: r,
              reasons: reasons,
              tappedCount: tapped.length,
            ),
            if (oneIn != null) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: colors.soft,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.groups_rounded, color: colors.pr, size: 28),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            '${okay ? '' : "You're not alone. "}'
                            'About 1 in $oneIn $who had a week like this.',
                            style: body.copyWith(fontWeight: FontWeight.w600),
                          ),
                        ),
                      ],
                    ),
                    if (model.ageGroups.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(left: 40, top: 2),
                        child: InkWell(
                          onTap: _changeAgeGroup,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Text.rich(
                              TextSpan(children: [
                                TextSpan(
                                  text: byAge != null
                                      ? 'Comparing with people aged $ageLabel · '
                                      : 'Comparing with everyone · ',
                                ),
                                TextSpan(
                                  text: 'Change',
                                  style: TextStyle(
                                    color: colors.pr,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ]),
                              style: TextStyle(color: muted, fontSize: 12.5),
                            ),
                          ),
                        ),
                      ),
                    if (common.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Text(
                        okay
                            ? 'Even in steady weeks, people sometimes have:'
                            : 'Also common for people with this pattern:',
                        style: TextStyle(color: muted, fontSize: 12.5),
                      ),
                      const SizedBox(height: 6),
                      for (final a in common)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Row(
                            children: [
                              Expanded(child: Text(a.label, style: body)),
                              const SizedBox(width: 8),
                              Text(
                                a.inTen,
                                style: body.copyWith(
                                  color: colors.pr,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ],
                ),
              ),
            ],
            if (tools.isNotEmpty) ...[
              const SizedBox(height: 20),
              const CardTitle('Might help'),
              const SizedBox(height: 8),
              for (final t in tools)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () => Navigator.of(context).pop(t.destination),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          border: Border.all(color: colors.ln),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Row(
                          children: [
                            Icon(t.icon, color: colors.pr, size: 24),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(t.title,
                                      style: TextStyle(
                                        color: colors.ink,
                                        fontSize: 14,
                                        fontWeight: FontWeight.w700,
                                      )),
                                  const SizedBox(height: 2),
                                  Text(t.description,
                                      style: TextStyle(
                                        color: muted,
                                        fontSize: 12.5,
                                        height: 1.35,
                                      )),
                                ],
                              ),
                            ),
                            Icon(Icons.chevron_right_rounded, color: muted),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
            if (showSupport) ...[
              const SizedBox(height: 4),
              TextButton.icon(
                onPressed: () => Navigator.of(context).pop(KPage.safety),
                icon: const Icon(Icons.favorite_rounded, size: 18),
                label: const Text('Need someone now? See support options'),
              ),
            ],
            const SizedBox(height: 12),
            KButton('Done', () => Navigator.of(context).pop()),
            const SizedBox(height: 10),
            Text(
              'Based on 34,000 responses to the DASS-42 questionnaire. '
              'This describes a common pattern, not a diagnosis.',
              textAlign: TextAlign.center,
              style: TextStyle(color: muted, fontSize: 11.5, height: 1.4),
            ),
          ],
        ),
      ),
    );
  }
}

/// "Why this pattern": the cards that pushed hardest toward the result
/// (leave-one-out, see PatternModel.explain) and how closely the answers fit.
class _WhyBox extends StatelessWidget {
  final PatternModel model;
  final PatternResult result;
  final List<CardReason> reasons;
  final int tappedCount;

  const _WhyBox({
    required this.model,
    required this.result,
    required this.reasons,
    required this.tappedCount,
  });

  @override
  Widget build(BuildContext context) {
    final colors = KPalette.of(context);
    final muted = colors.ink.withValues(alpha: 0.75);
    final body = TextStyle(color: colors.ink, fontSize: 14, height: 1.4);
    final r = result;

    final String? sentence;
    if (reasons.isNotEmpty) {
      sentence = null;
    } else if (tappedCount == 0) {
      sentence = "You didn't mark any of the cards this week.";
    } else if (r.pattern == 'Mostly okay') {
      sentence = 'You marked $tappedCount of the ${model.cards.length} cards: '
          'few enough that your week still looks closest to Mostly okay.';
    } else {
      sentence = 'It comes from the mix of cards you marked, '
          'not one card in particular.';
    }

    final fits = [
      r.ranked.first,
      if (!r.confident && r.ranked.length > 1) r.ranked[1],
    ];

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        border: Border.all(color: colors.ln),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.lightbulb_outline_rounded, color: colors.pr, size: 20),
              const SizedBox(width: 8),
              Text('Why this pattern',
                  style: body.copyWith(fontWeight: FontWeight.w700)),
            ],
          ),
          const SizedBox(height: 8),
          if (sentence != null)
            Text(sentence, style: body)
          else ...[
            Text('These cards pointed to it most:',
                style: TextStyle(color: muted, fontSize: 12.5)),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final reason in reasons)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: colors.soft,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(reason.card.label,
                        style: TextStyle(color: colors.ink, fontSize: 13)),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 12),
          Text('How closely your answers fit',
              style: TextStyle(color: muted, fontSize: 12.5)),
          const SizedBox(height: 6),
          for (final f in fits)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: [
                  SizedBox(
                    width: 132,
                    child: Text(f.pattern,
                        style: TextStyle(color: colors.ink, fontSize: 12.5)),
                  ),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: f.p,
                        minHeight: 8,
                        backgroundColor: colors.ln,
                        valueColor: AlwaysStoppedAnimation(colors.pr),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 38,
                    child: Text('${(f.p * 100).round()}%',
                        textAlign: TextAlign.right,
                        style: TextStyle(
                          color: colors.ink,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        )),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
