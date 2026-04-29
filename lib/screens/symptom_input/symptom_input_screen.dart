import 'package:avatar_glow/avatar_glow.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../models/user_model.dart';
import '../../providers/providers.dart';
import '../../services/voice_service.dart';
import '../../utils/theme.dart';
import '../assessment_result/assessment_result_screen.dart';
import 'package:google_generative_ai/google_generative_ai.dart';

// ── Symptom metadata ──────────────────────────────────────────────────────────

class SymptomData {
  double intensity; // 0.0 – 1.0
  String duration;

  SymptomData({this.intensity = 0.5, this.duration = '1 day'});

  /// Human-readable string passed to AI
  String toContext(String name) =>
      '$name (intensity: ${(intensity * 100).round()}%, duration: $duration)';
}

const _durations = ['1 day', '2–3 days', '1 week', '2 weeks', '1 month+'];

// ── Screen ────────────────────────────────────────────────────────────────────

class SymptomInputScreen extends ConsumerStatefulWidget {
  final Set<String> muscleIds;
  final List<String> prefilledSymptoms;
  final List<String> patientContext; // extra context from "who is this for"
  const SymptomInputScreen({
    super.key,
    this.muscleIds = const {},
    this.prefilledSymptoms = const [],
    this.patientContext = const [],
  });
  @override
  ConsumerState<SymptomInputScreen> createState() => _SymptomInputScreenState();
}

class _SymptomInputScreenState extends ConsumerState<SymptomInputScreen> {
  final _ctrl = TextEditingController();

  /// symptom name → metadata
  final Map<String, SymptomData> _selected = {};

  bool _analyzing = false;
  String _loadingStep = '';
  bool _validating = false;
  bool _loadingAdvanced = false;
  bool _isListening = false;
  String _partial = '';
  String? _voiceError;
  final List<String> advanceSymptoms = [];
  GenerativeModel? _model;

  @override
  void initState() {
    super.initState();
    for (final s in widget.prefilledSymptoms) {
      _selected[s] = SymptomData();
    }
    _model = GenerativeModel(
      model: 'gemini-2.5-flash',
      apiKey: "AIzaSyBUls0StXYTH1bpw_FQlIISw9RU4VNJ2J0",
    );
  }

  Future<void> advanceSymptom() async {
    if (_selected.isEmpty || _model == null) return;
    setState(() {
      _loadingAdvanced = true;
      advanceSymptoms.clear();
    });
    try {
      final prompt =
          '''
        You are a medical expert.
        User symptoms: ${_selected.keys.join(", ")}
        Give exactly 5 possible advanced or related symptoms:
        - Use simple language
        - No medical jargon
        - Output only bullet points, one per line
        - Consider combinations
        - Return no more than 5 items
      ''';
      final response = await _model!.generateContent([Content.text(prompt)]);
      final parsed = response.text
              ?.split('\n')
              .map((e) => e.replaceAll(RegExp(r'^[•\-\*\d\.\s]+'), '').trim())
              .where((e) => e.isNotEmpty)
              .take(5)
              .toList() ??
          [];
      if (mounted) {
        setState(() {
          advanceSymptoms.clear();
          advanceSymptoms.addAll(parsed);
        });
      }
    } catch (_) {
      if (mounted) setState(() => advanceSymptoms.clear());
    } finally {
      if (mounted) setState(() => _loadingAdvanced = false);
    }
  }

  static const _common = [
    ('Fever', Icons.thermostat_rounded),
    ('Cough', Icons.air_rounded),
    ('Headache', Icons.psychology_rounded),
    ('Fatigue', Icons.battery_0_bar_rounded),
    ('Sore Throat', Icons.mic_off_rounded),
    ('Nausea', Icons.sick_rounded),
    ('Chest Pain', Icons.favorite_border_rounded),
    ('Shortness of Breath', Icons.air_rounded),
    ('Back Pain', Icons.accessibility_new_rounded),
    ('Joint Pain', Icons.sports_gymnastics_rounded),
    ('Dizziness', Icons.rotate_right_rounded),
    ('Vomiting', Icons.warning_amber_rounded),
    ('Abdominal Pain', Icons.medical_services_outlined),
    ('Muscle Pain', Icons.fitness_center_rounded),
    ('Runny Nose', Icons.water_drop_rounded),
  ];

