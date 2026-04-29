import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';
import '../symptom_input/symptom_input_screen.dart';

// ── Theme tokens ──────────────────────────────────────────────────────────────
const _kBg = Color(0xFFF0F6FF);
const _kCard = Color(0xFFFFFFFF);
const _kBlue = Color(0xFF4E90E8);
const _kBlueDeep = Color(0xFF2563C8);
const _kBluePastel = Color(0xFF9FC3F8);
const _kBlueFaint = Color(0xFFE8F2FF);
const _kText = Color(0xFF1A2340);
const _kSubtext = Color(0xFF6B80AA);

const _kShadow = BoxShadow(
  color: Color(0x40000000),
  blurRadius: 18,
  spreadRadius: 1,
  offset: Offset(0, 6),
);

TextStyle _p({
  double size = 16,
  FontWeight w = FontWeight.w400,
  Color c = _kText,
}) => TextStyle(fontSize: size, fontWeight: w, color: c, letterSpacing: 0.2);

// ── Body region ───────────────────────────────────────────────────────────────
class _Region {
  final String id, label, emoji;
  final List<String> symptoms;
  final double rx, ry, rw, rh;
  const _Region({
    required this.id,
    required this.label,
    required this.emoji,
    required this.symptoms,
    required this.rx,
    required this.ry,
    required this.rw,
    required this.rh,
  });
}

