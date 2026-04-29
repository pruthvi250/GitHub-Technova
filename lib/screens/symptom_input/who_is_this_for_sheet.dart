import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/user_model.dart';
import '../../providers/providers.dart';
import '../../utils/theme.dart';
import 'symptom_input_screen.dart';

/// Shows a bottom sheet asking "Who is this for?" before opening
/// the symptom input screen. Collects patient context and passes
/// it to [SymptomInputScreen] for richer analysis.
Future<void> showWhoIsThisForSheet(
  BuildContext context, {
  Set<String> muscleIds = const {},
  List<String> prefilledSymptoms = const [],
}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => ProviderScope(
      parent: ProviderScope.containerOf(context),
      child: _WhoIsThisForSheet(
        muscleIds: muscleIds,
        prefilledSymptoms: prefilledSymptoms,
      ),
    ),
  );
}

class _WhoIsThisForSheet extends ConsumerStatefulWidget {
  final Set<String> muscleIds;
  final List<String> prefilledSymptoms;
  const _WhoIsThisForSheet({
    required this.muscleIds,
    required this.prefilledSymptoms,
  });

  @override
  ConsumerState<_WhoIsThisForSheet> createState() => _WhoIsThisForSheetState();
}

class _WhoIsThisForSheetState extends ConsumerState<_WhoIsThisForSheet> {
  // 0 = picker, 1 = family form
  int _step = 0;