  @override
  void dispose() {
    _ctrl.dispose();
    ref.read(voiceServiceProvider).cancel();
    super.dispose();
  }

  void _addDirect(String s) {
    final v = s.trim();
    if (v.isNotEmpty && !_selected.containsKey(v)) {
      setState(() => _selected[v] = SymptomData());
    }
    advanceSymptom();
  }

  /// Uses Gemini to classify whether the input is a genuine human medical symptom.
  /// Returns null if it IS a symptom, or a rejection reason string if it is NOT.
  Future<String?> _classifyWithGemini(String input) async {
    if (_model == null) return null; // allow through if model unavailable
    try {
      final response = await _model!.generateContent([
        Content.text('''
You are a strict medical input validator.
The user typed: "$input"

Decide if this is a genuine human medical symptom (e.g. fever, headache, chest pain, nausea).

Rules:
- A symptom is a physical or psychological sensation/condition a person can experience.
- Names of people (John, Maria), animals (dog, cat), plants (rose, oak), objects (car, phone), places, numbers, or random words are NOT symptoms.
- Common misspellings of real symptoms are OK (e.g. "fver" → fever).

Reply in EXACTLY this format (no extra text):
VALID
or
INVALID: <one short reason why, max 8 words>
'''),
      ]);

      final text = response.text?.trim() ?? '';
      if (text.toUpperCase().startsWith('VALID')) return null; // it's a symptom
      // Extract reason after "INVALID:"
      final reason = text.contains(':')
          ? text.substring(text.indexOf(':') + 1).trim()
          : 'Not a medical symptom';
      return reason;
    } catch (_) {
      return null; // on error, allow through
    }
  }

  /// Validates typed input using Gemini before adding.
  /// Common/advanced chips skip validation — they're already known symptoms.
  Future<void> _add(String s) async {
    final v = s.trim();
    if (v.isEmpty || _selected.containsKey(v)) return;

    // Skip validation for chips — already verified
    final isKnownChip =
        _common.any((c) => c.$1.toLowerCase() == v.toLowerCase()) ||
            advanceSymptoms.any((a) => a.toLowerCase() == v.toLowerCase());
    if (isKnownChip) {
      _addDirect(v);
      return;
    }

    // Fast local reject: purely numeric or ≤2 chars
    if (v.length <= 2 || RegExp(r'^\d+$').hasMatch(v)) {
      _showInvalidAlert(v, 'Looks like a number or too short to be a symptom');
      return;
    }

    setState(() => _validating = true);
    final rejection = await _classifyWithGemini(v);
    if (!mounted) return;
    setState(() => _validating = false);

    if (rejection == null) {
      _addDirect(v);
    } else {
      _showInvalidAlert(v, rejection);
    }
  }

