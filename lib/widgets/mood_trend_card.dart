import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../services/mood_trend_model.dart';
import '../services/mood_trend_service.dart';
import '../services/pattern_service.dart';
import '../state/app_state.dart';

/// "Your mood lately": the next-mood outlook from the personal Markov chain
/// and, when CUSUM flags a rough patch, a gentle note with tools. Shows
/// nothing until the person has enough check-ins.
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
    'neutral': 'An okay or tired day',
    'heavy': 'A heavier day',
  };

  static const _monthNames = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  String _shortDate(Object? ts) {
    if (ts is! Timestamp) return 'recently';
    final d = ts.toDate().toLocal();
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
    final cs = Theme.of(context).colorScheme;
    final colors = {
      'good': Colors.teal,
      'neutral': Colors.blueGrey,
      'heavy': Colors.deepPurple,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 28),
        Text(
          'Your mood lately',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: cs.onSurface,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Compared with your own usual, from your last ${s.checkins} check-ins.',
          style: TextStyle(fontSize: 14, color: cs.onSurfaceVariant),
        ),
        const SizedBox(height: 12),
        if (s.roughPatch) ...[
          _roughPatch(context, s),
          const SizedBox(height: 12),
        ],
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: cs.surfaceContainerLow,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: cs.outlineVariant),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'After a day like today, what usually comes next for you',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: cs.onSurface,
                ),
              ),
              const SizedBox(height: 12),
              for (final state in model.states) ...[
                Row(
                  children: [
                    SizedBox(
                      width: 150,
                      child: Text(
                        _stateLabels[state] ?? state,
                        style: TextStyle(fontSize: 14, color: cs.onSurface),
                      ),
                    ),
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: LinearProgressIndicator(
                          value: s.next[state] ?? 0,
                          minHeight: 10,
                          backgroundColor: cs.outlineVariant,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            colors[state] ?? cs.primary,
                          ),
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 48,
                      child: Text(
                        '${((s.next[state] ?? 0) * 100).round()}%',
                        textAlign: TextAlign.right,
                        style: TextStyle(
                          fontSize: 14,
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
              ],
              Text(
                'A pattern from your past check-ins, not a forecast.',
                style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _roughPatch(BuildContext context, MoodTrendSummary s) {
    final cs = Theme.of(context).colorScheme;
    final tools = PatternService.toolsFor(const [
      'breathing',
      'journal',
      'kasama',
    ]);
    final reasons = [
      for (final i in s.reasons)
        '${widget.moodsNewestFirst[i]['mood']} · '
            '${_shortDate(widget.moodsNewestFirst[i]['createdAt'])}',
    ];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cs.primaryContainer.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: cs.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.cloud_outlined, color: cs.primary, size: 26),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Things have felt heavier than usual for you lately',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: cs.onSurface,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'That happens to everyone. Be gentle with yourself; '
            'one of these might help a little.',
            style: TextStyle(fontSize: 14, height: 1.4, color: cs.onSurface),
          ),
          if (reasons.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              'Mostly from: ${reasons.join(', ')}',
              style: TextStyle(fontSize: 13, color: cs.onSurfaceVariant),
            ),
          ],
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final t in tools)
                ActionChip(
                  avatar: Icon(t.icon, size: 18),
                  label: Text(t.title),
                  onPressed: () => AppRouter.instance.go(t.destination),
                ),
            ],
          ),
          const SizedBox(height: 10),
          TextButton.icon(
            onPressed: () => AppRouter.instance.go(KPage.safety),
            icon: const Icon(Icons.health_and_safety_outlined, size: 18),
            label: const Text('Need someone now? Open Safety'),
          ),
        ],
      ),
    );
  }
}
