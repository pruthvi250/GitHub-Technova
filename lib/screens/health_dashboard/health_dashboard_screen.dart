import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/assessment_model.dart';
import '../../providers/providers.dart';
import '../../l10n/app_localizations.dart';

// ── Design tokens (same as dashboard_screen.dart) ─────────────────────────────
const _kBg = Color(0xFFF0F6FF);
const _kCard = Color(0xFFFFFFFF);
const _kBlue = Color(0xFF4E90E8);
const _kBlueDeep = Color(0xFF2563C8);
const _kBluePastel = Color(0xFF9FC3F8);
const _kBlueFaint = Color(0xFFE8F2FF);
const _kGreen = Color(0xFF3DC47E);
const _kGreenFaint = Color(0xFFDFF5E8);
const _kAmber = Color(0xFFFFB830);
const _kAmberFaint = Color(0xFFFFF9DB);
const _kCoral = Color(0xFFFF7B6B);
const _kCoralFaint = Color(0xFFFFE4E4);
const _kText = Color(0xFF1A2340);
const _kSubtext = Color(0xFF6B80AA);

const _kShadow = BoxShadow(
  color: Color(0x40000000),
  blurRadius: 20,
  spreadRadius: 2,
  offset: Offset(0, 8),
);

TextStyle _p({
  double size = 15,
  FontWeight w = FontWeight.w400,
  Color c = _kText,
}) => TextStyle(fontSize: size, fontWeight: w, color: c, letterSpacing: 0.2);

// ── Period enum ───────────────────────────────────────────────────────────────
enum _Period { week, month, threeMonths }

// ── Main screen ───────────────────────────────────────────────────────────────
class HealthDashboardScreen extends ConsumerStatefulWidget {
  const HealthDashboardScreen({super.key});
  @override
  ConsumerState<HealthDashboardScreen> createState() =>
      _HealthDashboardScreenState();
}

class _HealthDashboardScreenState extends ConsumerState<HealthDashboardScreen> {
  _Period _period = _Period.week;

  // Filter assessments by selected period
  List<Assessment> _filtered(List<Assessment> all) {
    final now = DateTime.now();
    final cutoff = switch (_period) {
      _Period.week => now.subtract(const Duration(days: 7)),
      _Period.month => now.subtract(const Duration(days: 30)),
      _Period.threeMonths => now.subtract(const Duration(days: 90)),
    };
    return all.where((a) => a.timestamp.isAfter(cutoff)).toList();
  }

  // Health score: 100 - (high*15 + medium*7)
  int _healthScore(List<Assessment> list) {
    if (list.isEmpty) return 100;
    final high = list.where((a) => a.riskLevel == RiskLevel.high).length;
    final med = list.where((a) => a.riskLevel == RiskLevel.medium).length;
    return (100 - high * 15 - med * 7).clamp(0, 100);
  }

  // Top symptoms sorted by frequency
  List<MapEntry<String, int>> _topSymptoms(List<Assessment> list) {
    final freq = <String, int>{};
    for (final a in list) {
      for (final s in a.symptoms) {
        freq[s] = (freq[s] ?? 0) + 1;
      }
    }
    final sorted = freq.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return sorted.take(4).toList();
  }

  // Daily risk levels for bar chart (last 7 days)
  List<RiskLevel?> _dailyRisks(List<Assessment> all) {
    final now = DateTime.now();
    return List.generate(7, (i) {
      final day = now.subtract(Duration(days: 6 - i));
      final dayAssessments = all
          .where(
            (a) =>
                a.timestamp.year == day.year &&
                a.timestamp.month == day.month &&
                a.timestamp.day == day.day,
          )
          .toList();
      if (dayAssessments.isEmpty) return null;
      if (dayAssessments.any((a) => a.riskLevel == RiskLevel.high))
        return RiskLevel.high;
      if (dayAssessments.any((a) => a.riskLevel == RiskLevel.medium))
        return RiskLevel.medium;
      return RiskLevel.low;
    });
  }