const _regions = [
  _Region(
    id: 'head',
    label: 'Head & Brain',
    emoji: '🧠',
    symptoms: [
      'Headache',
      'Dizziness',
      'Migraine',
      'Memory issues',
      'Confusion',
    ],
    rx: 0.35,
    ry: 0.01,
    rw: 0.30,
    rh: 0.09,
  ),
  _Region(
    id: 'neck',
    label: 'Neck & Throat',
    emoji: '🫁',
    symptoms: ['Sore throat', 'Neck pain', 'Stiffness', 'Swollen lymph nodes'],
    rx: 0.38,
    ry: 0.10,
    rw: 0.24,
    rh: 0.06,
  ),
  _Region(
    id: 'chest',
    label: 'Heart & Lungs',
    emoji: '❤️',
    symptoms: ['Chest pain', 'Shortness of breath', 'Palpitations', 'Cough'],
    rx: 0.20,
    ry: 0.16,
    rw: 0.60,
    rh: 0.14,
  ),
  _Region(
    id: 'abdomen',
    label: 'Abdomen',
    emoji: '🫀',
    symptoms: ['Abdominal pain', 'Nausea', 'Bloating', 'Indigestion', 'Cramps'],
    rx: 0.22,
    ry: 0.30,
    rw: 0.56,
    rh: 0.13,
  ),
  _Region(
    id: 'lower_abdomen',
    label: 'Lower Abdomen',
    emoji: '🫃',
    symptoms: [
      'Lower abdominal pain',
      'Bladder issues',
      'Pelvic pain',
      'Constipation',
    ],
    rx: 0.25,
    ry: 0.43,
    rw: 0.50,
    rh: 0.10,
  ),
  _Region(
    id: 'left_shoulder',
    label: 'Left Shoulder',
    emoji: '💪',
    symptoms: ['Shoulder pain', 'Limited range of motion', 'Muscle strain'],
    rx: 0.05,
    ry: 0.16,
    rw: 0.17,
    rh: 0.12,
  ),
  _Region(
    id: 'right_shoulder',
    label: 'Right Shoulder',
    emoji: '💪',
    symptoms: ['Shoulder pain', 'Limited range of motion', 'Muscle strain'],
    rx: 0.78,
    ry: 0.16,
    rw: 0.17,
    rh: 0.12,
  ),
  _Region(
    id: 'left_arm',
    label: 'Left Arm',
    emoji: '🦾',
    symptoms: ['Arm pain', 'Weakness', 'Numbness', 'Tingling'],
    rx: 0.03,
    ry: 0.28,
    rw: 0.15,
    rh: 0.22,
  ),
  _Region(
    id: 'right_arm',
    label: 'Right Arm',
    emoji: '🦾',
    symptoms: ['Arm pain', 'Weakness', 'Numbness', 'Tingling'],
    rx: 0.82,
    ry: 0.28,
    rw: 0.15,
    rh: 0.22,
  ),
  _Region(
    id: 'left_hand',
    label: 'Left Hand',
    emoji: '✋',
    symptoms: ['Hand pain', 'Swelling', 'Stiffness', 'Carpal tunnel'],
    rx: 0.01,
    ry: 0.50,
    rw: 0.13,
    rh: 0.09,
  ),
  _Region(
    id: 'right_hand',
    label: 'Right Hand',
    emoji: '✋',
    symptoms: ['Hand pain', 'Swelling', 'Stiffness', 'Carpal tunnel'],
    rx: 0.86,
    ry: 0.50,
    rw: 0.13,
    rh: 0.09,
  ),
  _Region(
    id: 'left_thigh',
    label: 'Left Thigh',
    emoji: '🦵',
    symptoms: ['Thigh pain', 'Muscle cramp', 'Weakness', 'Swelling'],
    rx: 0.22,
    ry: 0.54,
    rw: 0.24,
    rh: 0.18,
  ),
  _Region(
    id: 'right_thigh',
    label: 'Right Thigh',
    emoji: '🦵',
    symptoms: ['Thigh pain', 'Muscle cramp', 'Weakness', 'Swelling'],
    rx: 0.54,
    ry: 0.54,
    rw: 0.24,
    rh: 0.18,
  ),
  _Region(
    id: 'left_knee',
    label: 'Left Knee',
    emoji: '🦴',
    symptoms: ['Knee pain', 'Swelling', 'Stiffness', 'Clicking sound'],
    rx: 0.24,
    ry: 0.72,
    rw: 0.20,
    rh: 0.08,
  ),
  _Region(
    id: 'right_knee',
    label: 'Right Knee',
    emoji: '🦴',
    symptoms: ['Knee pain', 'Swelling', 'Stiffness', 'Clicking sound'],
    rx: 0.56,
    ry: 0.72,
    rw: 0.20,
    rh: 0.08,
  ),
  _Region(
    id: 'left_leg',
    label: 'Left Lower Leg',
    emoji: '🦵',
    symptoms: ['Leg pain', 'Calf cramp', 'Shin splints', 'Swelling'],
    rx: 0.24,
    ry: 0.80,
    rw: 0.20,
    rh: 0.12,
  ),
  _Region(
    id: 'right_leg',
    label: 'Right Lower Leg',
    emoji: '🦵',
    symptoms: ['Leg pain', 'Calf cramp', 'Shin splints', 'Swelling'],
    rx: 0.56,
    ry: 0.80,
    rw: 0.20,
    rh: 0.12,
  ),
  _Region(
    id: 'left_foot',
    label: 'Left Foot',
    emoji: '🦶',
    symptoms: ['Foot pain', 'Plantar fasciitis', 'Ankle pain', 'Swelling'],
    rx: 0.22,
    ry: 0.92,
    rw: 0.22,
    rh: 0.07,
  ),
  _Region(
    id: 'right_foot',
    label: 'Right Foot',
    emoji: '🦶',
    symptoms: ['Foot pain', 'Plantar fasciitis', 'Ankle pain', 'Swelling'],
    rx: 0.56,
    ry: 0.92,
    rw: 0.22,
    rh: 0.07,
  ),
];

// ── Screen ────────────────────────────────────────────────────────────────────
class BodyMapScreen extends StatefulWidget {
  const BodyMapScreen({super.key});
  @override
  State<BodyMapScreen> createState() => _BodyMapScreenState();
}

