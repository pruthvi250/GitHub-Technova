import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../l10n/app_localizations.dart';
import '../../models/user_model.dart';
import '../../providers/providers.dart';
import '../../services/notification_service.dart';
import '../info/privacy_policy_screen.dart';
import '../info/about_app_screen.dart';

// ── Same tokens as dashboard_screen.dart ──────────────────────────────────────
const _kBg = Color(0xFFF0F6FF);
const _kCard = Color(0xFFFFFFFF);
const _kBlue = Color(0xFF4E90E8);
const _kBlueDeep = Color(0xFF2563C8);
const _kBluePastel = Color(0xFF9FC3F8);
const _kBlueFaint = Color(0xFFE8F2FF);
const _kGreen = Color(0xFF3DC47E);
const _kCoral = Color(0xFFFF7B6B);
const _kCoralFaint = Color(0xFFFFE4E4);
const _kText = Color(0xFF1A2340);
const _kSubtext = Color(0xFF6B80AA);

TextStyle _p({
  double size = 15,
  FontWeight w = FontWeight.w400,
  Color c = _kText,
}) => TextStyle(fontSize: size, fontWeight: w, color: c, letterSpacing: 0.2);

// ─────────────────────────────────────────────────────────────────────────────
//  Profile View Screen
// ─────────────────────────────────────────────────────────────────────────────
class ProfileSetupScreen extends ConsumerStatefulWidget {
  final bool isEdit;
  const ProfileSetupScreen({super.key, this.isEdit = false});
  @override
  ConsumerState<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends ConsumerState<ProfileSetupScreen> {
  bool _notif = true;
  bool _dark = false;
  bool _share = true;
  bool _uploadingPhoto = false;

  // ── Photo picker ─────────────────────────────────────────────────────────
  Future<void> _pickPhoto() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: _kCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: _kBluePastel,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 16),
            Text('Choose Photo', style: _p(size: 16, w: FontWeight.w700)),
            const SizedBox(height: 8),
            ListTile(
              leading: CircleAvatar(
                backgroundColor: _kBlueFaint,
                child: const Icon(Icons.camera_alt_outlined, color: _kBlueDeep),
              ),
              title: Text('Take a photo', style: _p(w: FontWeight.w500)),
              onTap: () => Navigator.of(sheetCtx).pop(ImageSource.camera),
            ),
            ListTile(
              leading: CircleAvatar(
                backgroundColor: _kBlueFaint,
                child: const Icon(
                  Icons.photo_library_outlined,
                  color: _kBlueDeep,
                ),
              ),
              title: Text('Choose from gallery', style: _p(w: FontWeight.w500)),
              onTap: () => Navigator.of(sheetCtx).pop(ImageSource.gallery),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
    if (source == null || !mounted) return;

    final picker = ImagePicker();
    XFile? picked;
    try {
      picked = await picker.pickImage(
        source: source,
        imageQuality: 80,
        maxWidth: 800,
        preferredCameraDevice: CameraDevice.front,
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              source == ImageSource.camera
                  ? 'Camera permission denied. Enable in Settings.'
                  : 'Gallery permission denied. Enable in Settings.',
            ),
            backgroundColor: _kCoral,
            duration: const Duration(seconds: 3),
          ),
        );
      }
      return;
    }
    if (picked == null || !mounted) return;

    setState(() => _uploadingPhoto = true);
    try {
      final url = await ref
          .read(firebaseServiceProvider)
          .uploadProfilePhoto(File(picked.path));
      final profile = ref.read(userProfileProvider);
      if (profile != null && mounted) {
        await ref
            .read(userProfileProvider.notifier)
            .save(profile.copyWith(photoUrl: url));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Upload failed. Check your internet connection.'),
            backgroundColor: _kCoral,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _uploadingPhoto = false);
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await ref.read(userProfileProvider.notifier).loadFromFirebase();
      final prefs = await SharedPreferences.getInstance();
      if (mounted) setState(() => _notif = prefs.getBool(_kNotifKey) ?? true);
    });
  }

  static const _kNotifKey = 'notif_enabled';

  Future<void> _toggleNotifications(bool value) async {
    setState(() => _notif = value);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kNotifKey, value);
    final profile = ref.read(userProfileProvider);
    if (value) {
      await NotificationService.instance.scheduleDaily(
        userName: profile?.name ?? '',
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Daily health reminders enabled'),
            backgroundColor: _kGreen,
            duration: Duration(seconds: 2),
          ),
        );
      }
    } else {
      await NotificationService.instance.cancelDaily();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('🔕 Notifications turned off'),
            duration: Duration(seconds: 2),
          ),
        );
      }
    }
  }

  Future<void> _logout() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: _kCard,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Log Out', style: _p(size: 16, w: FontWeight.w700)),
        content: Text(
          'Are you sure you want to log out?',
          style: _p(size: 13, c: _kSubtext),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(
              'Cancel',
              style: _p(size: 13, c: _kSubtext, w: FontWeight.w600),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(
              'Log Out',
              style: _p(size: 13, c: _kCoral, w: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
    if (ok == true && mounted) {
      ref.read(userProfileProvider.notifier).clear();
      await ref.read(firebaseServiceProvider).signOut();
      if (mounted)
        Navigator.pushNamedAndRemoveUntil(context, '/auth', (_) => false);
    }
  }

  void _pushEdit(BuildContext context, UserProfile profile) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => _EditForm(profile: profile)),
    );
  }

  void _showLanguagePicker(BuildContext context) {
    final current = ref.read(languageProvider);
    showModalBottomSheet(
      context: context,
      backgroundColor: _kCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: _kBluePastel,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 16),
            Text('Select Language', style: _p(size: 16, w: FontWeight.w700)),
            const SizedBox(height: 8),
            ...AppLanguage.values.map(
              (lang) => ListTile(
                leading: CircleAvatar(
                  backgroundColor: lang == current ? _kBlueDeep : _kBlueFaint,
                  child: Text(
                    lang.code.toUpperCase(),
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: lang == current ? Colors.white : _kBlueDeep,
                    ),
                  ),
                ),
                title: Text(lang.nativeName, style: _p(w: FontWeight.w600)),
                subtitle: Text(
                  lang.englishName,
                  style: _p(size: 12, c: _kSubtext),
                ),
                trailing: lang == current
                    ? const Icon(Icons.check_circle_rounded, color: _kBlueDeep)
                    : null,
                onTap: () {
                  Navigator.of(sheetCtx).pop();
                  ref.read(languageProvider.notifier).setLanguage(lang);
                },
              ),
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = ref.l;
    final profile = ref.watch(userProfileProvider);
    final authUser = ref.watch(authStateProvider).value;

    if (profile == null || !profile.isComplete) {
      return _EditForm(profile: profile, isSetup: true);
    }

    final email = profile.email.isNotEmpty
        ? profile.email
        : (authUser?.email ?? '');
    final words = profile.name
        .trim()
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();
    final initials = words.take(2).map((w) => w[0].toUpperCase()).join();

    return Scaffold(
      backgroundColor: _kBg,
      appBar: AppBar(
        backgroundColor: _kBg,
        elevation: 0,
        centerTitle: true,
        title: Text(
          l.myProfile,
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
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 10),

            // ── Avatar ──────────────────────────────────────────────────────
            Center(
              child: Column(
                children: [
                  Stack(
                    children: [
                      CircleAvatar(
                        radius: 48,
                        backgroundColor: _kBlueDeep,
                        child: ClipOval(
                          child: profile.photoUrl.isNotEmpty
                              ? CachedNetworkImage(
                                  imageUrl: profile.photoUrl,
                                  width: 96,
                                  height: 96,
                                  fit: BoxFit.cover,
                                  placeholder: (_, __) => const SizedBox(
                                    width: 96,
                                    height: 96,
                                    child: Center(
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                  errorWidget: (_, __, ___) => Text(
                                    initials,
                                    style: _p(
                                      size: 26,
                                      w: FontWeight.w700,
                                      c: Colors.white,
                                    ),
                                  ),
                                )
                              : Text(
                                  initials,
                                  style: _p(
                                    size: 26,
                                    w: FontWeight.w700,
                                    c: Colors.white,
                                  ),
                                ),
                        ),
                      ),
                      if (_uploadingPhoto)
                        Positioned.fill(
                          child: ClipOval(
                            child: Container(
                              color: Colors.black.withValues(alpha: 0.45),
                              child: const Center(
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ),
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: GestureDetector(
                          onTap: _uploadingPhoto ? null : _pickPhoto,
                          child: Container(
                            width: 30,
                            height: 30,
                            decoration: BoxDecoration(
                              color: _kCard,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: _kBluePastel,
                                width: 1.5,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: _kBlue.withValues(alpha: 0.2),
                                  blurRadius: 6,
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.camera_alt_outlined,
                              size: 15,
                              color: _kBlueDeep,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(profile.name, style: _p(size: 18, w: FontWeight.w700)),
                  const SizedBox(height: 3),
                  Text(email, style: _p(size: 13, c: _kSubtext)),
                  const SizedBox(height: 14),
                  OutlinedButton(
                    onPressed: () => _pushEdit(context, profile),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: _kBlueDeep,
                      side: const BorderSide(color: _kBlueDeep, width: 1.2),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(22),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 32,
                        vertical: 8,
                      ),
                      textStyle: _p(size: 13, w: FontWeight.w600),
                    ),
                    child: Text(
                      l.editProfile,
                      style: _p(size: 13, w: FontWeight.w600, c: _kBlueDeep),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // ── Health Info ──────────────────────────────────────────────────
            _PCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        l.myHealthInfo,
                        style: _p(size: 15, w: FontWeight.w700),
                      ),
                      GestureDetector(
                        onTap: () => _pushEdit(context, profile),
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: _kBlueFaint,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.edit_outlined,
                            size: 16,
                            color: _kBlueDeep,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: _InfoCell(
                          label: l.age,
                          value: profile.age > 0 ? '${profile.age}' : '—',
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _InfoCell(
                          label: l.bloodGroup,
                          value: profile.bloodGroup.isNotEmpty
                              ? profile.bloodGroup
                              : '—',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: _InfoCell(
                          label: l.gender,
                          value: profile.gender.isNotEmpty
                              ? profile.gender
                              : '—',
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _InfoCell(
                          label: l.height,
                          value: profile.height.isNotEmpty
                              ? profile.height
                              : '—',
                        ),
                      ),
                    ],
                  ),
                  if (profile.emergencyContact.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    _InfoCell(
                      label: 'Emergency Contact',
                      value: profile.emergencyContact,
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 22),

            // ── Known Conditions ─────────────────────────────────────────────
            Text(l.knownConditions, style: _p(size: 14, w: FontWeight.w700)),
            const SizedBox(height: 10),
            _TagRow(
              items: profile.medicalHistory,
              chipBg: _kBlueFaint,
              chipText: _kBlueDeep,
              addLabel: l.addCondition,
              addBorder: _kBlueDeep,
              onAdd: () => _pushEdit(context, profile),
              onRemove: (v) async {
                final u = profile.copyWith(
                  medicalHistory: profile.medicalHistory
                      .where((e) => e != v)
                      .toList(),
                );
                await ref.read(userProfileProvider.notifier).save(u);
              },
            ),
            const SizedBox(height: 20),

            // ── Known Allergies ──────────────────────────────────────────────
            Text(l.knownAllergies, style: _p(size: 14, w: FontWeight.w700)),
            const SizedBox(height: 10),
            _TagRow(
              items: profile.allergies,
              chipBg: const Color(0xFFFFEDE8),
              chipText: const Color(0xFFBF4A30),
              addLabel: l.addAllergy,
              addBorder: const Color(0xFFBF4A30),
              onAdd: () => _pushEdit(context, profile),
              onRemove: (v) async {
                final u = profile.copyWith(
                  allergies: profile.allergies.where((e) => e != v).toList(),
                );
                await ref.read(userProfileProvider.notifier).save(u);
              },
            ),
            const SizedBox(height: 24),

            // ── Settings ─────────────────────────────────────────────────────
            Text(l.settings, style: _p(size: 14, w: FontWeight.w700)),
            const SizedBox(height: 10),
            _PCard(
              child: Column(
                children: [
                  _TogRow(
                    icon: Icons.notifications_outlined,
                    label: l.notifications,
                    value: _notif,
                    onChanged: _toggleNotifications,
                  ),
                  _PDivider(),
                  _ArwRow(
                    icon: Icons.notifications_active_outlined,
                    label: 'Test Notification',
                    onTap: () async {
                      await NotificationService.instance.showNow(
                        title: '🔔 SimpLY Test',
                        body: 'Notifications are working correctly!',
                      );
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Test notification sent!'),
                            backgroundColor: Color(0xFF3DC47E),
                            duration: Duration(seconds: 2),
                          ),
                        );
                      }
                    },
                  ),
                  _PDivider(),
                  _ArwRow(
                    icon: Icons.language_outlined,
                    label: l.langLabel,
                    trailing: ref.watch(languageProvider).nativeName,
                    onTap: () => _showLanguagePicker(context),
                  ),
                  _PDivider(),
                  _TogRow(
                    icon: Icons.dark_mode_outlined,
                    label: l.darkMode,
                    value: _dark,
                    onChanged: (v) => setState(() => _dark = v),
                  ),
                  _PDivider(),
                  _TogRow(
                    icon: Icons.share_outlined,
                    label: l.shareData,
                    value: _share,
                    onChanged: (v) => setState(() => _share = v),
                  ),
                  _PDivider(),
                  _ArwRow(
                    icon: Icons.privacy_tip_outlined,
                    label: l.privacyPolicy,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const PrivacyPolicyScreen(),
                      ),
                    ),
                  ),
                  _PDivider(),
                  _ArwRow(
                    icon: Icons.info_outline,
                    label: l.aboutApp,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const AboutAppScreen()),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // ── Logout ───────────────────────────────────────────────────────
            SizedBox(
              width: double.infinity,
              height: 52,
              child: OutlinedButton.icon(
                onPressed: _logout,
                icon: const Icon(
                  Icons.logout_rounded,
                  color: _kCoral,
                  size: 18,
                ),
                label: Text(
                  l.logout,
                  style: _p(size: 15, w: FontWeight.w600, c: _kCoral),
                ),
                style: OutlinedButton.styleFrom(
                  side: BorderSide(
                    color: _kCoral.withValues(alpha: 0.7),
                    width: 1.2,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  backgroundColor: _kCoralFaint,
                ),
              ),
            ),
            const SizedBox(height: 36),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  Edit / Setup Form
// ─────────────────────────────────────────────────────────────────────────────
class _EditForm extends ConsumerStatefulWidget {
  final UserProfile? profile;
  final bool isSetup;
  const _EditForm({required this.profile, this.isSetup = false});
  @override
  ConsumerState<_EditForm> createState() => _EditFormState();
}

class _EditFormState extends ConsumerState<_EditForm> {
  final _name = TextEditingController();
  final _age = TextEditingController();
  final _blood = TextEditingController();
  final _height = TextEditingController();
  final _emergency = TextEditingController();
  final _condC = TextEditingController();
  final _allerC = TextEditingController();
  String _gender = 'Male';
  final List<String> _conds = [];
  final List<String> _aller = [];
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final p = widget.profile;
    if (p != null) {
      _name.text = p.name;
      _age.text = p.age > 0 ? '${p.age}' : '';
      _blood.text = p.bloodGroup;
      _height.text = p.height;
      _emergency.text = p.emergencyContact;
      _gender = p.gender.isNotEmpty ? p.gender : 'Male';
      _conds.addAll(p.medicalHistory);
      _aller.addAll(p.allergies);
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _age.dispose();
    _blood.dispose();
    _height.dispose();
    _emergency.dispose();
    _condC.dispose();
    _allerC.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_name.text.trim().isEmpty || _age.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill in name and age')),
      );
      return;
    }
    setState(() => _saving = true);
    final auth = ref.read(authStateProvider).value;
    final p = widget.profile;
    final profile = UserProfile(
      uid: p?.uid ?? auth?.uid ?? 'guest',
      name: _name.text.trim(),
      age: int.tryParse(_age.text.trim()) ?? 0,
      gender: _gender,
      bloodGroup: _blood.text.trim(),
      height: _height.text.trim(),
      email: p?.email ?? auth?.email ?? '',
      emergencyContact: _emergency.text.trim(),
      medicalHistory: List.from(_conds),
      allergies: List.from(_aller),
    );
    await ref.read(userProfileProvider.notifier).save(profile);
    if (mounted) {
      widget.isSetup
          ? Navigator.pushReplacementNamed(context, '/home')
          : Navigator.pop(context);
    }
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
          widget.isSetup ? 'Set Up Profile' : 'Edit Profile',
          style: _p(size: 17, w: FontWeight.w700),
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
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (widget.isSetup) ...[
              Text(
                'Tell us about yourself',
                style: _p(size: 22, w: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Text(
                'This helps us give you more accurate assessments.',
                style: _p(size: 14, c: _kSubtext),
              ),
              const SizedBox(height: 24),
            ],
            _lbl('Full Name'),
            _tf(_name, 'Your name', icon: Icons.person_outline),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _lbl('Age'),
                      _tf(_age, 'Years', keyboard: TextInputType.number),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [_lbl('Gender'), _genderDrop()],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [_lbl('Blood Group'), _tf(_blood, 'e.g. B+')],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [_lbl('Height'), _tf(_height, 'e.g. 170cm')],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            _lbl('Known Conditions (optional)'),
            _tagInput(
              _condC,
              _conds,
              'e.g. Asthma',
              _kBlueFaint,
              _kBlueDeep,
              (v) => setState(() => _conds.add(v)),
              (v) => setState(() => _conds.remove(v)),
            ),
            const SizedBox(height: 16),
            _lbl('Known Allergies (optional)'),
            _tagInput(
              _allerC,
              _aller,
              'e.g. Peanuts',
              const Color(0xFFFFEDE8),
              const Color(0xFFBF4A30),
              (v) => setState(() => _aller.add(v)),
              (v) => setState(() => _aller.remove(v)),
            ),
            const SizedBox(height: 20),
            _lbl('Emergency Contact (WhatsApp no.)'),
            _tf(
              _emergency,
              'e.g. +91 98765 43210',
              keyboard: TextInputType.phone,
              icon: Icons.emergency_rounded,
            ),
            const SizedBox(height: 36),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: _saving ? null : _save,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _kBlueDeep,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  elevation: 0,
                ),
                child: _saving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text(
                        widget.isSetup ? 'Continue' : 'Save Changes',
                        style: _p(
                          size: 15,
                          w: FontWeight.w600,
                          c: Colors.white,
                        ),
                      ),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _lbl(String t) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(
      t,
      style: _p(size: 13, w: FontWeight.w500, c: _kSubtext),
    ),
  );

  Widget _tf(
    TextEditingController c,
    String hint, {
    IconData? icon,
    TextInputType keyboard = TextInputType.text,
  }) => TextField(
    controller: c,
    keyboardType: keyboard,
    style: _p(size: 14),
    decoration: InputDecoration(
      hintText: hint,
      hintStyle: _p(size: 14, c: const Color(0xFFAABBCC)),
      prefixIcon: icon != null ? Icon(icon, color: _kSubtext, size: 20) : null,
      filled: true,
      fillColor: _kCard,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _kBluePastel),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _kBluePastel),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _kBlueDeep, width: 1.5),
      ),
    ),
  );

  Widget _genderDrop() => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12),
    decoration: BoxDecoration(
      color: _kCard,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: _kBluePastel),
    ),
    child: DropdownButtonHideUnderline(
      child: DropdownButton<String>(
        value: _gender,
        dropdownColor: _kCard,
        style: _p(size: 14),
        isExpanded: true,
        items: [
          'Male',
          'Female',
          'Other',
        ].map((g) => DropdownMenuItem(value: g, child: Text(g))).toList(),
        onChanged: (v) => setState(() => _gender = v!),
      ),
    ),
  );

  Widget _tagInput(
    TextEditingController ctrl,
    List<String> tags,
    String hint,
    Color chipBg,
    Color chipText,
    void Function(String) onAdd,
    void Function(String) onRemove,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          Expanded(child: _tf(ctrl, hint)),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: () {
              if (ctrl.text.trim().isNotEmpty) {
                onAdd(ctrl.text.trim());
                ctrl.clear();
              }
            },
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: _kBlueFaint,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.add_rounded, color: _kBlueDeep),
            ),
          ),
        ],
      ),
      if (tags.isNotEmpty) ...[
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: tags
              .map(
                (t) => Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: chipBg,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        t,
                        style: _p(size: 12, w: FontWeight.w500, c: chipText),
                      ),
                      const SizedBox(width: 5),
                      GestureDetector(
                        onTap: () => onRemove(t),
                        child: Icon(Icons.close, size: 13, color: chipText),
                      ),
                    ],
                  ),
                ),
              )
              .toList(),
        ),
      ],
    ],
  );
}

