import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:showcaseview/showcaseview.dart';
import '../../models/assessment_model.dart';
import '../../providers/providers.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/risk_indicator.dart';
import '../assessment_result/assessment_result_screen.dart';
import '../symptom_input/who_is_this_for_sheet.dart';
import '../../Animations/loader.dart';
import '../splash/splash_screen.dart' show SimplyLogo;
import '../body_map/body_map_screen.dart';
import '../sos/sos_screen.dart';

// ── Helper ────────────────────────────────────────────────────────────────────
Future<void> _showLoaderThenNavigate(
  BuildContext context,
  Widget screen,
) async {
  showDialog(
    context: context,
    barrierDismissible: false,
    barrierColor: Colors.black54,
    builder: (_) => const PopScope(
      canPop: false,
      child: Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        child: HeartLoader(),
      ),
    ),
  );
  await Future.delayed(const Duration(seconds: 2));
  if (context.mounted) {
    Navigator.of(context, rootNavigator: true).pop();
    await Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
  }
}

// ── Design tokens ─────────────────────────────────────────────────────────────
const kBg = Colors.white;
const kCard = Color(0xFFFFFFFF);
const kBlueFaint = Color(0xFFF0F6FF);
const kBluePastel = Color(0xFF9FC3F8);
const kBlue = Color(0xFF4E90E8);
const kBlueDeep = Color(0xFF2563C8);
const kPurpleFaint = Color(0xFFF5F0FF);
const kPurple = Color(0xFF8B6FF0);
const kCoralFaint = Color(0xFFFFF2F0);
const kCoral = Color(0xFFFF7B6B);
const kCoralDeep = Color(0xFFE84E3A);
const kGreenFaint = Color(0xFFF1FBF6);
const kGreen = Color(0xFF3DC47E);
const kGreenDeep = Color(0xFF1A8F52);
const kGreenFaintest = Color(0xFFF4FDF8);
const kAmberFaint = Color(0xFFFFF8ED);
const kAmber = Color(0xFFFFB830);
const kPinkFaint = Color(0xFFFFF0F5);
const kPinkDeep = Color(0xFFE75480);
const kText = Color(0xFF1A2340);
const kSubtext = Color(0xFF6B80AA);

const _kShadow = BoxShadow(
  color: Color(0x40000000),
  blurRadius: 20,
  spreadRadius: 2,
  offset: Offset(0, 8),
);

TextStyle poppins({
  double fontSize = 15,
  FontWeight fontWeight = FontWeight.w400,
  Color color = kText,
}) => TextStyle(
  fontSize: fontSize,
  fontWeight: fontWeight,
  color: color,
  letterSpacing: 0.2,
);

// ── Circular Wave
class CircularWavePainter extends CustomPainter {
  final double animValue;
  CircularWavePainter({required this.animValue});

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final radii = [cx * 0.78, cx * 0.90, cx * 1.02, cx * 1.16];
    final colors = [
      kBlue.withValues(alpha: 0.22),
      kPurple.withValues(alpha: 0.16),
      kBluePastel.withValues(alpha: 0.12),
      kPurpleFaint.withValues(alpha: 0.25),
    ];
    final speeds = [1.0, 1.3, 0.8, 1.6];
    for (int w = 0; w < radii.length; w++) {
      final paint = Paint()
        ..color = colors[w]
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2;
      final path = Path();
      final r = radii[w];
      final amplitude = 7.0 - w * 1.2;
      for (int i = 0; i <= 360; i++) {
        final angle = i * pi / 180;
        final wave =
            amplitude * sin(angle * 3 + animValue * 2 * pi * speeds[w]);
        final x = cx + (r + wave) * cos(angle);
        final y = cy + (r + wave) * sin(angle);
        if (i == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      path.close();
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(CircularWavePainter old) => true;
}

class CircularWaveWidget extends StatefulWidget {
  final Widget child;
  final double size;
  const CircularWaveWidget({super.key, required this.child, this.size = 160});
  @override
  State<CircularWaveWidget> createState() => _CircularWaveWidgetState();
}

class _CircularWaveWidgetState extends State<CircularWaveWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 5),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _ctrl,
    builder: (_, __) => CustomPaint(
      painter: CircularWavePainter(animValue: _ctrl.value),
      child: SizedBox(
        width: widget.size,
        height: widget.size,
        child: Center(child: widget.child),
      ),
    ),
  );
}