  void _showInvalidAlert(String input, String reason) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.kCard,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        icon: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppTheme.kAccentOrange.withValues(alpha: 0.12),
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.block_rounded,
              color: AppTheme.kAccentOrange, size: 30),
        ),
        title: const Text(
          'Not a Valid Symptom',
          style: TextStyle(
              color: AppTheme.kTextPrimary,
              fontWeight: FontWeight.w700,
              fontSize: 16),
          textAlign: TextAlign.center,
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // The rejected input
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: AppTheme.kHigh.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                    color: AppTheme.kHigh.withValues(alpha: 0.25)),
              ),
              child: Text(
                '"$input"',
                style: const TextStyle(
                    color: AppTheme.kHigh,
                    fontWeight: FontWeight.w600,
                    fontSize: 14),
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 12),
            // Gemini's reason
            Text(
              reason,
              style: const TextStyle(
                  color: AppTheme.kTextSecondary,
                  fontSize: 13,
                  height: 1.5),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            // Hint
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppTheme.kAccent.withValues(alpha: 0.07),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text(
                'Try entering a medical symptom like:\nFever · Headache · Chest Pain · Nausea',
                style: TextStyle(
                    color: AppTheme.kAccent,
                    fontSize: 12,
                    height: 1.5),
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.kAccent,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
              padding:
                  const EdgeInsets.symmetric(horizontal: 32, vertical: 10),
            ),
            child: const Text('Got it',
                style: TextStyle(color: Colors.white, fontSize: 14)),
          ),
        ],
      ),
    );
  }

  void _remove(String s) => setState(() => _selected.remove(s));

  // ── combined intensity (average of all selected) ──────────────────────────
  double get _combinedIntensity {
    if (_selected.isEmpty) return 0;
    return _selected.values.map((d) => d.intensity).reduce((a, b) => a + b) /
        _selected.length;
  }

  Color _intensityColor(double v) {
    if (v < 0.35) return AppTheme.kGreenDeep;
    if (v < 0.65) return AppTheme.kAccentOrange;
    return AppTheme.kHigh;
  }

  String _intensityLabel(double v) {
    if (v < 0.35) return 'Mild';
    if (v < 0.65) return 'Moderate';
    return 'Severe';
  }

  // ── Voice ──────────────────────────────────────────────────────────────────

  Future<void> _toggleVoice() async {
    final voice = ref.read(voiceServiceProvider);
    if (_isListening) {
      await voice.stop();
      setState(() {
        _isListening = false;
        _partial = '';
      });
      return;
    }
    setState(() {
      _isListening = true;
      _partial = '';
      _voiceError = null;
    });
    final result = await voice.startListening(
      onPartial: (text) {
        if (mounted) setState(() => _partial = text);
      },
      onFinal: (text) {
        if (mounted && text.isNotEmpty) {
          setState(() => _partial = '');
          _parseVoice(text);
        }
      },
      onError: (err) {
        if (mounted) {
          setState(() {
            _isListening = false;
            _partial = '';
            _voiceError = err;
          });
        }
      },
      onDone: () {
        if (mounted)
          setState(() {
            _isListening = false;
            _partial = '';
          });
      },
    );
    if (!mounted) return;
    switch (result) {
      case VoiceStartResult.started:
        break;
      case VoiceStartResult.denied:
        setState(() {
          _isListening = false;
          _voiceError = 'Microphone permission denied. Tap to try again.';
        });
      case VoiceStartResult.permanentlyDenied:
        setState(() {
          _isListening = false;
          _voiceError = 'Microphone blocked. Enable it in App Settings.';
        });
        _showPermissionDialog();
      case VoiceStartResult.unavailable:
        setState(() {
          _isListening = false;
          _voiceError = 'Speech recognition not available on this device.';
        });
    }
  }

  void _showPermissionDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.kCard,
        title: const Text(
          'Microphone Permission',
          style: TextStyle(color: AppTheme.kTextPrimary),
        ),
        content: const Text(
          'Microphone access is permanently denied.\n\nGo to App Settings → Permissions → Microphone and enable it.',
          style: TextStyle(color: AppTheme.kTextSecondary, height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text(
              'Cancel',
              style: TextStyle(color: AppTheme.kTextSecondary),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              openAppSettings();
            },
            child: const Text('Open Settings'),
          ),
        ],
      ),
    );
  }

  void _parseVoice(String input) {
    final lower = input.toLowerCase();
    bool matched = false;
    for (final (name, _) in _common) {
      if (lower.contains(name.toLowerCase()) && !_selected.containsKey(name)) {
        setState(() => _selected[name] = SymptomData());
        matched = true;
      }
    }
    if (!matched) {
      final cleaned = input.trim();
      if (cleaned.isNotEmpty) {
        // Validate free-text voice input against dataset
        _add(cleaned[0].toUpperCase() + cleaned.substring(1));
      }
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Heard: "$input"'),
        duration: const Duration(seconds: 2),
        backgroundColor: AppTheme.kCard,
      ),
    );
  }

  // ── Analyze ────────────────────────────────────────────────────────────────

  Future<void> _analyze() async {
    if (_selected.isEmpty && widget.muscleIds.isEmpty) return;
    setState(() {
      _analyzing = true;
      _loadingStep = 'Preparing symptoms…';
    });
    try {
      final profile =
          ref.read(userProfileProvider) ??
          UserProfile.empty(ref.read(authStateProvider).value?.uid ?? 'guest');

      final enrichedSymptoms = _selected.entries
          .map((e) => e.value.toContext(e.key))
          .toList();

      // Append patient context (profile info or family member details)
      if (widget.patientContext.isNotEmpty) {
        enrichedSymptoms.addAll(widget.patientContext);
      }

      if (mounted) setState(() => _loadingStep = 'Running ML models…');
      await Future.delayed(const Duration(milliseconds: 300));

      if (mounted) setState(() => _loadingStep = 'Predicting disease…');

      final assessment = await ref
          .read(assessmentsProvider.notifier)
          .analyze(
            symptoms: enrichedSymptoms,
            muscleIds: widget.muscleIds.toList(),
            profile: profile,
            ai: ref.read(aiServiceProvider),
          );

      if (mounted) setState(() => _loadingStep = 'Generating report…');
      await Future.delayed(const Duration(milliseconds: 250));

      if (mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => AssessmentResultScreen(assessment: assessment),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    } finally {
      if (mounted) setState(() {
        _analyzing = false;
        _loadingStep = '';
      });
    }
  }

  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final combined = _combinedIntensity;
    final intensityColor = _intensityColor(combined);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Describe Symptoms'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Stack(
        children: [
          SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Patient context banner
            if (widget.patientContext.isNotEmpty)
              Container(
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.kAccentOrange.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                      color: AppTheme.kAccentOrange.withValues(alpha: 0.3)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.group_rounded,
                        color: AppTheme.kAccentOrange, size: 16),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        widget.patientContext.take(3).join(' · '),
                        style: const TextStyle(
                            color: AppTheme.kAccentOrange, fontSize: 12),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ).animate().fadeIn(),

            // Muscle context banner
            if (widget.muscleIds.isNotEmpty)
              Container(
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.kAccent.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppTheme.kAccent.withValues(alpha: 0.4),
                    width: 1.5,
                  ),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x26000000),
                      blurRadius: 12,
                      spreadRadius: 1,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.accessibility_new_rounded,
                      color: AppTheme.kAccent,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${widget.muscleIds.length} muscle area${widget.muscleIds.length > 1 ? "s" : ""} selected from body map',
                        style: const TextStyle(
                          color: AppTheme.kAccent,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ],
                ),
              ).animate().fadeIn(),

            // Voice card
            _VoiceCard(
              isListening: _isListening,
              partial: _partial,
              error: _voiceError,
              onTap: _toggleVoice,
            ).animate().fadeIn(delay: 100.ms),
            const SizedBox(height: 16),

            // Text input row
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _ctrl,
                    style: const TextStyle(color: AppTheme.kTextPrimary),
                    decoration: const InputDecoration(
                      hintText: 'Type a symptom and press +',
                      prefixIcon: Icon(
                        Icons.edit_outlined,
                        color: AppTheme.kTextSecondary,
                      ),
                    ),
                    onSubmitted: (v) {
                      _add(v);
                      _ctrl.clear();
                    },
                  ),
                ),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: _validating
                      ? null
                      : () {
                          _add(_ctrl.text);
                          _ctrl.clear();
                        },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: _validating
                          ? AppTheme.kBeigeLight
                          : AppTheme.kAccent,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: _validating
                        ? const Padding(
                            padding: EdgeInsets.all(13),
                            child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                color: AppTheme.kAccent),
                          )
                        : const Icon(Icons.add_rounded, color: Colors.white),
                  ),
                ),
              ],
            ).animate().fadeIn(delay: 150.ms),
            const SizedBox(height: 24),

            // Common symptoms chips
            Text(
              'Common Symptoms',
              style: Theme.of(
                context,
              ).textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600),
            ).animate().fadeIn(delay: 200.ms),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _common.indexed.map((entry) {
                final i = entry.$1;
                final (name, icon) = entry.$2;
                final sel = _selected.containsKey(name);
                return FilterChip(
                  avatar: Icon(
                    icon,
                    size: 14,
                    color: sel ? AppTheme.kAccent : AppTheme.kTextSecondary,
                  ),
                  label: Text(name),
                  selected: sel,
                  onSelected: (v) => v ? _add(name) : _remove(name),
                  selectedColor: AppTheme.kBluePastel,
                  checkmarkColor: AppTheme.kBlueDeep,
                  labelStyle: TextStyle(
                    color: sel ? AppTheme.kAccent : AppTheme.kTextPrimary,
                    fontSize: 12,
                  ),
                  side: BorderSide(
                    color: sel ? AppTheme.kAccent : AppTheme.kBorder,
                  ),
                ).animate().fadeIn(delay: Duration(milliseconds: 220 + i * 20));
              }).toList(),
            ),

            // Advanced symptoms
            if (_loadingAdvanced || advanceSymptoms.isNotEmpty) ...[
              const SizedBox(height: 24),
              Row(
                children: [
                  const Icon(
                    Icons.auto_awesome_rounded,
                    size: 16,
                    color: AppTheme.kAccent,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Advanced Symptoms',
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (_loadingAdvanced) ...[
                    const SizedBox(width: 8),
                    const SizedBox(
                      width: 13,
                      height: 13,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: AppTheme.kAccent),
                    ),
                  ],
                ],
              ).animate().fadeIn(),
              const SizedBox(height: 4),
              Text(
                _loadingAdvanced
                    ? 'AI is generating related symptoms…'
                    : 'AI-suggested based on your selection',
                style: TextStyle(
                    color: AppTheme.kTextSecondary, fontSize: 12),
              ).animate().fadeIn(),
              const SizedBox(height: 12),

              // Shimmer placeholders while loading
              if (_loadingAdvanced)
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: List.generate(
                    5,
                    (i) => _ShimmerChip(width: 70.0 + (i % 3) * 20),
                  ),
                ).animate().fadeIn()
              else
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: advanceSymptoms.indexed.map((entry) {
                    final i = entry.$1;
                    final name = entry.$2;
                    final sel = _selected.containsKey(name);
                    return FilterChip(
                      avatar: Icon(Icons.auto_awesome_rounded,
                          size: 14,
                          color: sel
                              ? AppTheme.kAccent
                              : AppTheme.kTextSecondary),
                      label: Text(name),
                      selected: sel,
                      onSelected: (v) => v ? _add(name) : _remove(name),
                      selectedColor: AppTheme.kBluePastel,
                      checkmarkColor: AppTheme.kBlueDeep,
                      labelStyle: TextStyle(
                        color:
                            sel ? AppTheme.kAccent : AppTheme.kTextPrimary,
                        fontSize: 12,
                      ),
                      side: BorderSide(
                          color:
                              sel ? AppTheme.kAccent : AppTheme.kBorder),
                    ).animate().fadeIn(
                        delay: Duration(milliseconds: 60 * i));
                  }).toList(),
                ),
            ],

            // ── Selected symptoms with intensity + duration ────────────────
            if (_selected.isNotEmpty) ...[
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Selected (${_selected.length})',
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  TextButton(
                    onPressed: () => setState(() => _selected.clear()),
                    child: const Text(
                      'Clear all',
                      style: TextStyle(color: AppTheme.kHigh, fontSize: 12),
                    ),
                  ),
                ],
              ),

              // Per-symptom cards
              ..._selected.entries.map((entry) {
                final name = entry.key;
                final data = entry.value;
                final ic = _intensityColor(data.intensity);
                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
                  decoration: BoxDecoration(
                    color: AppTheme.kCard,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: AppTheme.kAccent.withValues(alpha: 0.4),
                      width: 1.5,
                    ),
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
                      // Name row
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              name,
                              style: const TextStyle(
                                color: AppTheme.kTextPrimary,
                                fontWeight: FontWeight.w600,
                                fontSize: 15,
                              ),
                            ),
                          ),
                          GestureDetector(
                            onTap: () => _remove(name),
                            child: const Icon(
                              Icons.close,
                              size: 16,
                              color: AppTheme.kTextSecondary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),

                      // Intensity slider
                      Row(
                        children: [
                          Text(
                            'Intensity',
                            style: TextStyle(
                              color: AppTheme.kTextSecondary,
                              fontSize: 11,
                            ),
                          ),
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: ic.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              '${(data.intensity * 100).round()}%  ${_intensityLabel(data.intensity)}',
                              style: TextStyle(
                                color: ic,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                      SliderTheme(
                        data: SliderTheme.of(context).copyWith(
                          trackHeight: 4,
                          thumbShape: const RoundSliderThumbShape(
                            enabledThumbRadius: 7,
                          ),
                          overlayShape: const RoundSliderOverlayShape(
                            overlayRadius: 14,
                          ),
                          activeTrackColor: ic,
                          inactiveTrackColor: AppTheme.kBorder,
                          thumbColor: ic,
                          overlayColor: ic.withValues(alpha: 0.15),
                        ),
                        child: Slider(
                          value: data.intensity,
                          onChanged: (v) => setState(() => data.intensity = v),
                        ),
                      ),

                      // Duration chips
                      const SizedBox(height: 4),
                      Text(
                        'Duration',
                        style: TextStyle(
                          color: AppTheme.kTextSecondary,
                          fontSize: 11,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: _durations.map((d) {
                          final active = data.duration == d;
                          return GestureDetector(
                            onTap: () => setState(() => data.duration = d),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: active
                                    ? AppTheme.kAccent
                                    : AppTheme.kBeigeLight,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: active
                                      ? AppTheme.kAccent
                                      : AppTheme.kBorder,
                                ),
                              ),
                              child: Text(
                                d,
                                style: TextStyle(
                                  color: active
                                      ? Colors.white
                                      : AppTheme.kTextSecondary,
                                  fontSize: 11,
                                  fontWeight: active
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
                ).animate().fadeIn();
              }),

              // Combined intensity summary bar
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: intensityColor.withValues(alpha: 0.07),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: intensityColor.withValues(alpha: 0.4),
                    width: 1.5,
                  ),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x26000000),
                      blurRadius: 12,
                      spreadRadius: 1,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Combined Intensity',
                          style: TextStyle(
                            color: AppTheme.kTextSecondary,
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        Text(
                          '${(combined * 100).round()}%  ${_intensityLabel(combined)}',
                          style: TextStyle(
                            color: intensityColor,
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: combined,
                        backgroundColor: AppTheme.kBorder,
                        valueColor: AlwaysStoppedAnimation(intensityColor),
                        minHeight: 7,
                      ),
                    ),
                  ],
                ),
              ).animate().fadeIn(),
            ],

            const SizedBox(height: 24),

            // Analyze button
            SizedBox(
              width: double.infinity,
              height: 54,
              child: ElevatedButton(
                onPressed:
                    (_selected.isEmpty && widget.muscleIds.isEmpty) ||
                        _analyzing
                    ? null
                    : _analyze,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.kGreenDeep,
                  disabledBackgroundColor: AppTheme.kBeigeLight,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: _analyzing
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: Colors.white,
                        ),
                      )
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.analytics_rounded, size: 20),
                          const SizedBox(width: 8),
                          Text(
                            'Analyze Symptoms${_selected.isNotEmpty ? " (${_selected.length})" : ""}',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
              ),
            ).animate().fadeIn(delay: 300.ms),
            const SizedBox(height: 24),
          ],
        ),
      ),

          // ── Analysis loading overlay ──────────────────────────────────────
          if (_analyzing)
            _AnalysisOverlay(step: _loadingStep),
        ],
      ),
    );
  }
}