  // ── Family member form fields ─────────────────────────────────────────────
  final _nameCtrl = TextEditingController();
  final _ageCtrl = TextEditingController();
  String _gender = 'Male';
  bool _diabetes = false;
  bool _hypertension = false;
  bool _heartDisease = false;
  bool _asthma = false;
  String _bloodPressure = 'Normal';
  bool _isPregnant = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _ageCtrl.dispose();
    super.dispose();
  }

  bool get _showPregnancy {
    final age = int.tryParse(_ageCtrl.text) ?? 0;
    return _gender == 'Female' && age >= 20 && age <= 50;
  }

  void _goForMe() {
    final profile = ref.read(userProfileProvider);
    final context = _buildMyContext(profile);
    Navigator.pop(this.context);
    Navigator.push(
      this.context,
      MaterialPageRoute(
        builder: (_) => SymptomInputScreen(
          muscleIds: widget.muscleIds,
          prefilledSymptoms: widget.prefilledSymptoms,
          patientContext: context,
        ),
      ),
    );
  }

  List<String> _buildMyContext(UserProfile? profile) {
    if (profile == null) return [];
    final ctx = <String>[];
    if (profile.age > 0) ctx.add('Age: ${profile.age}');
    if (profile.gender.isNotEmpty) ctx.add('Gender: ${profile.gender}');
    if (profile.bloodGroup.isNotEmpty)
      ctx.add('Blood group: ${profile.bloodGroup}');
    if (profile.allergies.isNotEmpty) {
      ctx.add('Allergies: ${profile.allergies.join(", ")}');
    }
    if (profile.medicalHistory.isNotEmpty) {
      ctx.add('Medical history: ${profile.medicalHistory.join(", ")}');
    }
    return ctx;
  }

  void _submitFamily() {
    final name = _nameCtrl.text.trim();
    final age = int.tryParse(_ageCtrl.text.trim()) ?? 0;
    final ctx = <String>[];

    if (name.isNotEmpty) ctx.add('Patient: $name');
    if (age > 0) ctx.add('Age: $age');
    ctx.add('Gender: $_gender');
    ctx.add('Blood pressure: $_bloodPressure');
    if (_diabetes) ctx.add('Has diabetes');
    if (_hypertension) ctx.add('Has hypertension');
    if (_heartDisease) ctx.add('Has heart disease');
    if (_asthma) ctx.add('Has asthma');
    if (_showPregnancy && _isPregnant) ctx.add('Is pregnant');

    Navigator.pop(context);
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SymptomInputScreen(
          muscleIds: widget.muscleIds,
          prefilledSymptoms: widget.prefilledSymptoms,
          patientContext: ctx,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: _step == 0 ? 0.48 : 0.92,
      minChildSize: 0.3,
      maxChildSize: 0.95,
      expand: false,
      builder: (_, ctrl) => Container(
        decoration: const BoxDecoration(
          color: AppTheme.kCard,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          children: [
            // Handle
            Container(
              margin: const EdgeInsets.only(top: 12),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppTheme.kBorder,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Expanded(
              child: _step == 0 ? _buildPicker(ctrl) : _buildFamilyForm(ctrl),
            ),
          ],
        ),
      ),
    );
  }

  // ── Step 0: Who is this for? ──────────────────────────────────────────────

  Widget _buildPicker(ScrollController ctrl) {
    final profile = ref.watch(userProfileProvider);
    return ListView(
      controller: ctrl,
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      children: [
        const Text(
          'Who is this for?',
          style: TextStyle(
            color: AppTheme.kTextPrimary,
            fontWeight: FontWeight.w700,
            fontSize: 22,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'We\'ll personalise the analysis based on your choice.',
          style: TextStyle(color: AppTheme.kTextSecondary, fontSize: 15),
        ),
        const SizedBox(height: 24),

        // For Me
        _OptionTile(
          icon: Icons.person_rounded,
          color: AppTheme.kAccent,
          title: 'For Me',
          subtitle: profile != null && profile.name.isNotEmpty
              ? '${profile.name} · ${profile.age > 0 ? "${profile.age} yrs" : ""}'
                    '${profile.bloodGroup.isNotEmpty ? " · ${profile.bloodGroup}" : ""}'
              : 'Uses your saved profile',
          onTap: _goForMe,
        ),
        const SizedBox(height: 12),

        // For Family Member
        _OptionTile(
          icon: Icons.group_rounded,
          color: AppTheme.kAccentOrange,
          title: 'For a Family Member',
          subtitle: 'Enter their details for accurate analysis',
          onTap: () => setState(() => _step = 1),
        ),
      ],
    );
  }

  // ── Step 1: Family member form ────────────────────────────────────────────

  Widget _buildFamilyForm(ScrollController ctrl) {
    return ListView(
      controller: ctrl,
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      children: [
        Row(
          children: [
            GestureDetector(
              onTap: () => setState(() => _step = 0),
              child: const Icon(
                Icons.arrow_back_ios_new,
                size: 18,
                color: AppTheme.kTextSecondary,
              ),
            ),
            const SizedBox(width: 10),
            const Text(
              'Family Member Details',
              style: TextStyle(
                color: AppTheme.kTextPrimary,
                fontWeight: FontWeight.w700,
                fontSize: 22,
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),

        // Name
        _FormField(
          label: 'Name (optional)',
          controller: _nameCtrl,
          hint: 'e.g. Mom, Dad…',
          icon: Icons.badge_rounded,
        ),
        const SizedBox(height: 14),

        // Age
        _FormField(
          label: 'Age',
          controller: _ageCtrl,
          hint: 'e.g. 45',
          icon: Icons.cake_rounded,
          keyboardType: TextInputType.number,
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 14),

        // Gender
        _SectionLabel('Gender'),
        const SizedBox(height: 8),
        Row(
          children: ['Male', 'Female', 'Other'].map((g) {
            final sel = _gender == g;
            return Expanded(
              child: GestureDetector(
                onTap: () => setState(() {
                  _gender = g;
                  _isPregnant = false;
                }),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  margin: const EdgeInsets.only(right: 8),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    color: sel ? AppTheme.kAccent : AppTheme.kBeigeLight,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: sel ? AppTheme.kAccent : AppTheme.kBorder,
                    ),
                  ),
                  child: Text(
                    g,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: sel ? Colors.white : AppTheme.kTextSecondary,
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 16),

        // Blood Pressure
        _SectionLabel('Blood Pressure'),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: ['Normal', 'Low', 'High', 'Unknown'].map((bp) {
            final sel = _bloodPressure == bp;
            return GestureDetector(
              onTap: () => setState(() => _bloodPressure = bp),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: sel ? AppTheme.kAccent : AppTheme.kBeigeLight,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: sel ? AppTheme.kAccent : AppTheme.kBorder,
                  ),
                ),
                child: Text(
                  bp,
                  style: TextStyle(
                    color: sel ? Colors.white : AppTheme.kTextSecondary,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 16),

        // Medical conditions
        _SectionLabel('Medical Conditions'),
        const SizedBox(height: 8),
        _ToggleRow(
          label: 'Diabetes',
          icon: Icons.bloodtype_rounded,
          value: _diabetes,
          onChanged: (v) => setState(() => _diabetes = v),
        ),
        _ToggleRow(
          label: 'Hypertension',
          icon: Icons.monitor_heart_rounded,
          value: _hypertension,
          onChanged: (v) => setState(() => _hypertension = v),
        ),
        _ToggleRow(
          label: 'Heart Disease',
          icon: Icons.favorite_rounded,
          value: _heartDisease,
          onChanged: (v) => setState(() => _heartDisease = v),
        ),
        _ToggleRow(
          label: 'Asthma',
          icon: Icons.air_rounded,
          value: _asthma,
          onChanged: (v) => setState(() => _asthma = v),
        ),

        // Pregnancy (female, 20–50)
        if (_showPregnancy) ...[
          const SizedBox(height: 4),
          _ToggleRow(
            label: 'Currently Pregnant',
            icon: Icons.pregnant_woman_rounded,
            value: _isPregnant,
            color: AppTheme.kPinkDeep,
            onChanged: (v) => setState(() => _isPregnant = v),
          ),
        ],

        const SizedBox(height: 24),

        SizedBox(
          width: double.infinity,
          height: 50,
          child: ElevatedButton(
            onPressed: _submitFamily,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.kAccentOrange,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: const Text(
              'Continue to Symptoms',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 17,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ── Shared sub-widgets ────────────────────────────────────────────────────────

class _OptionTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _OptionTile({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withValues(alpha: 0.3)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: color,
                      fontWeight: FontWeight.w700,
                      fontSize: 17,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: AppTheme.kTextSecondary,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.arrow_forward_ios_rounded,
              size: 14,
              color: color.withValues(alpha: 0.5),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: const TextStyle(
      color: AppTheme.kTextSecondary,
      fontSize: 14,
      fontWeight: FontWeight.w600,
    ),
  );
}

class _FormField extends StatelessWidget {
  final String label;
  final String hint;
  final IconData icon;
  final TextEditingController controller;
  final TextInputType keyboardType;
  final ValueChanged<String>? onChanged;

  const _FormField({
    required this.label,
    required this.hint,
    required this.icon,
    required this.controller,
    this.keyboardType = TextInputType.text,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionLabel(label),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          onChanged: onChanged,
          style: const TextStyle(color: AppTheme.kTextPrimary, fontSize: 16),
          decoration: InputDecoration(
            hintText: hint,
            prefixIcon: Icon(icon, size: 18, color: AppTheme.kTextSecondary),
          ),
        ),
      ],
    );
  }
}

class _ToggleRow extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool value;
  final ValueChanged<bool> onChanged;
  final Color color;

  const _ToggleRow({
    required this.label,
    required this.icon,
    required this.value,
    required this.onChanged,
    this.color = AppTheme.kAccent,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: value ? color.withValues(alpha: 0.07) : AppTheme.kBeigeLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: value ? color.withValues(alpha: 0.3) : AppTheme.kBorder,
        ),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: value ? color : AppTheme.kTextSecondary),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                color: value ? color : AppTheme.kTextPrimary,
                fontSize: 15,
                fontWeight: value ? FontWeight.w600 : FontWeight.normal,
              ),
            ),
          ),
          Switch.adaptive(
            value: value,
            onChanged: onChanged,
            activeColor: color,
          ),
        ],
      ),
    );
  }
}