// ── AppBar clipper ────────────────────────────────────────────────────────────
class _AppBarClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();
    path.lineTo(0, 0);
    path.lineTo(0, size.height);
    path.quadraticBezierTo(
      size.width / 2,
      size.height - 50,
      size.width,
      size.height,
    );
    path.lineTo(size.width, 0);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(_AppBarClipper old) => false;
}

// ── DashboardScreen ───────────────────────────────────────────────────────────

// Showcase keys — one per highlighted feature
final _scDashboard  = GlobalKey();
final _scSymptoms   = GlobalKey();
final _scBodyMap    = GlobalKey();
final _scProfile    = GlobalKey();
final _scHealth     = GlobalKey();
final _scHistory    = GlobalKey();
final _scSos        = GlobalKey();

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});
  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  List<String> weekStatus = List.filled(7, 'g');
  int currentDay = 0;
  final _scrollCtrl = ScrollController();
  bool _titleVisible = false;

  @override
  void initState() {
    super.initState();
    _scrollCtrl.addListener(() {
      final collapsed = _scrollCtrl.hasClients && _scrollCtrl.offset > 124;
      if (collapsed != _titleVisible) {
        setState(() => _titleVisible = collapsed);
      }
    });
  }

  @override
  void dispose() {
    _scrollCtrl.dispose();
    super.dispose();
  }

  Color getBarColor(String s) {
    if (s == 'green') return kGreen;
    if (s == 'red') return kCoral;
    return kBlueFaint;
  }

  int countRed() => weekStatus.where((s) => s == 'red').length;
  int countGreen() => weekStatus.where((s) => s == 'green').length;

  void markDay(String status) {
    setState(() {
      weekStatus[currentDay] = status;
      currentDay++;
    });
    if (currentDay >= 7) {
      Future.delayed(const Duration(milliseconds: 350), () {
        if (countRed() > 3) {
          _showSuggestions();
        } else {
          _resetWeek();
        }
      });
    }
  }

  void _resetWeek() => setState(() {
    weekStatus = List.filled(7, 'g');
    currentDay = 0;
  });

  void _showHealthPopup() {
    showDialog(
      context: context,
      barrierDismissible: false,
      barrierColor: kText.withValues(alpha: 0.3),
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 36),
        child: Container(
          padding: const EdgeInsets.fromLTRB(24, 30, 24, 24),
          decoration: BoxDecoration(
            color: kCard,
            borderRadius: BorderRadius.circular(32),
            border: Border.all(color: kBlueFaint, width: 1.5),
            boxShadow: const [_kShadow],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: kBlue,
                  shape: BoxShape.circle,
                  boxShadow: const [_kShadow],
                ),
                child: const Center(
                  child: Icon(
                    Icons.medical_services_rounded,
                    color: Colors.white,
                    size: 28,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                "Daily Check-In",
                style: poppins(fontSize: 20, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              Text("Day ${currentDay + 1} of 7  ·  How are you feeling?"),
              const SizedBox(height: 22),
              GestureDetector(
                onTap: () {
                  Navigator.pop(ctx);
                  markDay('green');
                },
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  decoration: BoxDecoration(
                    color: kGreen,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: const [_kShadow],
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.sentiment_satisfied_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Text(
                        "Feeling Good",
                        style: poppins(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              GestureDetector(
                onTap: () {
                  Navigator.pop(ctx);
                  markDay('red');
                },
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  decoration: BoxDecoration(
                    color: kCoral,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: const [_kShadow],
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.thermostat_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Text(
                        "Have Uneasiness",
                        style: poppins(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showSuggestions() {
    showDialog(
      context: context,
      barrierColor: kText.withValues(alpha: 0.3),
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 36),
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: kCard,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: kCoralFaint, width: 1.5),
            boxShadow: const [_kShadow],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: kCoral,
                  shape: BoxShape.circle,
                  boxShadow: const [_kShadow],
                ),
                child: const Center(
                  child: Icon(
                    Icons.warning_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                "Health Alert",
                style: poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: kCoralDeep,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                "3+ uneasy days. Please take care.",
                textAlign: TextAlign.center,
                style: poppins(fontSize: 11, color: kSubtext),
              ),
              const SizedBox(height: 12),
              ...[
                (
                  Icons.water_drop_rounded,
                  "Stay Hydrated",
                  "8+ glasses daily",
                  kBlueFaint,
                  kBlue,
                ),
                (
                  Icons.bedtime_rounded,
                  "Rest Well",
                  "7–8 hrs of sleep",
                  kPurpleFaint,
                  kPurple,
                ),
                (
                  Icons.restaurant_rounded,
                  "Eat Balanced",
                  "Fruits & veggies",
                  kGreenFaint,
                  kGreenDeep,
                ),
                (
                  Icons.self_improvement_rounded,
                  "Manage Stress",
                  "Breathe & stretch",
                  kAmberFaint,
                  kAmber,
                ),
                (
                  Icons.local_hospital_rounded,
                  "See a Doctor",
                  "If symptoms persist",
                  kCoralFaint,
                  kCoral,
                ),
              ].map(
                (e) => Container(
                  margin: const EdgeInsets.only(bottom: 6),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: e.$4,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: e.$5.withValues(alpha: 0.2)),
                  ),
                  child: Row(
                    children: [
                      Icon(e.$1, color: e.$5, size: 18),
                      const SizedBox(width: 10),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            e.$2,
                            style: poppins(
                              fontWeight: FontWeight.w600,
                              fontSize: 12,
                            ),
                          ),
                          Text(
                            e.$3,
                            style: poppins(fontSize: 10, color: kSubtext),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              GestureDetector(
                onTap: () {
                  Navigator.pop(ctx);
                  _resetWeek();
                },
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    color: kBlueDeep,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: const [_kShadow],
                  ),
                  child: Center(
                    child: Text(
                      "Start Fresh Week",
                      style: poppins(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(languageProvider);
    final trends = ref.watch(healthTrendsProvider);
    final assessments = ref.watch(assessmentsProvider);
    final days = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

    return ShowCaseWidget(
      builder: (ctx) {
        // Trigger showcase on first launch
        WidgetsBinding.instance.addPostFrameCallback((_) async {
          final prefs = await SharedPreferences.getInstance();
          final seen = prefs.getBool('showcase_seen') ?? false;
          if (!seen && mounted) {
            await prefs.setBool('showcase_seen', true);
            if (mounted) {
              ShowCaseWidget.of(ctx).startShowCase([
                _scDashboard,
                _scSymptoms,
                _scBodyMap,
                _scProfile,
                _scHealth,
                _scHistory,
                _scSos,
              ]);
            }
          }
        });
        return Scaffold(
      backgroundColor: const Color(0xFFF0F6FF),
      endDrawer: Drawer(
        backgroundColor: kCard,
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            DrawerHeader(
              decoration: const BoxDecoration(color: kBlueDeep),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  const CircleAvatar(
                    radius: 26,
                    backgroundColor: Colors.white30,
                    child: Icon(Icons.person, color: Colors.white, size: 26),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    "SympLY",
                    style: poppins(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  Text(
                    "Your AI Health Companion",
                    style: poppins(fontSize: 11, color: Colors.white70),
                  ),
                ],
              ),
            ),
            Showcase(
              key: _scProfile,
              title: '👤 Profile',
              description: 'View and update your health profile — age, blood group, allergies and medical history.',
              child: _drawerTile(
                Icons.person_rounded,
                "Profile",
                kBlue,
                kBlueFaint,
                onTap: () => Navigator.pushNamed(context, '/profile'),
              ),
            ),
            Showcase(
              key: _scHistory,
              title: '📋 History',
              description: 'Review all your past assessments and track how your health has changed over time.',
              child: _drawerTile(
                Icons.history_rounded,
                "History",
                kPurple,
                kPurpleFaint,
                onTap: () => Navigator.pushNamed(context, '/history'),
              ),
            ),
            _drawerTile(
              Icons.logout_rounded,
              "Logout",
              kCoral,
              kCoralFaint,
              onTap: () {},
            ),
          ],
        ),
      ),
      body: RefreshIndicator(
        color: kBlue,
        backgroundColor: kCard,
        onRefresh: () async {
          ref.read(assessmentsProvider.notifier).refresh();
          await ref.read(assessmentsProvider.notifier).syncPending();
        },
        child: CustomScrollView(
          controller: _scrollCtrl,
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverAppBar(
              expandedHeight: 180,
              floating: false,
              pinned: true,
              stretch: false,
              backgroundColor: Colors.transparent,
              surfaceTintColor: Colors.transparent,
              elevation: 0,
              // No title — keep collapsed bar invisible
              title: null,
              actions: [
                GestureDetector(
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const SosScreen()),
                  ),
                  child: Showcase(
                    key: _scSos,
                    title: '🆘 SOS',
                    description: 'Emergency button — tap to call for help instantly in a critical situation.',
                    targetShapeBorder: const CircleBorder(),
                    child: Container(
                      margin: const EdgeInsets.only(right: 16),
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: const Color(0xFFFFEBEE),
                        border: Border.all(
                          color: const Color(0xFFD32F2F),
                          width: 2.5,
                        ),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x40D32F2F),
                            blurRadius: 8,
                            offset: Offset(0, 3),
                          ),
                        ],
                      ),
                      child: const Center(
                        child: Text(
                          'SOS',
                          style: TextStyle(
                            color: Color(0xFFD32F2F),
                            fontSize: 11,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
              flexibleSpace: ClipPath(
                clipper: _AppBarClipper(),
                child: FlexibleSpaceBar(
                  collapseMode: CollapseMode.parallax,
                  // No title here — we overlay text manually in background
                  background: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.asset(
                        'assets/images/bg.jpeg',
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) =>
                            Container(color: kBlueDeep),
                      ),
                      // Dark gradient so text is readable
                      Container(
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Color(0x44000000), Color(0x88000000)],
                          ),
                        ),
                      ),
                      // SympLY name — positioned in lower-left, well above bottom
                      Positioned(
                        left: 20,
                        bottom: 48,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Stack(
                              children: [
                                Text(
                                  'SympLY',
                                  style: TextStyle(
                                    fontSize: 32,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 1,
                                    foreground: Paint()
                                      ..style = PaintingStyle.stroke
                                      ..strokeWidth = 2
                                      ..color = Colors.black38,
                                  ),
                                ),
                                const Text(
                                  'SympLY',
                                  style: TextStyle(
                                    fontSize: 32,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                    letterSpacing: 1,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            const Text(
                              'Your AI Health Companion',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: Colors.white70,
                                letterSpacing: 0.4,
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
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 14,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _QuickStats(trends: trends).animate().fadeIn(),
                    const SizedBox(height: 28),
                    // Weekly Health Tracker
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: kCard,
                        borderRadius: BorderRadius.circular(28),
                        border: Border.all(
                          color: kBluePastel.withValues(alpha: 0.4),
                          width: 1.5,
                        ),
                        boxShadow: const [_kShadow],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                "Weekly Health",
                                style: poppins(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: kPinkFaint,
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: kPinkDeep.withValues(alpha: 0.25),
                                    width: 1,
                                  ),
                                ),
                                child: Text(
                                  "Day ${currentDay < 7 ? currentDay + 1 : 7}/7",
                                  style: poppins(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: kPinkDeep,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              for (int i = 0; i < 7; i++)
                                Expanded(
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 2,
                                    ),
                                    child: Column(
                                      children: [
                                        Text(
                                          days[i],
                                          style: poppins(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                            color: i == currentDay
                                                ? kBlue
                                                : kSubtext,
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        AnimatedContainer(
                                          duration: const Duration(
                                            milliseconds: 500,
                                          ),
                                          curve: Curves.easeInOut,
                                          height: 10,
                                          decoration: BoxDecoration(
                                            color: getBarColor(weekStatus[i]),
                                            borderRadius: BorderRadius.circular(
                                              8,
                                            ),
                                            boxShadow: weekStatus[i] != 'g'
                                                ? [
                                                    BoxShadow(
                                                      color: getBarColor(
                                                        weekStatus[i],
                                                      ).withValues(alpha: 0.5),
                                                      blurRadius: 6,
                                                    ),
                                                  ]
                                                : [],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              _miniStat(
                                "${countGreen()}",
                                "Good",
                                kGreenFaint,
                                kGreenDeep,
                              ),
                              const SizedBox(width: 8),
                              _miniStat(
                                "${countRed()}",
                                "Uneasy",
                                kCoralFaint,
                                kCoralDeep,
                              ),
                              const Spacer(),
                              Showcase(
                                key: _scHealth,
                                title: '💚 Daily Health Check-In',
                                description: 'Log how you feel each day. After 7 days, SympLY gives you a weekly health summary.',
                                child: GestureDetector(
                                onTap: _showHealthPopup,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 9,
                                  ),
                                  decoration: BoxDecoration(
                                    color: kBlueFaint,
                                    borderRadius: BorderRadius.circular(22),
                                    border: Border.all(
                                      color: kBlue.withValues(alpha: 0.3),
                                      width: 1,
                                    ),
                                  ),
                                  child: Text(
                                    "Update",
                                    style: poppins(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: kBlue,
                                    ),
                                  ),
                                ),
                              ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 28),

                    // SympLY AI Container
                    Container(
                      padding: const EdgeInsets.fromLTRB(20, 10, 20, 10),
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: kGreenFaintest,
                        borderRadius: BorderRadius.circular(30),
                        border: Border.all(
                          color: kGreen.withValues(alpha: 0.3),
                          width: 1.5,
                        ),
                        boxShadow: const [_kShadow],
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            "SympLY AI",
                            style: GoogleFonts.poppins(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              color: kBlueDeep,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            "Start your symptom assessment",
                            style: poppins(fontSize: 13, color: kSubtext),
                          ),
                          const SizedBox(height: 10),
                          SizedBox(
                            height: 140,
                            child: Center(
                              child: CircularWaveWidget(
                                size: 120,
                                child: GestureDetector(
                                  onTap: () => showWhoIsThisForSheet(context),
                                  child: Showcase(
                                    key: _scDashboard,
                                    title: '🤖 AI Asistent',
                                    description: 'Your health hub. Tap the SympLY logo to start a new symptom assessment.',
                                    child: Container(
                                    width: 95,
                                    height: 95,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: Colors.white,
                                      boxShadow: const [_kShadow],
                                      border: Border.all(
                                        color: Colors.white,
                                        width: 3,
                                      ),
                                    ),
                                    child: const SimplyLogo(size: 89),
                                  ),
                                ),
                              ),
                            ),
                            )
                          ),
                           SizedBox(height: 6),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                width: 8,
                                height: 8,
                                decoration: const BoxDecoration(
                                  color: kGreen,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                "Online",
                                style: poppins(
                                  fontSize: 13,
                                  color: kGreen,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Expanded(
                                child: Showcase(
                                  key: _scBodyMap,
                                  title: '🫀 Body Map',
                                  description: 'Tap on a body part to pinpoint where you feel pain or discomfort.',
                                  child: _CTAButton(
                                    icon: Icons.accessibility_new_rounded,
                                    label: 'Body Map',
                                    subtitle: 'Tap body parts',
                                    color: kBlue,
                                    faint: kBlueFaint,
                                    onTap: () => Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => const BodyMapScreen(),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Showcase(
                                  key: _scSymptoms,
                                  title: '📝 Symptoms',
                                  description: 'Type or speak your symptoms. Our AI will analyse them and suggest a diagnosis.',
                                  child: _CTAButton(
                                    icon: Icons.edit_note_rounded,
                                    label: 'Symptoms',
                                    subtitle: 'Type or speak',
                                    color: kGreen,
                                    faint: kGreenFaint,
                                    onTap: () => showWhoIsThisForSheet(context),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 28),

                    // Recent Assessments
                    if (assessments.isNotEmpty) ...[
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            "Recent Assessments",
                            style: poppins(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          GestureDetector(
                            onTap: () =>
                                Navigator.pushNamed(context, '/history'),
                            child: Text(
                              "See all",
                              style: poppins(
                                fontSize: 12,
                                color: kBlue,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      ...assessments.take(5).indexed.map((entry) {
                        final i = entry.$1;
                        final a = entry.$2;
                        return _AssessmentTile(assessment: a)
                            .animate()
                            .fadeIn(
                              delay: Duration(
                                milliseconds: 300 + i.toInt() * 60,
                              ),
                            )
                            .slideX(begin: 0.05);
                      }),
                    ],

                    // Daily Tips
                    const SizedBox(height: 28),
                    ...[
                      (
                        Icons.water_drop_rounded,
                        "Stay Hydrated",
                        "Drink 8+ glasses of water daily to keep your body functioning well",
                        const Color(0xFFDEEEFF),
                        const Color(0xFF2E6FBF),
                      ),
                      (
                        Icons.directions_walk_rounded,
                        "Move Every Hour",
                        "Short walks improve circulation, mood, and energy throughout the day",
                        const Color(0xFFFFEDE8),
                        const Color(0xFFBF4A30),
                      ),
                    ].map(
                      (tip) => _tipCard(tip.$1, tip.$2, tip.$3, tip.$4, tip.$5),
                    ),
                    const SizedBox(height: 80),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    ); // end Scaffold
      }, // end builder
    ); // end ShowCaseWidget
  }  // end build

  Widget _tipCard(
    IconData icon,
    String title,
    String body,
    Color bg,
    Color accent,
  ) => Container(
    margin: const EdgeInsets.only(bottom: 16),
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    decoration: BoxDecoration(
      color: bg,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: accent, width: 1.5),
      boxShadow: const [_kShadow],
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 4,
          height: 48,
          decoration: BoxDecoration(
            color: accent,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: poppins(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: kText,
                ),
              ),
              const SizedBox(height: 4),
              Text(body, style: poppins(fontSize: 12, color: kSubtext)),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _miniStat(String count, String label, Color bg, Color textColor) =>
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: textColor.withValues(alpha: 0.25)),
        ),
        child: Text(
          "$label  $count",
          style: poppins(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: textColor,
          ),
        ),
      );

  Widget _drawerTile(
    IconData icon,
    String label,
    Color accent,
    Color bg, {
    required VoidCallback onTap,
  }) => ListTile(
    contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
    leading: Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [_kShadow],
      ),
      child: Icon(icon, color: accent, size: 20),
    ),
    title: Text(
      label,
      style: poppins(fontSize: 14, fontWeight: FontWeight.w600),
    ),
    onTap: onTap,
  );
}

// ── Quick Stats ───────────────────────────────────────────────────────────────
class _QuickStats extends StatelessWidget {
  final HealthTrends trends;
  const _QuickStats({required this.trends});
  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: _StatCard(
          label: 'Total Checks',
          sublabel: 'All time',
          value: '${trends.totalAssessments}',
          bg: const Color(0xFFDFF5E8),
          valueColor: const Color(0xFF1A6B3A),
        ),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: _StatCard(
          label: 'This Month',
          sublabel: 'Current month',
          value: '${trends.monthlyCount}',
          bg: const Color(0xFFDEEEFF),
          valueColor: const Color(0xFF1A5FA8),
        ),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: _StatCard(
          label: 'High Risk',
          sublabel: 'Total',
          value: '${trends.riskDistribution['high'] ?? 0}',
          bg: const Color(0xFFFFE4E4),
          valueColor: const Color(0xFF8B3A3A),
        ),
      ),
    ],
  );
}

class _StatCard extends StatelessWidget {
  final String label, sublabel, value;
  final Color bg, valueColor;
  const _StatCard({
    required this.label,
    required this.sublabel,
    required this.value,
    required this.bg,
    required this.valueColor,
  });
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: bg,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: valueColor.withValues(alpha: 0.25), width: 1.2),
      boxShadow: const [_kShadow],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: TextStyle(
            color: valueColor,
            fontSize: 28,
            fontWeight: FontWeight.w700,
            height: 1.1,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: poppins(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: kText,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        Text(
          sublabel,
          style: poppins(fontSize: 10, color: kSubtext),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    ),
  );
}

// ── CTA Button ────────────────────────────────────────────────────────────────
class _CTAButton extends StatelessWidget {
  final IconData icon;
  final String label, subtitle;
  final Color color, faint;
  final VoidCallback onTap;
  const _CTAButton({
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.color,
    required this.faint,
    required this.onTap,
  });
  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
      decoration: BoxDecoration(
        color: faint,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.3)),
        boxShadow: const [_kShadow],
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: poppins(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: color,
                ),
              ),
              Text(subtitle, style: poppins(fontSize: 11, color: kSubtext)),
            ],
          ),
        ],
      ),
    ),
  );
}

// ── Assessment Tile ───────────────────────────────────────────────────────────
class _AssessmentTile extends StatelessWidget {
  final Assessment assessment;
  const _AssessmentTile({required this.assessment});
  @override
  Widget build(BuildContext context) {
    final a = assessment;
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => AssessmentResultScreen(assessment: a),
        ),
      ),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: kCard,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: kBluePastel.withValues(alpha: 0.25)),
          boxShadow: const [_kShadow],
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: a.riskColor.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(a.riskIcon, color: a.riskColor, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    a.symptoms.isNotEmpty
                        ? a.symptoms.take(3).join(', ')
                        : '${a.muscleIds.length} muscle areas',
                    style: poppins(fontSize: 13, fontWeight: FontWeight.w500),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 3),
                  Text(
                    DateFormat('MMM d, yyyy · h:mm a').format(a.timestamp),
                    style: poppins(fontSize: 11, color: kSubtext),
                  ),
                ],
              ),
            ),
            RiskBadge(level: a.riskLevel),
            const SizedBox(width: 8),
            const Icon(Icons.chevron_right_rounded, color: kSubtext, size: 18),
          ],
        ),
      ),
    );
  }
}