// ── Voice card widget ─────────────────────────────────────────────────────────

class _VoiceCard extends StatelessWidget {
  final bool isListening;
  final String partial;
  final String? error;
  final VoidCallback onTap;

  const _VoiceCard({
    required this.isListening,
    required this.partial,
    required this.onTap,
    this.error,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isListening
              ? [AppTheme.kBluePastel, AppTheme.kBlueLight]
              : error != null
              ? [AppTheme.kPink.withValues(alpha: 0.3), AppTheme.kCard]
              : [AppTheme.kCard, AppTheme.kBeigeLight],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isListening
              ? AppTheme.kBlueMid
              : error != null
              ? AppTheme.kPinkDeep.withValues(alpha: 0.4)
              : AppTheme.kBluePastel,
          width: isListening ? 1.5 : 1.2,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x26000000),
            blurRadius: 12,
            spreadRadius: 1,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              AvatarGlow(
                animate: isListening,
                glowColor: AppTheme.kBlueDeep,
                glowRadiusFactor: 0.35,
                child: GestureDetector(
                  onTap: onTap,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      color: isListening
                          ? AppTheme.kBlueDeep
                          : error != null
                          ? AppTheme.kPinkDeep.withValues(alpha: 0.15)
                          : AppTheme.kBluePastel,
                      shape: BoxShape.circle,
                      boxShadow: isListening
                          ? [
                              BoxShadow(
                                color: AppTheme.kBlueDeep.withValues(
                                  alpha: 0.3,
                                ),
                                blurRadius: 16,
                                spreadRadius: 2,
                              ),
                            ]
                          : [],
                    ),
                    child: Icon(
                      isListening
                          ? Icons.mic_rounded
                          : error != null
                          ? Icons.mic_off_rounded
                          : Icons.mic_none_rounded,
                      color: isListening
                          ? Colors.white
                          : error != null
                          ? AppTheme.kPinkDeep
                          : AppTheme.kBlueDeep,
                      size: 28,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isListening
                          ? 'Listening...'
                          : error != null
                          ? 'Microphone error'
                          : 'Tap to speak',
                      style: TextStyle(
                        color: isListening
                            ? AppTheme.kBlueDeep
                            : error != null
                            ? AppTheme.kPinkDeep
                            : AppTheme.kText,
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      isListening && partial.isNotEmpty
                          ? partial
                          : error != null
                          ? error!
                          : 'Say symptoms like "fever and headache"',
                      style: TextStyle(
                        color: error != null
                            ? AppTheme.kPinkDeep.withValues(alpha: 0.8)
                            : AppTheme.kSubtext,
                        fontSize: 12,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              if (isListening)
                GestureDetector(
                  onTap: onTap,
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppTheme.kHigh.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: AppTheme.kHigh.withValues(alpha: 0.3),
                      ),
                    ),
                    child: const Text(
                      'Stop',
                      style: TextStyle(
                        color: AppTheme.kHigh,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          if (isListening) ...[const SizedBox(height: 14), _WaveformBars()],
        ],
      ),
    );
  }
}

// ── Animated waveform ─────────────────────────────────────────────────────────

class _WaveformBars extends StatefulWidget {
  @override
  State<_WaveformBars> createState() => _WaveformBarsState();
}

class _WaveformBarsState extends State<_WaveformBars>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const barCount = 20;
    const heights = [
      8.0,
      16.0,
      24.0,
      18.0,
      30.0,
      14.0,
      26.0,
      20.0,
      32.0,
      12.0,
      28.0,
      16.0,
      22.0,
      30.0,
      10.0,
      24.0,
      18.0,
      28.0,
      14.0,
      8.0,
    ];
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, __) {
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: List.generate(barCount, (i) {
            final phase = (i / barCount + _ctrl.value) % 1.0;
            final scale = 0.4 + 0.6 * (0.5 + 0.5 * (phase * 2 - 1).abs());
            return Container(
              margin: const EdgeInsets.symmetric(horizontal: 1.5),
              width: 3,
              height: heights[i] * scale,
              decoration: BoxDecoration(
                color: AppTheme.kBlueMid.withValues(alpha: 0.5 + 0.5 * scale),
                borderRadius: BorderRadius.circular(2),
              ),
            );
          }),
        );
      },
    );
  }
}