  // AI insight text
  String _insight(List<Assessment> list) {
    if (list.isEmpty)
      return 'No assessments yet. Start a check-in to see your health insights.';
    final high = list.where((a) => a.riskLevel == RiskLevel.high).length;
    final med = list.where((a) => a.riskLevel == RiskLevel.medium).length;
    if (high >= 3)
      return 'Your HIGH risk days increased this week. Consider consulting a doctor if symptoms persist beyond 3 days.';
    if (high >= 1)
      return 'You had $high high-risk assessment${high > 1 ? 's' : ''}. Monitor your symptoms closely.';
    if (med >= 3)
      return 'Several medium-risk days detected. Rest well and stay hydrated.';
    return 'Your health looks stable this period. Keep up the good habits!';
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(languageProvider);
    final all = ref.watch(assessmentsProvider);
    final list = _filtered(all);
    final score = _healthScore(list);
    final topSymptoms = _topSymptoms(list);
    final dailyRisks = _dailyRisks(all);
    final low = list.where((a) => a.riskLevel == RiskLevel.low).length;
    final medium = list.where((a) => a.riskLevel == RiskLevel.medium).length;
    final high = list.where((a) => a.riskLevel == RiskLevel.high).length;
    final prevScore = _healthScore(
      _filtered(all)..sort((a, b) => a.timestamp.compareTo(b.timestamp)),
    );
    final improving = score >= prevScore;

    return Scaffold(
      backgroundColor: _kBg,
      appBar: AppBar(
        backgroundColor: _kBg,
        elevation: 0,
        centerTitle: true,
        leading: Navigator.canPop(context)
            ? IconButton(
                icon: const Icon(
                  Icons.arrow_back_ios_new,
                  size: 18,
                  color: _kText,
                ),
                onPressed: () => Navigator.pop(context),
              )
            : null,
        title: Text(
          'Health Dashboard',
          style: _p(size: 22, w: FontWeight.w800, c: _kBlueDeep),
        ),
        actions: [
          IconButton(
            icon: const Icon(
              Icons.calendar_month_outlined,
              color: _kBlueDeep,
              size: 22,
            ),
            onPressed: () {},
          ),
        ],
      ),
      body: RefreshIndicator(
        color: _kBlue,
        onRefresh: () async {
          ref.read(assessmentsProvider.notifier).refresh();
          await ref.read(assessmentsProvider.notifier).syncPending();
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Period selector
              _PeriodSelector(
                selected: _period,
                onChanged: (p) => setState(() => _period = p),
              ),
              const SizedBox(height: 20),

              // Risk Trend bar chart
              _SectionCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Risk Trend This ${_period == _Period.week
                          ? 'Week'
                          : _period == _Period.month
                          ? 'Month'
                          : '3 Months'}',
                      style: _p(size: 14, w: FontWeight.w700),
                    ),
                    const SizedBox(height: 16),
                    _RiskBarChart(dailyRisks: dailyRisks),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Health Score
              _SectionCard(
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Your Health Score',
                            style: _p(size: 12, c: _kSubtext),
                          ),
                          const SizedBox(height: 6),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                '$score',
                                style: _p(
                                  size: 36,
                                  w: FontWeight.w800,
                                  c: _kText,
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.only(
                                  bottom: 6,
                                  left: 4,
                                ),
                                child: Text(
                                  '/100',
                                  style: _p(size: 14, c: _kSubtext),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              Icon(
                                improving
                                    ? Icons.trending_up_rounded
                                    : Icons.trending_down_rounded,
                                color: improving ? _kGreen : _kCoral,
                                size: 16,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                improving ? 'Improving' : 'Declining',
                                style: _p(
                                  size: 12,
                                  w: FontWeight.w600,
                                  c: improving ? _kGreen : _kCoral,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    _ScoreRing(score: score),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Risk Breakdown
              _SectionCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Risk Breakdown',
                      style: _p(size: 14, w: FontWeight.w700),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: _RiskBox(
                            count: low,
                            label: 'LOW',
                            bg: _kGreenFaint,
                            textColor: _kGreen,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _RiskBox(
                            count: medium,
                            label: 'MEDIUM',
                            bg: _kAmberFaint,
                            textColor: _kAmber,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _RiskBox(
                            count: high,
                            label: 'HIGH',
                            bg: _kCoralFaint,
                            textColor: _kCoral,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Top Symptoms
              if (topSymptoms.isNotEmpty) ...[
                _SectionCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Top Symptoms This ${_period == _Period.week ? 'Week' : 'Period'}',
                        style: _p(size: 14, w: FontWeight.w700),
                      ),
                      const SizedBox(height: 14),
                      ...topSymptoms.map(
                        (e) => _SymptomBar(
                          symptom: e.key,
                          count: e.value,
                          maxCount: topSymptoms.first.value,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // AI Health Insight
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: _kBlueFaint,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: _kBluePastel, width: 1.2),
                  boxShadow: const [_kShadow],
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: _kBlue.withValues(alpha: 0.15),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.auto_awesome_rounded,
                        color: _kBlue,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'AI Health Insight',
                            style: _p(size: 13, w: FontWeight.w700),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _insight(list),
                            style: _p(size: 12, c: _kSubtext),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Period Selector ───────────────────────────────────────────────────────────
class _PeriodSelector extends StatelessWidget {
  final _Period selected;
  final void Function(_Period) onChanged;
  const _PeriodSelector({required this.selected, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _PeriodChip(
          label: 'Week',
          value: _Period.week,
          selected: selected,
          onTap: onChanged,
        ),
        const SizedBox(width: 10),
        _PeriodChip(
          label: 'Month',
          value: _Period.month,
          selected: selected,
          onTap: onChanged,
        ),
        const SizedBox(width: 10),
        _PeriodChip(
          label: '3 Months',
          value: _Period.threeMonths,
          selected: selected,
          onTap: onChanged,
        ),
      ],
    );
  }
}

class _PeriodChip extends StatelessWidget {
  final String label;
  final _Period value;
  final _Period selected;
  final void Function(_Period) onTap;
  const _PeriodChip({
    required this.label,
    required this.value,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final active = value == selected;
    return GestureDetector(
      onTap: () => onTap(value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
        decoration: BoxDecoration(
          color: active ? _kBlueDeep : _kCard,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: active ? _kBlueDeep : _kBluePastel,
            width: 1.2,
          ),
          boxShadow: active
              ? [
                  BoxShadow(
                    color: _kBlueDeep.withValues(alpha: 0.25),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ]
              : [],
        ),
        child: Text(
          label,
          style: _p(
            size: 13,
            w: FontWeight.w600,
            c: active ? Colors.white : _kSubtext,
          ),
        ),
      ),
    );
  }
}

// ── Section Card ──────────────────────────────────────────────────────────────
class _SectionCard extends StatelessWidget {
  final Widget child;
  const _SectionCard({required this.child});
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: _kCard,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: const Color(0xFFB8D0F0), width: 1.2),
      boxShadow: const [_kShadow],
    ),
    child: child,
  );
}

// ── Risk Bar Chart ────────────────────────────────────────────────────────────
class _RiskBarChart extends StatelessWidget {
  final List<RiskLevel?> dailyRisks;
  const _RiskBarChart({required this.dailyRisks});

  Color _color(RiskLevel? r) {
    if (r == null) return const Color(0xFFE0ECFF);
    if (r == RiskLevel.low) return _kGreen;
    if (r == RiskLevel.medium) return _kAmber;
    return _kCoral;
  }

  double _height(RiskLevel? r) {
    if (r == null) return 20;
    if (r == RiskLevel.low) return 40;
    if (r == RiskLevel.medium) return 65;
    return 90;
  }

  @override
  Widget build(BuildContext context) {
    final labels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    const labelHeight = 22.0; // text + spacing
    const maxBarHeight = 80.0;

    return SizedBox(
      height: maxBarHeight + labelHeight,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: List.generate(7, (i) {
          final risk = i < dailyRisks.length ? dailyRisks[i] : null;
          final barH = _height(risk).clamp(0.0, maxBarHeight);
          return Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                AnimatedContainer(
                  duration: Duration(milliseconds: 300 + i * 50),
                  curve: Curves.easeOut,
                  height: barH,
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  decoration: BoxDecoration(
                    color: _color(risk),
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(8),
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(labels[i], style: _p(size: 11, c: _kSubtext)),
              ],
            ),
          );
        }),
      ),
    );
  }
}

// ── Score Ring ────────────────────────────────────────────────────────────────
class _ScoreRing extends StatelessWidget {
  final int score;
  const _ScoreRing({required this.score});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 80,
      height: 80,
      child: CustomPaint(
        painter: _RingPainter(score / 100),
        child: Center(
          child: Text(
            '${score}%',
            style: _p(size: 14, w: FontWeight.w700, c: _kBlueDeep),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double progress;
  _RingPainter(this.progress);

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final r = size.width / 2 - 6;
    final rect = Rect.fromCircle(center: Offset(cx, cy), radius: r);

    // Background ring
    canvas.drawArc(
      rect,
      0,
      2 * pi,
      false,
      Paint()
        ..color = const Color(0xFFE0ECFF)
        ..strokeWidth = 8
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round,
    );

    // Progress ring
    canvas.drawArc(
      rect,
      -pi / 2,
      2 * pi * progress,
      false,
      Paint()
        ..color = _kBlueDeep
        ..strokeWidth = 8
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.progress != progress;
}

// ── Risk Box ──────────────────────────────────────────────────────────────────
class _RiskBox extends StatelessWidget {
  final int count;
  final String label;
  final Color bg, textColor;
  const _RiskBox({
    required this.count,
    required this.label,
    required this.bg,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(vertical: 16),
    decoration: BoxDecoration(
      color: bg,
      borderRadius: BorderRadius.circular(14),
    ),
    child: Column(
      children: [
        Text(
          '$count',
          style: _p(size: 28, w: FontWeight.w800, c: textColor),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: _p(size: 10, w: FontWeight.w700, c: textColor),
        ),
      ],
    ),
  );
}

// ── Symptom Bar ───────────────────────────────────────────────────────────────
class _SymptomBar extends StatelessWidget {
  final String symptom;
  final int count;
  final int maxCount;
  const _SymptomBar({
    required this.symptom,
    required this.count,
    required this.maxCount,
  });

  @override
  Widget build(BuildContext context) {
    final ratio = maxCount > 0 ? count / maxCount : 0.0;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          SizedBox(
            width: 72,
            child: Text(
              symptom,
              style: _p(size: 12, c: _kText),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: ratio,
                minHeight: 10,
                backgroundColor: _kBlueFaint,
                valueColor: const AlwaysStoppedAnimation(_kBlueDeep),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Text(
            '$count',
            style: _p(size: 12, w: FontWeight.w600, c: _kSubtext),
          ),
        ],
      ),
    );
  }
}