// ─────────────────────────────────────────────────────────────────────────────
//  Reusable widgets
// ─────────────────────────────────────────────────────────────────────────────

/// Profile card with shadow
class _PCard extends StatelessWidget {
  final Widget child;
  const _PCard({required this.child});
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: _kCard,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: const Color(0xFFB8D0F0), width: 1.2),
      boxShadow: const [
        BoxShadow(
          color: Color(0x40000000),
          blurRadius: 20,
          spreadRadius: 2,
          offset: Offset(0, 8),
        ),
      ],
    ),
    child: child,
  );
}

/// Info cell (age, blood group, etc.)
class _InfoCell extends StatelessWidget {
  final String label, value;
  const _InfoCell({required this.label, required this.value});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    decoration: BoxDecoration(
      color: _kBg,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: const Color(0xFFB8D0F0), width: 1.2),
      boxShadow: const [
        BoxShadow(
          color: Color(0x26000000),
          blurRadius: 10,
          spreadRadius: 1,
          offset: Offset(0, 4),
        ),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: _p(size: 12, c: _kSubtext)),
        const SizedBox(height: 4),
        Text(value, style: _p(size: 15, w: FontWeight.w700)),
      ],
    ),
  );
}

/// Tag row (conditions / allergies)
class _TagRow extends StatelessWidget {
  final List<String> items;
  final Color chipBg, chipText, addBorder;
  final String addLabel;
  final VoidCallback onAdd;
  final void Function(String) onRemove;
  const _TagRow({
    required this.items,
    required this.chipBg,
    required this.chipText,
    required this.addBorder,
    required this.addLabel,
    required this.onAdd,
    required this.onRemove,
  });
  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [
      ...items.map(
        (item) => Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: chipBg,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                item,
                style: _p(size: 12, w: FontWeight.w500, c: chipText),
              ),
              const SizedBox(width: 6),
              GestureDetector(
                onTap: () => onRemove(item),
                child: Icon(Icons.close, size: 13, color: chipText),
              ),
            ],
          ),
        ),
      ),
      GestureDetector(
        onTap: onAdd,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: addBorder, width: 1.2),
          ),
          child: Text(
            addLabel,
            style: _p(size: 12, w: FontWeight.w500, c: addBorder),
          ),
        ),
      ),
    ],
  );
}

