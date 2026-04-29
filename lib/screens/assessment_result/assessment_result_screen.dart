import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../models/assessment_model.dart';
import '../../utils/theme.dart';

class AssessmentResultScreen extends ConsumerStatefulWidget {
  final Assessment assessment;
  const AssessmentResultScreen({super.key, required this.assessment});
  @override
  ConsumerState<AssessmentResultScreen> createState() =>
      _AssessmentResultScreenState();
}

class _AssessmentResultScreenState
    extends ConsumerState<AssessmentResultScreen> {
  int? _answeredIndex;
  String? _selectedAnswer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _showRiskToast();
    });
  }

  void _showRiskToast() {
    final a = widget.assessment;
    final risk = a.mlRiskLevel ?? a.riskLevel.name;
    final overlay = Overlay.of(context);
    final entry = OverlayEntry(builder: (_) => _RiskToast(riskLevel: risk));
    overlay.insert(entry);
    Future.delayed(const Duration(seconds: 6), () => entry.remove());
  }

  Future<void> _share() async {
    final a = widget.assessment;

    // Show loading
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Row(
            children: [
              SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              ),
              SizedBox(width: 12),
              Text('Generating PDF report...'),
            ],
          ),
          duration: Duration(seconds: 3),
        ),
      );
    }

    try {
      final file = await _buildPdf(a);
      await Share.shareXFiles(
        [XFile(file.path, mimeType: 'application/pdf')],
        subject: 'SimpLY Health Report — ${a.predictedDisease ?? a.riskLabel}',
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to generate PDF: $e'),
            backgroundColor: AppTheme.kHigh,
          ),
        );
      }
    }
  }

  Future<File> _buildPdf(Assessment a) async {
    final pdf = pw.Document();
    final date = DateFormat('dd MMM yyyy, hh:mm a').format(a.timestamp);
    final riskColor = _pdfRiskColor(a.riskLevel);

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(36),
        header: (_) => pw.Container(
          padding: const pw.EdgeInsets.only(bottom: 12),
          decoration: const pw.BoxDecoration(
            border: pw.Border(
              bottom: pw.BorderSide(
                color: PdfColor.fromInt(0xFF4E90E8),
                width: 2,
              ),
            ),
          ),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                'SimpLY Health Report',
                style: pw.TextStyle(
                  fontSize: 18,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColor.fromInt(0xFF2563C8),
                ),
              ),
              pw.Text(
                date,
                style: pw.TextStyle(
                  fontSize: 10,
                  color: PdfColor.fromInt(0xFF6B80AA),
                ),
              ),
            ],
          ),
        ),
        footer: (_) => pw.Center(
          child: pw.Text(
            '⚠️  For informational purposes only. Always consult a qualified healthcare professional.',
            style: pw.TextStyle(
              fontSize: 8,
              color: PdfColor.fromInt(0xFF6B80AA),
            ),
            textAlign: pw.TextAlign.center,
          ),
        ),
        build: (_) => [
          pw.SizedBox(height: 16),

          // ── Risk badge ──────────────────────────────────────────────────
          pw.Container(
            padding: const pw.EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 10,
            ),
            decoration: pw.BoxDecoration(
              color: PdfColor.fromInt(0x1A4E90E8),
              borderRadius: pw.BorderRadius.circular(10),
              border: pw.Border.all(color: riskColor, width: 1.5),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      a.predictedDisease ?? a.riskLabel,
                      style: pw.TextStyle(
                        fontSize: 20,
                        fontWeight: pw.FontWeight.bold,
                        color: riskColor,
                      ),
                    ),
                    pw.SizedBox(height: 4),
                    pw.Text(
                      'Risk Level: ${a.riskLabel.toUpperCase()}',
                      style: pw.TextStyle(
                        fontSize: 12,
                        color: riskColor,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                pw.Container(
                  padding: const pw.EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: pw.BoxDecoration(
                    color: riskColor,
                    borderRadius: pw.BorderRadius.circular(20),
                  ),
                  child: pw.Text(
                    '${(a.confidence * 100).toStringAsFixed(0)}% confidence',
                    style: pw.TextStyle(
                      color: PdfColors.white,
                      fontSize: 11,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 20),

          // ── Symptoms ────────────────────────────────────────────────────
          if (a.symptoms.isNotEmpty) ...[
            _pdfSection('Reported Symptoms'),
            pw.Wrap(
              spacing: 6,
              runSpacing: 6,
              children: a.symptoms
                  .map(
                    (s) => pw.Container(
                      padding: const pw.EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: pw.BoxDecoration(
                        color: PdfColor.fromInt(0xFFE8F2FF),
                        borderRadius: pw.BorderRadius.circular(20),
                        border: pw.Border.all(
                          color: PdfColor.fromInt(0xFF4E90E8),
                        ),
                      ),
                      child: pw.Text(
                        s,
                        style: pw.TextStyle(
                          fontSize: 10,
                          color: PdfColor.fromInt(0xFF2563C8),
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
            pw.SizedBox(height: 16),
          ],

          // ── Guidance ────────────────────────────────────────────────────
          _pdfSection('Recommended Action'),
          pw.Container(
            padding: const pw.EdgeInsets.all(12),
            decoration: pw.BoxDecoration(
              color: PdfColor.fromInt(0x12000000),
              borderRadius: pw.BorderRadius.circular(8),
              border: pw.Border.all(color: PdfColor.fromInt(0x4D000000)),
            ),
            child: pw.Text(
              a.guidance,
              style: pw.TextStyle(
                fontSize: 12,
                color: PdfColor.fromInt(0xFF1A2340),
                lineSpacing: 4,
              ),
            ),
          ),
          pw.SizedBox(height: 16),

          // ── Explanation ─────────────────────────────────────────────────
          _pdfSection('Why This Assessment?'),
          pw.Container(
            padding: const pw.EdgeInsets.all(12),
            decoration: pw.BoxDecoration(
              color: PdfColor.fromInt(0xFFE8F2FF),
              borderRadius: pw.BorderRadius.circular(8),
            ),
            child: pw.Text(
              a.explanation,
              style: pw.TextStyle(
                fontSize: 11,
                color: PdfColor.fromInt(0xFF6B80AA),
                lineSpacing: 4,
              ),
            ),
          ),
          pw.SizedBox(height: 16),

          // ── Alternatives ────────────────────────────────────────────────
          if ((a.mlAlternatives ?? []).length > 1) ...[
            _pdfSection('Other Possibilities'),
            ...(a.mlAlternatives ?? []).skip(1).take(3).map((alt) {
              final conf = (alt['confidence'] as num?)?.toDouble() ?? 0.0;
              return pw.Padding(
                padding: const pw.EdgeInsets.only(bottom: 6),
                child: pw.Row(
                  children: [
                    pw.Expanded(
                      child: pw.Text(
                        alt['disease']?.toString() ?? '',
                        style: const pw.TextStyle(fontSize: 11),
                      ),
                    ),
                    pw.Text(
                      '${(conf * 100).toStringAsFixed(0)}%',
                      style: pw.TextStyle(
                        fontSize: 11,
                        color: PdfColor.fromInt(0xFF6B80AA),
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              );
            }),
            pw.SizedBox(height: 16),
          ],

          // ── Timestamp ───────────────────────────────────────────────────
          pw.Divider(color: PdfColor.fromInt(0xFFE0ECFF)),
          pw.SizedBox(height: 8),
          pw.Text(
            'Assessment Date: $date',
            style: pw.TextStyle(
              fontSize: 10,
              color: PdfColor.fromInt(0xFF6B80AA),
            ),
          ),
        ],
      ),
    );

    final dir = await getTemporaryDirectory();
    final fileName =
        'SimpLY_Report_${DateFormat('yyyyMMdd_HHmm').format(a.timestamp)}.pdf';
    final file = File('${dir.path}/$fileName');
    await file.writeAsBytes(await pdf.save());
    return file;
  }

  pw.Widget _pdfSection(String title) => pw.Padding(
    padding: const pw.EdgeInsets.only(bottom: 8),
    child: pw.Text(
      title,
      style: pw.TextStyle(
        fontSize: 13,
        fontWeight: pw.FontWeight.bold,
        color: PdfColor.fromInt(0xFF1A2340),
      ),
    ),
  );

  PdfColor _pdfRiskColor(RiskLevel r) {
    switch (r) {
      case RiskLevel.low:
        return PdfColor.fromInt(0xFF3DC47E);
      case RiskLevel.medium:
        return PdfColor.fromInt(0xFFFFB830);
      case RiskLevel.high:
        return PdfColor.fromInt(0xFFFF7B6B);
    }
  }

  @override
  Widget build(BuildContext context) {
    final a = widget.assessment;
    final sw = MediaQuery.of(context).size.width;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Assessment Result'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(icon: const Icon(Icons.share_rounded), onPressed: _share),
        ],
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.symmetric(
          horizontal: sw > 600 ? 32 : 16,
          vertical: 16,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ── 1. Disease + Risk hero ──────────────────────────────────────
            _DiseaseHeroCard(
              assessment: a,
            ).animate().scale(duration: 450.ms, curve: Curves.elasticOut),
            const SizedBox(height: 14),

            // ── 2. ML model result row — removed (risk shown in hero) ──────

            // ── 3. Confidence bar ───────────────────────────────────────────
            _ConfidenceCard(
              confidence: a.confidence,
              color: a.riskColor,
            ).animate().fadeIn(delay: 200.ms),
            const SizedBox(height: 14),

            // ── 4. Alternatives ─────────────────────────────────────────────
            if ((a.mlAlternatives ?? []).length > 1) ...[
              _AlternativesCard(assessment: a).animate().fadeIn(delay: 250.ms),
              const SizedBox(height: 14),
            ],

            // ── 5. Model accuracies ─────────────────────────────────────────
            if ((a.mlModelAccuracies ?? {}).isNotEmpty) ...[
              _ModelAccuraciesCard(
                assessment: a,
              ).animate().fadeIn(delay: 280.ms),
              const SizedBox(height: 14),
            ],

            // ── 6. Guidance ─────────────────────────────────────────────────
            _GuidanceCard(assessment: a).animate().fadeIn(delay: 300.ms),
            const SizedBox(height: 14),

            // ── 7. Explanation ──────────────────────────────────────────────
            _ExplanationCard(
              explanation: a.explanation,
            ).animate().fadeIn(delay: 380.ms),
            const SizedBox(height: 14),

            // ── 8. Symptoms summary ─────────────────────────────────────────
            _SymptomsCard(
              symptoms: a.symptoms,
              muscleIds: a.muscleIds,
            ).animate().fadeIn(delay: 440.ms),

            // ── 9. Follow-up questions ──────────────────────────────────────
            if (a.followUpQuestions.isNotEmpty) ...[
              const SizedBox(height: 14),
              _FollowUpCard(
                questions: a.followUpQuestions,
                answeredIndex: _answeredIndex,
                selectedAnswer: _selectedAnswer,
                onAnswer: (i, ans) => setState(() {
                  _answeredIndex = i;
                  _selectedAnswer = ans;
                }),
              ).animate().fadeIn(delay: 500.ms),
            ],

            const SizedBox(height: 24),

            // ── 10. Risk-based action section ───────────────────────────────
            _RiskActionsSection(assessment: a).animate().fadeIn(delay: 560.ms),
            const SizedBox(height: 14),

            // ── 11. Nearby Medical ──────────────────────────────────────────
            _NearbyMedicalCard().animate().fadeIn(delay: 620.ms),
            const SizedBox(height: 14),

            const SizedBox(height: 20),

            // ── 11. Disclaimer ──────────────────────────────────────────────
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.kBlueLight,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppTheme.kBluePastel, width: 1.5),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x26000000),
                    blurRadius: 12,
                    spreadRadius: 1,
                    offset: Offset(0, 4),
                  ),
                ],
              ),
              child: const Row(
                children: [
                  Icon(Icons.info_outline, color: AppTheme.kBlueDeep, size: 16),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'This report is for informational purposes only. '
                      'Always consult a qualified healthcare professional.',
                      style: TextStyle(color: AppTheme.kSubtext, fontSize: 11),
                    ),
                  ),
                ],
              ),
            ).animate().fadeIn(delay: 700.ms),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}

// ── Disease + Risk Hero ───────────────────────────────────────────────────────

class _DiseaseHeroCard extends StatelessWidget {
  final Assessment assessment;
  const _DiseaseHeroCard({required this.assessment});

  // Risk derived purely from ML model output (mlRiskLevel from CSV-trained model)
  // Falls back to local riskLevel only if ML server was unreachable
  RiskLevel get _effectiveRisk {
    switch (assessment.mlRiskLevel) {
      case 'high':
        return RiskLevel.high;
      case 'medium':
        return RiskLevel.medium;
      case 'low':
        return RiskLevel.low;
      default:
        return assessment.riskLevel;
    }
  }

  Color get _riskColor {
    switch (_effectiveRisk) {
      case RiskLevel.low:
        return AppTheme.kLow;
      case RiskLevel.medium:
        return AppTheme.kMedium;
      case RiskLevel.high:
        return AppTheme.kHigh;
    }
  }

  Color get _riskBg {
    switch (_effectiveRisk) {
      case RiskLevel.low:
        return AppTheme.kGreenLight;
      case RiskLevel.medium:
        return const Color(0xFFFFF3E8);
      case RiskLevel.high:
        return AppTheme.kPinkLight;
    }
  }

  IconData get _riskIcon {
    switch (_effectiveRisk) {
      case RiskLevel.low:
        return Icons.check_circle_rounded;
      case RiskLevel.medium:
        return Icons.warning_rounded;
      case RiskLevel.high:
        return Icons.error_rounded;
    }
  }

  String get _riskLabel {
    switch (_effectiveRisk) {
      case RiskLevel.low:
        return 'LOW RISK';
      case RiskLevel.medium:
        return 'MODERATE RISK';
      case RiskLevel.high:
        return 'HIGH RISK';
    }
  }

  @override
  Widget build(BuildContext context) {
    final a = assessment;
    final color = _riskColor;
    // Disease name always comes from ML model (CSV-trained label encoder)
    final diseaseName = a.predictedDisease ?? '—';
    final hasDisease =
        a.predictedDisease != null && a.predictedDisease!.isNotEmpty;
    final conf = a.mlConfidence ?? a.confidence;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
      decoration: BoxDecoration(
        color: _riskBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.4), width: 1.5),
      ),
      child: Column(
        children: [
          // Risk badge — single source of truth
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(_riskIcon, color: Colors.white, size: 14),
                const SizedBox(width: 6),
                Text(
                  _riskLabel,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                    letterSpacing: 0.8,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // Disease name from CSV label encoder
          if (hasDisease) ...[
            Text(
              diseaseName,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w800,
                fontSize: 24,
                height: 1.2,
              ),
              textAlign: TextAlign.center,
            ),
          ] else ...[
            // ML server offline — show risk label as disease placeholder
            Text(
              a.riskLabel,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w700,
                fontSize: 20,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            Text(
              'ML server offline — local triage only',
              style: TextStyle(
                color: color.withValues(alpha: 0.6),
                fontSize: 11,
              ),
            ),
          ],

          const SizedBox(height: 18),

          // Confidence bar
          _ConfidencePill(value: conf, color: color),
        ],
      ),
    );
  }
}