// ── Shimmer placeholder chip ──────────────────────────────────────────────────

class _ShimmerChip extends StatefulWidget {
  final double width;
  const _ShimmerChip({required this.width});
  @override
  State<_ShimmerChip> createState() => _ShimmerChipState();
}

class _ShimmerChipState extends State<_ShimmerChip>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat(reverse: true);
    _anim = CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _anim,
      builder: (_, __) => Container(
        width: widget.width,
        height: 32,
        decoration: BoxDecoration(
          color: Color.lerp(
            AppTheme.kBeigeLight,
            AppTheme.kBluePastel,
            _anim.value,
          ),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppTheme.kBorder),
        ),
      ),
    );
  }
}

// ── Analysis loading overlay ──────────────────────────────────────────────────

class _AnalysisOverlay extends StatefulWidget {
  final String step;
  const _AnalysisOverlay({required this.step});

  @override
  State<_AnalysisOverlay> createState() => _AnalysisOverlayState();
}

class _AnalysisOverlayState extends State<_AnalysisOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse;

  static const _steps = [
    (Icons.medical_services_outlined, 'Preparing symptoms…'),
    (Icons.model_training_rounded,    'Running ML models…'),
    (Icons.biotech_rounded,           'Predicting disease…'),
    (Icons.summarize_rounded,         'Generating report…'),
  ];

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.black.withValues(alpha: 0.45),
      child: Center(
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 32),
          padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 24),
          decoration: BoxDecoration(
            color: AppTheme.kCard,
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.12),
                blurRadius: 24,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Pulsing icon
              AnimatedBuilder(
                animation: _pulse,
                builder: (_, __) => Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppTheme.kAccent.withValues(
                        alpha: 0.08 + _pulse.value * 0.08),
                    border: Border.all(
                      color: AppTheme.kAccent.withValues(
                          alpha: 0.3 + _pulse.value * 0.3),
                      width: 2,
                    ),
                  ),
                  child: const Icon(Icons.analytics_rounded,
                      color: AppTheme.kAccent, size: 32),
                ),
              ),
              const SizedBox(height: 20),

              const Text(
                'Analysing Symptoms',
                style: TextStyle(
                  color: AppTheme.kTextPrimary,
                  fontWeight: FontWeight.w700,
                  fontSize: 17,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Please wait a moment…',
                style: TextStyle(
                    color: AppTheme.kTextSecondary, fontSize: 13),
              ),
              const SizedBox(height: 24),

              // Step list
              ..._steps.map((s) {
                final isActive = widget.step == s.$2;
                final isDone = _steps.indexWhere((e) => e.$2 == widget.step) >
                    _steps.indexOf(s);
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: isActive
                          ? AppTheme.kAccent.withValues(alpha: 0.08)
                          : isDone
                              ? AppTheme.kGreenLight
                              : AppTheme.kBeigeLight,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isActive
                            ? AppTheme.kAccent.withValues(alpha: 0.4)
                            : isDone
                                ? AppTheme.kGreenDeep.withValues(alpha: 0.3)
                                : AppTheme.kBorder,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          isDone ? Icons.check_circle_rounded : s.$1,
                          size: 18,
                          color: isActive
                              ? AppTheme.kAccent
                              : isDone
                                  ? AppTheme.kGreenDeep
                                  : AppTheme.kTextSecondary,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            s.$2,
                            style: TextStyle(
                              color: isActive
                                  ? AppTheme.kAccent
                                  : isDone
                                      ? AppTheme.kGreenDeep
                                      : AppTheme.kTextSecondary,
                              fontSize: 13,
                              fontWeight: isActive
                                  ? FontWeight.w600
                                  : FontWeight.normal,
                            ),
                          ),
                        ),
                        if (isActive)
                          const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppTheme.kAccent,
                            ),
                          ),
                        if (isDone)
                          const Icon(Icons.check_rounded,
                              size: 14, color: AppTheme.kGreenDeep),
                      ],
                    ),
                  ),
                );
              }),
            ],
          ),
        ),
      ),
    );
  }
}