/// Settings toggle row
class _TogRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;
  const _TogRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.onChanged,
  });
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 2),
    child: Row(
      children: [
        Container(
          padding: const EdgeInsets.all(7),
          decoration: BoxDecoration(
            color: _kBlueFaint,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 18, color: _kBlueDeep),
        ),
        const SizedBox(width: 12),
        Expanded(child: Text(label, style: _p(size: 14))),
        Switch(
          value: value,
          onChanged: onChanged,
          activeColor: Colors.white,
          activeTrackColor: _kBlueDeep,
          inactiveThumbColor: Colors.white,
          inactiveTrackColor: _kBluePastel,
          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
      ],
    ),
  );
}

/// Settings arrow row
class _ArwRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? trailing;
  final VoidCallback onTap;
  const _ArwRow({
    required this.icon,
    required this.label,
    this.trailing,
    required this.onTap,
  });
  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    behavior: HitTestBehavior.opaque,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: _kBlueFaint,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: _kBlueDeep),
          ),
          const SizedBox(width: 12),
          Expanded(child: Text(label, style: _p(size: 14))),
          if (trailing != null) ...[
            Text(trailing!, style: _p(size: 13, c: _kSubtext)),
            const SizedBox(width: 4),
          ],
          const Icon(Icons.chevron_right, size: 18, color: _kSubtext),
        ],
      ),
    ),
  );
}

class _PDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) =>
      const Divider(height: 1, thickness: 1, color: Color(0xFFEEF4FF));
}