class _ConfidencePill extends StatelessWidget {
  final double value;
  final Color color;
  const _ConfidencePill({required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Model Confidence',
              style: TextStyle(
                color: color.withValues(alpha: 0.8),
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
            Text(
              '${(value * 100).toStringAsFixed(0)}%',
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w700,
                fontSize: 14,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: value,
            backgroundColor: color.withValues(alpha: 0.15),
            valueColor: AlwaysStoppedAnimation(color),
            minHeight: 8,
          ),
        ),
      ],
    );
  }
}

// ── Confidence Card ───────────────────────────────────────────────────────────

class _ConfidenceCard extends StatelessWidget {
  final double confidence;
  final Color color;
  const _ConfidenceCard({required this.confidence, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.kCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.kBorder, width: 1.5),
        boxShadow: const [
          BoxShadow(
            color: Color(0x40000000),
            blurRadius: 20,
            spreadRadius: 2,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'AI Triage Confidence',
                style: TextStyle(
                  color: AppTheme.kTextSecondary,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
              Text(
                '${(confidence * 100).toStringAsFixed(0)}%',
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: confidence,
              backgroundColor: AppTheme.kBorder,
              valueColor: AlwaysStoppedAnimation(color),
              minHeight: 8,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Alternatives Card ─────────────────────────────────────────────────────────

class _AlternativesCard extends StatelessWidget {
  final Assessment a;
  const _AlternativesCard({required this.assessment}) : a = assessment;
  final Assessment assessment;

  @override
  Widget build(BuildContext context) {
    final alts = (a.mlAlternatives ?? []).skip(1).take(2).toList();
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.kCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.kBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(
                Icons.alt_route_rounded,
                size: 15,
                color: AppTheme.kTextSecondary,
              ),
              SizedBox(width: 6),
              Text(
                'Other Possibilities',
                style: TextStyle(
                  color: AppTheme.kTextSecondary,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ...alts.map((alt) {
            final conf = (alt['confidence'] as num?)?.toDouble() ?? 0.0;
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      alt['disease']?.toString() ?? '',
                      style: const TextStyle(
                        color: AppTheme.kTextPrimary,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  Text(
                    '${(conf * 100).toStringAsFixed(0)}%',
                    style: const TextStyle(
                      color: AppTheme.kTextSecondary,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 80,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(3),
                      child: LinearProgressIndicator(
                        value: conf,
                        backgroundColor: AppTheme.kBorder,
                        valueColor: AlwaysStoppedAnimation(
                          AppTheme.kAccent.withValues(alpha: 0.5),
                        ),
                        minHeight: 5,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}

// ── Model Accuracies Card ─────────────────────────────────────────────────────

class _ModelAccuraciesCard extends StatefulWidget {
  final Assessment assessment;
  const _ModelAccuraciesCard({required this.assessment});
  @override
  State<_ModelAccuraciesCard> createState() => _ModelAccuraciesCardState();
}

class _ModelAccuraciesCardState extends State<_ModelAccuraciesCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final a = widget.assessment;
    final accuracies = a.mlModelAccuracies ?? {};
    // Sort descending
    final sorted = accuracies.entries.toList()
      ..sort((x, y) => y.value.compareTo(x.value));

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.kCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.kBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            onTap: () => setState(() => _expanded = !_expanded),
            behavior: HitTestBehavior.opaque,
            child: Row(
              children: [
                const Icon(
                  Icons.leaderboard_rounded,
                  size: 15,
                  color: AppTheme.kAccent,
                ),
                const SizedBox(width: 6),
                const Expanded(
                  child: Text(
                    'Model Accuracies',
                    style: TextStyle(
                      color: AppTheme.kAccent,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Icon(
                  _expanded
                      ? Icons.keyboard_arrow_up_rounded
                      : Icons.keyboard_arrow_down_rounded,
                  color: AppTheme.kAccent,
                  size: 18,
                ),
              ],
            ),
          ),
          if (_expanded) ...[
            const SizedBox(height: 12),
            ...sorted.map((e) {
              final isBest = e.key == a.mlBestModel;
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    SizedBox(
                      width: 16,
                      child: isBest
                          ? const Icon(
                              Icons.star_rounded,
                              size: 13,
                              color: AppTheme.kAccentOrange,
                            )
                          : null,
                    ),
                    Expanded(
                      child: Text(
                        e.key,
                        style: TextStyle(
                          color: isBest
                              ? AppTheme.kTextPrimary
                              : AppTheme.kTextSecondary,
                          fontSize: 12,
                          fontWeight: isBest
                              ? FontWeight.w600
                              : FontWeight.normal,
                        ),
                      ),
                    ),
                    Text(
                      '${(e.value * 100).toStringAsFixed(1)}%',
                      style: TextStyle(
                        color: isBest
                            ? AppTheme.kGreenDeep
                            : AppTheme.kTextSecondary,
                        fontSize: 12,
                        fontWeight: isBest
                            ? FontWeight.w700
                            : FontWeight.normal,
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 70,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(3),
                        child: LinearProgressIndicator(
                          value: e.value,
                          backgroundColor: AppTheme.kBorder,
                          valueColor: AlwaysStoppedAnimation(
                            isBest
                                ? AppTheme.kGreenDeep
                                : AppTheme.kAccent.withValues(alpha: 0.4),
                          ),
                          minHeight: 5,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ],
      ),
    );
  }
}

// ── Guidance Card ─────────────────────────────────────────────────────────────

class _GuidanceCard extends StatelessWidget {
  final Assessment assessment;
  const _GuidanceCard({required this.assessment});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: assessment.riskColor.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: assessment.riskColor.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.health_and_safety_rounded,
                color: assessment.riskColor,
                size: 20,
              ),
              const SizedBox(width: 8),
              const Text(
                'Recommended Action',
                style: TextStyle(
                  color: AppTheme.kTextPrimary,
                  fontWeight: FontWeight.w600,
                  fontSize: 15,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            assessment.guidance,
            style: const TextStyle(
              color: AppTheme.kTextPrimary,
              fontSize: 14,
              height: 1.6,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Explanation Card ──────────────────────────────────────────────────────────

class _ExplanationCard extends StatelessWidget {
  final String explanation;
  const _ExplanationCard({required this.explanation});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.kBlueLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.kBluePastel, width: 1.5),
        boxShadow: const [
          BoxShadow(
            color: Color(0x40000000),
            blurRadius: 20,
            spreadRadius: 2,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.info_outline_rounded,
            color: AppTheme.kAccent,
            size: 18,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Why this assessment?',
                  style: TextStyle(
                    color: AppTheme.kBlueDeep,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  explanation,
                  style: const TextStyle(
                    color: AppTheme.kSubtext,
                    fontSize: 13,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Symptoms Card ─────────────────────────────────────────────────────────────

class _SymptomsCard extends StatelessWidget {
  final List<String> symptoms;
  final List<String> muscleIds;
  const _SymptomsCard({required this.symptoms, required this.muscleIds});

  @override
  Widget build(BuildContext context) {
    if (symptoms.isEmpty && muscleIds.isEmpty) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.kCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.kBorder, width: 1.5),
        boxShadow: const [
          BoxShadow(
            color: Color(0x40000000),
            blurRadius: 20,
            spreadRadius: 2,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Reported Symptoms',
            style: TextStyle(
              color: AppTheme.kTextPrimary,
              fontWeight: FontWeight.w600,
              fontSize: 15,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              ...symptoms.map((s) => _tag(s, AppTheme.kAccent)),
              if (muscleIds.isNotEmpty)
                _tag(
                  '${muscleIds.length} muscle area${muscleIds.length > 1 ? "s" : ""}',
                  AppTheme.kAccentOrange,
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _tag(String label, Color color) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.1),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: color.withValues(alpha: 0.3)),
    ),
    child: Text(
      label,
      style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w500),
    ),
  );
}

// ── Follow-up Card ────────────────────────────────────────────────────────────

class _FollowUpCard extends StatelessWidget {
  final List<FollowUpQuestion> questions;
  final int? answeredIndex;
  final String? selectedAnswer;
  final void Function(int, String) onAnswer;

  const _FollowUpCard({
    required this.questions,
    required this.answeredIndex,
    required this.selectedAnswer,
    required this.onAnswer,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.kCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.kBorder, width: 1.5),
        boxShadow: const [
          BoxShadow(
            color: Color(0x40000000),
            blurRadius: 20,
            spreadRadius: 2,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.quiz_rounded, color: AppTheme.kAccentOrange, size: 18),
              SizedBox(width: 8),
              Text(
                'Follow-up Questions',
                style: TextStyle(
                  color: AppTheme.kTextPrimary,
                  fontWeight: FontWeight.w600,
                  fontSize: 15,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ...questions.indexed.map((entry) {
            final i = entry.$1;
            final q = entry.$2;
            return Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${i + 1}. ${q.question}',
                    style: const TextStyle(
                      color: AppTheme.kTextSecondary,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: q.options.map((opt) {
                      final sel = answeredIndex == i && selectedAnswer == opt;
                      return GestureDetector(
                        onTap: () => onAnswer(i, opt),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: sel
                                ? AppTheme.kBluePastel
                                : AppTheme.kBeigeLight,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: sel
                                  ? AppTheme.kBlueDeep
                                  : AppTheme.kBluePastel,
                            ),
                          ),
                          child: Text(
                            opt,
                            style: TextStyle(
                              color: sel
                                  ? AppTheme.kBlueDeep
                                  : AppTheme.kSubtext,
                              fontSize: 12,
                              fontWeight: sel
                                  ? FontWeight.w600
                                  : FontWeight.normal,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}

// ── Action Button ─────────────────────────────────────────────────────────────

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final bool outlined;
  final VoidCallback onTap;

  const _ActionButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
    this.outlined = false,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: outlined
          ? OutlinedButton.icon(
              onPressed: onTap,
              icon: Icon(icon, size: 18),
              label: Text(label),
              style: OutlinedButton.styleFrom(
                foregroundColor: color,
                side: BorderSide(color: color.withValues(alpha: 0.5)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            )
          : ElevatedButton.icon(
              onPressed: onTap,
              icon: Icon(icon, size: 18),
              label: Text(label),
              style: ElevatedButton.styleFrom(
                backgroundColor: color,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
    );
  }
}

// ── Risk-based Actions Section ────────────────────────────────────────────────

class _RiskActionsSection extends StatelessWidget {
  final Assessment assessment;
  const _RiskActionsSection({required this.assessment});

  // Effective risk: prefer ML model's risk level
  RiskLevel get _risk {
    switch (assessment.mlRiskLevel) {
      case 'high':
        return RiskLevel.high;
      case 'medium':
        return RiskLevel.medium;
      case 'low':
        return RiskLevel.low;
      default:
        return assessment.riskLevel;
    }
  }

  @override
  Widget build(BuildContext context) {
    switch (_risk) {
      case RiskLevel.high:
        return _HighRiskActions();
      case RiskLevel.medium:
        return _MediumRiskActions();
      case RiskLevel.low:
        return const SizedBox.shrink(); // handled by toast
    }
  }
}

// ── High Risk Actions ─────────────────────────────────────────────────────────

class _HighRiskActions extends StatelessWidget {
  const _HighRiskActions();

  Future<void> _call108() async {
    final uri = Uri.parse('tel:108');
    if (await canLaunchUrl(uri)) await launchUrl(uri);
  }

  Future<void> _searchDoctors() async {
    final uri = Uri.parse('https://www.google.com/search?q=doctors+near+me');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  Future<void> _findClinic() async {
    final uri = Uri.parse('https://www.google.com/maps/search/clinic+near+me');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.kHigh.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.kHigh.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: AppTheme.kHigh.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.emergency_rounded,
                  color: AppTheme.kHigh,
                  size: 18,
                ),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Immediate Action Required',
                      style: TextStyle(
                        color: AppTheme.kHigh,
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                    Text(
                      'Your condition needs urgent medical attention',
                      style: TextStyle(
                        color: AppTheme.kTextSecondary,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          // Call 911
          _RiskActionTile(
            icon: Icons.phone_rounded,
            color: AppTheme.kHigh,
            title: 'Call Emergency (108)',
            subtitle: 'For life-threatening emergencies',
            onTap: _call108,
            filled: true,
          ),
          const SizedBox(height: 8),
          // Suggest Doctors
          _RiskActionTile(
            icon: Icons.person_search_rounded,
            color: AppTheme.kAccent,
            title: 'Find Doctors Near Me',
            subtitle: 'Search for specialists in your area',
            onTap: _searchDoctors,
          ),
          const SizedBox(height: 8),
          // Find Clinic
          _RiskActionTile(
            icon: Icons.local_hospital_rounded,
            color: AppTheme.kAccentOrange,
            title: 'Find Nearby Clinic',
            subtitle: 'Locate the closest medical facility',
            onTap: _findClinic,
          ),
        ],
      ),
    );
  }
}

// ── Medium Risk Actions ───────────────────────────────────────────────────────

class _MediumRiskActions extends StatelessWidget {
  const _MediumRiskActions();

  Future<void> _findPharmacy() async {
    final uri = Uri.parse(
      'https://www.google.com/maps/search/pharmacy+near+me',
    );
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  Future<void> _findClinic() async {
    final uri = Uri.parse('https://www.google.com/maps/search/clinic+near+me');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  static const _tips = [
    (Icons.medication_rounded, 'Take prescribed or OTC medicine as directed'),
    (Icons.bed_rounded, 'Get adequate rest — at least 8 hours of sleep'),
    (Icons.water_drop_rounded, 'Stay hydrated — drink plenty of fluids'),
    (
      Icons.monitor_heart_rounded,
      'Monitor symptoms — seek help if they worsen',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.kMedium.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.kMedium.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: AppTheme.kMedium.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.healing_rounded,
                  color: AppTheme.kMedium,
                  size: 18,
                ),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Care Recommendations',
                      style: TextStyle(
                        color: AppTheme.kMedium,
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                    Text(
                      'Follow these steps to manage your symptoms',
                      style: TextStyle(
                        color: AppTheme.kTextSecondary,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          // Tips list
          ..._tips.map(
            (t) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: AppTheme.kMedium.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(t.$1, size: 16, color: AppTheme.kMedium),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      t.$2,
                      style: const TextStyle(
                        color: AppTheme.kTextPrimary,
                        fontSize: 13,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: _RiskActionTile(
                  icon: Icons.local_pharmacy_rounded,
                  color: AppTheme.kMedium,
                  title: 'Find Pharmacy',
                  subtitle: 'Get medicine nearby',
                  onTap: _findPharmacy,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _RiskActionTile(
                  icon: Icons.local_hospital_rounded,
                  color: AppTheme.kAccent,
                  title: 'Find         Clinic',
                  subtitle: 'If symptoms persist',
                  onTap: _findClinic,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ── Shared action tile ────────────────────────────────────────────────────────

class _RiskActionTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool filled;

  const _RiskActionTile({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.filled = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: filled ? color : color.withValues(alpha: 0.07),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: filled ? color : color.withValues(alpha: 0.25),
          ),
        ),
        child: Row(
          children: [
            Icon(icon, size: 18, color: filled ? Colors.white : color),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: filled ? Colors.white : AppTheme.kTextPrimary,
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: filled
                          ? Colors.white.withValues(alpha: 0.8)
                          : AppTheme.kTextSecondary,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.arrow_forward_ios_rounded,
              size: 12,
              color: filled
                  ? Colors.white.withValues(alpha: 0.7)
                  : color.withValues(alpha: 0.5),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Nearby Medical Card ───────────────────────────────────────────────────────

class _NearbyMedicalCard extends StatelessWidget {
  const _NearbyMedicalCard();

  Future<void> _open(String query) async {
    final encoded = Uri.encodeComponent(query);
    final uri = Uri.parse('https://www.google.com/maps/search/$encoded');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  static const List<(IconData, String, String, Color)> _places = [
    (
      Icons.local_hospital_rounded,
      'Clinic',
      'clinic near me',
      AppTheme.kAccent,
    ),
    (
      Icons.local_pharmacy_rounded,
      'Pharmacy',
      'pharmacy near me',
      AppTheme.kGreenDeep,
    ),
    (Icons.emergency_rounded, 'Hospital', 'hospital near me', AppTheme.kHigh),
    (
      Icons.person_search_rounded,
      'Doctor',
      'doctor near me',
      AppTheme.kAccentOrange,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.kCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.kBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(
                Icons.location_on_rounded,
                color: AppTheme.kAccent,
                size: 18,
              ),
              SizedBox(width: 8),
              Text(
                'Find Nearby Medical',
                style: TextStyle(
                  color: AppTheme.kTextPrimary,
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            'Tap to open in Google Maps',
            style: TextStyle(color: AppTheme.kTextSecondary, fontSize: 11),
          ),
          const SizedBox(height: 14),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            childAspectRatio: 2.8,
            children: _places.map((p) {
              return GestureDetector(
                onTap: () => _open(p.$3),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: p.$4.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: p.$4.withValues(alpha: 0.25)),
                  ),
                  child: Row(
                    children: [
                      Icon(p.$1, size: 18, color: p.$4),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          p.$2,
                          style: TextStyle(
                            color: p.$4,
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

// ── Risk Toast (all risk levels) ─────────────────────────────────────────────

class _RiskToast extends StatefulWidget {
  final String riskLevel;
  const _RiskToast({required this.riskLevel});
  @override
  State<_RiskToast> createState() => _RiskToastState();
}

class _RiskToastState extends State<_RiskToast>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _fade;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _fade = CurvedAnimation(parent: _ctrl, curve: Curves.easeOut);
    _ctrl.forward();
    Future.delayed(const Duration(milliseconds: 5200), () {
      if (mounted) _ctrl.reverse();
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Color get _color {
    switch (widget.riskLevel) {
      case 'high':
        return AppTheme.kHigh;
      case 'medium':
        return AppTheme.kMedium;
      default:
        return AppTheme.kGreenDeep;
    }
  }

  IconData get _icon {
    switch (widget.riskLevel) {
      case 'high':
        return Icons.emergency_rounded;
      case 'medium':
        return Icons.healing_rounded;
      default:
        return Icons.check_circle_rounded;
    }
  }

  String get _title {
    switch (widget.riskLevel) {
      case 'high':
        return 'Urgent — Seek Help Now';
      case 'medium':
        return 'Take Care of Yourself';
      default:
        return 'You\'re doing well!';
    }
  }

  String get _message {
    switch (widget.riskLevel) {
      case 'high':
        return 'Please go to the nearest hospital or clinic immediately.';
      case 'medium':
        return 'Visit a nearby pharmacy for medicine and get some rest.';
      default:
        return 'Low risk — rest for a while and stay hydrated.';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: MediaQuery.of(context).padding.top + 70,
      left: 24,
      right: 24,
      child: FadeTransition(
        opacity: _fade,
        child: Material(
          color: Colors.transparent,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: _color,
              borderRadius: BorderRadius.circular(14),
              boxShadow: [
                BoxShadow(
                  color: _color.withValues(alpha: 0.4),
                  blurRadius: 16,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                Icon(_icon, color: Colors.white, size: 24),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _message,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
