import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../models/assessment_model.dart';
import '../../providers/providers.dart';
import '../../l10n/app_localizations.dart';
import '../assessment_result/assessment_result_screen.dart';

// ── Same tokens as dashboard_screen.dart ──────────────────────────────────────
const _kBg = Color(0xFFF0F6FF);
const _kCard = Color(0xFFFFFFFF);
const _kBlue = Color(0xFF4E90E8);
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
const _kMuted = Color(0xFFAABBCC);
const _kBlueDeep = Color(0xFF2563C8);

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

// ── Screen ────────────────────────────────────────────────────────────────────
class HistoryScreen extends ConsumerStatefulWidget {
  const HistoryScreen({super.key});
  @override
  ConsumerState<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends ConsumerState<HistoryScreen> {
  RiskLevel? _filter;

  Color _chipColor(RiskLevel? level) {
    switch (level) {
      case RiskLevel.high:
        return _kCoral;
      case RiskLevel.medium:
        return _kAmber;
      case RiskLevel.low:
        return _kGreen;
      default:
        return _kBlue;
    }
  }

  Future<void> _delete(String id) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _kCard,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Delete Assessment',
          style: _p(size: 18, w: FontWeight.w700),
        ),
        content: Text(
          'This cannot be undone.',
          style: _p(size: 15, c: _kSubtext),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(
              'Cancel',
              style: _p(size: 15, c: _kSubtext, w: FontWeight.w600),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              'Delete',
              style: _p(size: 15, c: _kCoral, w: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref.read(localStorageProvider).deleteAssessment(id);
      ref.read(assessmentsProvider.notifier).refresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(languageProvider);
    final all = ref.watch(assessmentsProvider);
    final filtered = _filter == null
        ? all
        : all.where((a) => a.riskLevel == _filter).toList();

    return Scaffold(
      backgroundColor: _kBg,
      appBar: AppBar(
        backgroundColor: _kBg,
        elevation: 0,
        centerTitle: true,
        title: Text(
          'Assessment History',
          style: _p(size: 22, w: FontWeight.w800, c: _kBlueDeep),
        ),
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
      ),
      body: Column(
        children: [
          // ── Filter chips ───────────────────────────────────────────────────
          Container(
            color: _kBg,
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _chip(null, 'All', all.length),
                  const SizedBox(width: 8),
                  _chip(
                    RiskLevel.high,
                    'High',
                    all.where((a) => a.riskLevel == RiskLevel.high).length,
                  ),
                  const SizedBox(width: 8),
                  _chip(
                    RiskLevel.medium,
                    'Medium',
                    all.where((a) => a.riskLevel == RiskLevel.medium).length,
                  ),
                  const SizedBox(width: 8),
                  _chip(
                    RiskLevel.low,
                    'Low',
                    all.where((a) => a.riskLevel == RiskLevel.low).length,
                  ),
                ],
              ),
            ),
          ),

          // ── List ───────────────────────────────────────────────────────────
          Expanded(
            child: filtered.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 72,
                          height: 72,
                          decoration: const BoxDecoration(
                            color: _kBlueFaint,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.history_rounded,
                            color: _kBlue,
                            size: 36,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          'No assessments found',
                          style: _p(size: 17, w: FontWeight.w600),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Try a different filter',
                          style: _p(size: 15, c: _kSubtext),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
                    itemCount: filtered.length,
                    itemBuilder: (ctx, i) =>
                        _HistoryCard(
                              assessment: filtered[i],
                              onDelete: () => _delete(filtered[i].id),
                            )
                            .animate()
                            .fadeIn(delay: Duration(milliseconds: i * 40))
                            .slideX(begin: 0.04),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _chip(RiskLevel? level, String label, int count) {
    final active = _filter == level;
    final color = _chipColor(level);
    return GestureDetector(
      onTap: () => setState(() => _filter = level),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: active ? color : _kCard,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: active ? color : _kBluePastel, width: 1.2),
          boxShadow: active
              ? [
                  BoxShadow(
                    color: color.withValues(alpha: 0.25),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ]
              : [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
        ),
        child: Text(
          '$label ($count)',
          style: _p(
            size: 14,
            w: FontWeight.w600,
            c: active ? Colors.white : _kSubtext,
          ),
        ),
      ),
    );
  }
}

// ── History Card ──────────────────────────────────────────────────────────────
class _HistoryCard extends StatelessWidget {
  final Assessment assessment;
  final VoidCallback onDelete;
  const _HistoryCard({required this.assessment, required this.onDelete});

  Color _riskColor(RiskLevel r) {
    switch (r) {
      case RiskLevel.high:
        return _kCoral;
      case RiskLevel.medium:
        return _kAmber;
      case RiskLevel.low:
        return _kGreen;
    }
  }

  Color _riskFaint(RiskLevel r) {
    switch (r) {
      case RiskLevel.high:
        return _kCoralFaint;
      case RiskLevel.medium:
        return _kAmberFaint;
      case RiskLevel.low:
        return _kGreenFaint;
    }
  }

  String _riskLabel(RiskLevel r) {
    switch (r) {
      case RiskLevel.high:
        return 'HIGH';
      case RiskLevel.medium:
        return 'MEDIUM';
      case RiskLevel.low:
        return 'LOW';
    }
  }

  @override
  Widget build(BuildContext context) {
    final a = assessment;
    final color = _riskColor(a.riskLevel);
    final faint = _riskFaint(a.riskLevel);

    return Dismissible(
      key: Key(a.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: _kCoralFaint,
          borderRadius: BorderRadius.circular(18),
        ),
        child: const Icon(
          Icons.delete_outline_rounded,
          color: _kCoral,
          size: 24,
        ),
      ),
      confirmDismiss: (_) async {
        onDelete();
        return false;
      },
      child: GestureDetector(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => AssessmentResultScreen(assessment: a),
          ),
        ),
        child: Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: _kCard,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: _kBluePastel, width: 1.2),
            boxShadow: const [_kShadow],
          ),
          child: Row(
            children: [
              // Risk icon circle
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(color: faint, shape: BoxShape.circle),
                child: Icon(a.riskIcon, color: color, size: 22),
              ),
              const SizedBox(width: 12),

              // Content
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      a.symptoms.isNotEmpty
                          ? a.symptoms.join(', ')
                          : '${a.muscleIds.length} muscle areas',
                      style: _p(size: 15, w: FontWeight.w600),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      DateFormat('EEE, MMM d · h:mm a').format(a.timestamp),
                      style: _p(size: 13, c: _kMuted),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      a.guidance,
                      style: _p(size: 13, c: _kSubtext),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),

              // Right side: badge + confidence
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: faint,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      _riskLabel(a.riskLevel),
                      style: _p(size: 12, w: FontWeight.w700, c: color),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${(a.confidence * 100).toStringAsFixed(0)}%',
                    style: _p(size: 13, w: FontWeight.w600, c: _kSubtext),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