class _BodyMapScreenState extends State<BodyMapScreen>
    with SingleTickerProviderStateMixin {
  late VideoPlayerController _vpc;
  bool _videoReady = false;
  bool _videoError = false;
  late AnimationController _pulseCtrl;

  // Currently selected region + its tap position (relative 0–1 within video)
  _Region? _selected;
  double _tapRx = 0.5; // relative x center of tapped region
  double _tapRy = 0.5; // relative y center of tapped region

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);

    _vpc = VideoPlayerController.asset('assets/bo_video.mp4')
      ..setLooping(true)
      ..initialize()
          .then((_) {
            if (mounted) {
              setState(() => _videoReady = true);
              _vpc.play();
            }
          })
          .catchError((_) {
            if (mounted) setState(() => _videoError = true);
          });
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    _vpc.dispose();
    super.dispose();
  }

  void _onTap(_Region r) {
    HapticFeedback.lightImpact();
    _vpc.pause();
    setState(() {
      _selected = r;
      // Center of the tapped region
      _tapRx = r.rx + r.rw / 2;
      _tapRy = r.ry + r.rh / 2;
    });
  }

  void _dismiss() {
    setState(() => _selected = null);
    _vpc.play();
  }

  void _goToSymptoms(_Region r) {
    HapticFeedback.mediumImpact();
    _dismiss();
    Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder: (_, a, __) => SymptomInputScreen(
          muscleIds: {r.id},
          prefilledSymptoms: r.symptoms,
        ),
        transitionsBuilder: (_, anim, __, child) => SlideTransition(
          position: Tween(
            begin: const Offset(0, 1),
            end: Offset.zero,
          ).animate(CurvedAnimation(parent: anim, curve: Curves.easeOutCubic)),
          child: child,
        ),
      ),
    ).then((_) {
      if (mounted) _vpc.play();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kBg,
      appBar: AppBar(
        backgroundColor: _kBg,
        elevation: 0,
        centerTitle: true,
        title: Text(
          'Body Map',
          style: _p(size: 24, w: FontWeight.w800, c: _kBlueDeep),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 20, color: _kText),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          if (_videoReady)
            Container(
              margin: const EdgeInsets.only(right: 10),
              decoration: BoxDecoration(
                color: _kBlueFaint,
                borderRadius: BorderRadius.circular(10),
              ),
              child: IconButton(
                icon: Icon(
                  _vpc.value.isPlaying
                      ? Icons.pause_rounded
                      : Icons.play_arrow_rounded,
                  color: _kBlueDeep,
                  size: 22,
                ),
                onPressed: () => setState(
                  () => _vpc.value.isPlaying ? _vpc.pause() : _vpc.play(),
                ),
              ),
            ),
        ],
      ),
      body: GestureDetector(
        // Tap outside the info panel to dismiss
        onTap: _selected != null ? _dismiss : null,
        behavior: HitTestBehavior.translucent,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Instruction banner ──────────────────────────────────────
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 16,
                ),
                decoration: BoxDecoration(
                  color: _kCard,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: _kBluePastel.withValues(alpha: 0.7),
                  ),
                  boxShadow: const [_kShadow],
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: _kBlueFaint,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.touch_app_rounded,
                        color: _kBlueDeep,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Tap a body part',
                            style: _p(
                              size: 15,
                              w: FontWeight.w800,
                              c: _kBlueDeep,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'Info panel appears beside the region. Tap Assess to start AI check.',
                            style: _p(size: 12, c: _kSubtext),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // ── Video + overlay ─────────────────────────────────────────
              Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: _kBg,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: _kBluePastel.withValues(alpha: 0.5),
                  ),
                  boxShadow: const [_kShadow],
                ),
                clipBehavior: Clip.antiAlias,
                child: _videoError
                    ? _placeholder(
                        'Video unavailable',
                        Icons.broken_image_outlined,
                      )
                    : !_videoReady
                    ? _placeholder('Loading body map...', null)
                    : AspectRatio(
                        aspectRatio: _vpc.value.aspectRatio,
                        child: LayoutBuilder(
                          builder: (ctx, constraints) {
                            final w = constraints.maxWidth;
                            final h = constraints.maxHeight;
                            return Stack(
                              children: [
                                // Video
                                Positioned.fill(child: VideoPlayer(_vpc)),

                                // Highlight selected region
                                if (_selected != null)
                                  Positioned(
                                    left: _selected!.rx * w,
                                    top: _selected!.ry * h,
                                    width: _selected!.rw * w,
                                    height: _selected!.rh * h,
                                    child: Container(
                                      decoration: BoxDecoration(
                                        color: _kBlue.withValues(alpha: 0.18),
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(
                                          color: _kBlueDeep.withValues(
                                            alpha: 0.6,
                                          ),
                                          width: 1.5,
                                        ),
                                      ),
                                    ),
                                  ),

                                // Tappable overlays
                                ..._regions.map(
                                  (r) => Positioned(
                                    left: r.rx * w,
                                    top: r.ry * h,
                                    width: r.rw * w,
                                    height: r.rh * h,
                                    child: GestureDetector(
                                      onTap: () => _onTap(r),
                                      child: Container(
                                        color: Colors.transparent,
                                      ),
                                    ),
                                  ),
                                ),

                                // ── Inline info panel ─────────────────────
                                if (_selected != null)
                                  _InfoPanel(
                                    region: _selected!,
                                    tapRx: _tapRx,
                                    tapRy: _tapRy,
                                    videoW: w,
                                    videoH: h,
                                    onDismiss: _dismiss,
                                    onAssess: () => _goToSymptoms(_selected!),
                                  ),
                              ],
                            );
                          },
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _placeholder(String msg, IconData? icon) => Container(
    height: 300,
    alignment: Alignment.center,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null)
          Icon(icon, color: _kSubtext, size: 48)
        else
          const CircularProgressIndicator(color: _kBlue, strokeWidth: 2.5),
        const SizedBox(height: 12),
        Text(msg, style: _p(size: 14, c: _kSubtext)),
      ],
    ),
  );
}

