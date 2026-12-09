import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../services/mood_trend_model.dart';
import '../services/mood_trend_service.dart';
import '../services/pattern_service.dart';
import '../services/recommendation_service.dart';
import '../state/app_state.dart';
import '../theme/palette.dart';
import 'common.dart';

/// "Your mood lately": the next-mood outlook from the personal Markov chain
/// and, when CUSUM flags a rough patch, a gentle note with tools. Shows
/// nothing until the person has enough check-ins.
///
/// Styled with KPalette and the same building blocks as the pattern result
/// sheet: white bordered cards, a soft green callout, chips and tool rows.
class MoodTrendCard extends StatefulWidget {
  const MoodTrendCard({super.key, required this.moodsNewestFirst});

  final List<Map<String, dynamic>> moodsNewestFirst;

  @override
  State<MoodTrendCard> createState() => _MoodTrendCardState();
}

class _MoodTrendCardState extends State<MoodTrendCard> {
  late final Future<MoodTrendModel?> _model = MoodTrendService.instance.load();

  static const _stateLabels = {
    'good': 'A good day',
    'neutral': 'Okay or tired',
    'heavy': 'A heavier day',
  };

  static const _todayPhrase = {
    'good': 'a good day',
    'neutral': 'an okay or tired day',
    'heavy': 'a heavier day',
  };

  static const _monthNames = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  /// Lead-in for the outlook, worded from the latest check-in's real date.
  String _outlookLead(MoodTrendSummary s) {
    final kind = _todayPhrase[s.lastState] ?? 'a day';
    final when = switch (s.daysSinceLast) {
      0 => 'like today',
      1 => 'like yesterday',
      _ => 'like your last check-in (${_shortDate(s.lastCheckin)})',
    };
    return 'After $kind $when, your next check-in has tended to be:';
  }

  String _shortDate(Object? ts) {
    final DateTime d;
    if (ts is Timestamp) {
      d = ts.toDate().toLocal();
    } else if (ts is DateTime) {
      d = ts.toLocal();
    } else {
      return 'recently';
    }
    return '${d.day} ${_monthNames[d.month - 1]}';
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<MoodTrendModel?>(
      future: _model,
      builder: (context, snap) {
        final model = snap.data;
        if (model == null) return const SizedBox.shrink();
        final summary = MoodTrendService.summarize(
          model,
          // Same window the service uses for Gemini context.
          widget.moodsNewestFirst.take(MoodTrendService.historyLimit).toList(),
        );
        if (summary == null) return const SizedBox.shrink();
        return _content(context, model, summary);
      },
    );
  }

  Widget _content(
    BuildContext context,
    MoodTrendModel model,
    MoodTrendSummary s,
  ) {
    final p = KPalette.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 28),
        Text(
          'Your mood lately',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: p.ink,
          ),
        ),
        const SizedBox(height: 4),
        Sub('Compared with your own usual, from ${s.days} days '
            'of check-ins (the latest one each day).'),
        if (s.roughPatch) ...[
          const SizedBox(height: 12),
          _roughPatch(context, s),
        ],
        const SizedBox(height: 12),
        _outlook(context, model, s),
      ],
    );
  }

  /// White bordered card, like KCard but without its top margin.
  Widget _card(KPalette p, Widget child) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: p.sf,
          border: Border.all(color: p.ln),
          borderRadius: BorderRadius.circular(16),
        ),
        child: child,
      );

  Widget _outlook(
      BuildContext context, MoodTrendModel model, MoodTrendSummary s) {
    final p = KPalette.of(context);
    final muted = p.ink.withValues(alpha: 0.75);

    return _card(
      p,
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.insights_rounded, color: p.pr, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'What usually comes next for you',
                  style: TextStyle(
                    color: p.ink,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            _outlookLead(s),
            style: TextStyle(color: muted, fontSize: 12.5, height: 1.35),
          ),
          const SizedBox(height: 10),
          for (final state in model.states)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: [
                  SizedBox(
                    width: 112,
                    child: Text(
                      _stateLabels[state] ?? state,
                      style: TextStyle(color: p.ink, fontSize: 12.5),
                    ),
                  ),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: s.next[state] ?? 0,
                        minHeight: 8,
                        backgroundColor: p.ln,
                        valueColor: AlwaysStoppedAnimation(p.pr),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 38,
                    child: Text(
                      '${((s.next[state] ?? 0) * 100).round()}%',
                      textAlign: TextAlign.right,
                      style: TextStyle(
                        color: p.ink,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 4),
          Text(
            'A pattern from your past check-ins, not a forecast.',
            style: TextStyle(color: muted, fontSize: 11.5, height: 1.4),
          ),
        ],
      ),
    );
  }

  Widget _roughPatch(BuildContext context, MoodTrendSummary s) {
    final p = KPalette.of(context);
    final muted = p.ink.withValues(alpha: 0.75);
    final body = TextStyle(color: p.ink, fontSize: 14, height: 1.4);
    final tools =
        PatternService.toolsFor(const ['breathing', 'journal', 'kasama']);
    final reasons = [
      for (final i in s.reasons)
        '${widget.moodsNewestFirst[i]['mood']} · '
            '${_shortDate(widget.moodsNewestFirst[i]['createdAt'])}',
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: p.soft,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.cloud_outlined, color: p.pr, size: 28),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Things have felt heavier than usual lately',
                          style: body.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'That happens to everyone. Be gentle with yourself.',
                          style: body,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (reasons.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  'These check-ins weighed on it most:',
                  style: TextStyle(color: muted, fontSize: 12.5),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final r in reasons)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: p.sf,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          r,
                          style: TextStyle(color: p.ink, fontSize: 13),
                        ),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
        if (tools.isNotEmpty) ...[
          const SizedBox(height: 16),
          const CardTitle('Might help'),
          const SizedBox(height: 8),
          for (final t in tools) _toolRow(p, muted, t),
        ],
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () => AppRouter.instance.go(KPage.safety),
            icon: const Icon(Icons.favorite_rounded, size: 18),
            label: const Text('Need someone now? See support options'),
          ),
        ),
      ],
    );
  }

  /// Same outlined row as the "Might help" tools in the pattern result sheet.
  Widget _toolRow(KPalette p, Color muted, WellnessRecommendation t) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: p.sf,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => AppRouter.instance.go(t.destination),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              border: Border.all(color: p.ln),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                Icon(t.icon, color: p.pr, size: 24),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        t.title,
                        style: TextStyle(
                          color: p.ink,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        t.description,
                        style: TextStyle(
                          color: muted,
                          fontSize: 12.5,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right_rounded, color: muted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