// ── Inline info panel ─────────────────────────────────────────────────────────
class _InfoPanel extends StatelessWidget {
  final _Region region;
  final double tapRx, tapRy, videoW, videoH;
  final VoidCallback onDismiss, onAssess;

  const _InfoPanel({
    required this.region,
    required this.tapRx,
    required this.tapRy,
    required this.videoW,
    required this.videoH,
    required this.onDismiss,
    required this.onAssess,
  });

  @override
  Widget build(BuildContext context) {
    const panelW = 160.0;
    const panelH = 220.0; // approximate max height
    const margin = 6.0;

    // Decide left or right: if tapped region center is in left half → show on right, else left
    final showOnRight = tapRx < 0.5;
    final regionCenterY = tapRy * videoH;

    double left;
    if (showOnRight) {
      // Place panel to the right of the region's right edge
      left = (region.rx + region.rw) * videoW + margin;
      // Clamp so it doesn't go off screen
      if (left + panelW > videoW) left = videoW - panelW - margin;
    } else {
      // Place panel to the left of the region's left edge
      left = region.rx * videoW - panelW - margin;
      if (left < margin) left = margin;
    }

    // Vertical: center on the tapped region, clamped
    double top = regionCenterY - panelH / 2;
    top = top.clamp(margin, videoH - panelH - margin);

    return Positioned(
      left: left,
      top: top,
      width: panelW,
      child: GestureDetector(
        onTap: () {}, // absorb taps so outer dismiss doesn't fire
        child: AnimatedOpacity(
          opacity: 1.0,
          duration: const Duration(milliseconds: 200),
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: _kCard.withValues(alpha: 0.97),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: _kBluePastel, width: 1.2),
              boxShadow: const [_kShadow],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                // Header row
                Row(
                  children: [
                    Text(region.emoji, style: const TextStyle(fontSize: 20)),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        region.label,
                        style: _p(size: 11, w: FontWeight.w800, c: _kBlueDeep),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    GestureDetector(
                      onTap: onDismiss,
                      child: const Icon(
                        Icons.close,
                        size: 14,
                        color: _kSubtext,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                const Divider(height: 1, color: _kBlueFaint),
                const SizedBox(height: 8),

                // Symptoms list
                ...region.symptoms
                    .take(4)
                    .map(
                      (s) => Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Padding(
                              padding: EdgeInsets.only(top: 4),
                              child: CircleAvatar(
                                radius: 3,
                                backgroundColor: _kBlue,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                s,
                                style: _p(size: 10, c: _kText),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                if (region.symptoms.length > 4)
                  Text(
                    '+${region.symptoms.length - 4} more',
                    style: _p(size: 9, c: _kSubtext),
                  ),

                const SizedBox(height: 10),

                // Assess button
                SizedBox(
                  width: double.infinity,
                  height: 32,
                  child: ElevatedButton(
                    onPressed: onAssess,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _kBlueDeep,
                      foregroundColor: Colors.white,
                      padding: EdgeInsets.zero,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      elevation: 0,
                    ),
                    child: Text(
                      'Assess',
                      style: _p(size: 11, w: FontWeight.w700, c: Colors.white),
                    ),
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
