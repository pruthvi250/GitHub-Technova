import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../providers/providers.dart';

const _kBg = Color(0xFFF0F4FF);
const _kBlueDeep = Color(0xFF2563C8);
const _kRed = Color(0xFFD32F2F);
const _kRedFaint = Color(0xFFFFEBEE);
const _kText = Color(0xFF1A2340);
const _kSubtext = Color(0xFF6B80AA);

class SosScreen extends ConsumerStatefulWidget {
  const SosScreen({super.key});
  @override
  ConsumerState<SosScreen> createState() => _SosScreenState();
}

class _SosScreenState extends ConsumerState<SosScreen>
    with SingleTickerProviderStateMixin {
  String _coordsText = '';
  String _locationName = '';
  bool _fetching = false;
  bool _sent = false;
  Position? _position;
  late AnimationController _pulseCtrl;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
    WidgetsBinding.instance.addPostFrameCallback((_) => _autoFetchLocation());
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    super.dispose();
  }

  Future<Position?> _getLocation() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      if (mounted) setState(() => _locationName = 'Location services disabled');
      return null;
    }
    var perm = await Geolocator.checkPermission();
    if (perm == LocationPermission.denied) {
      perm = await Geolocator.requestPermission();
    }
    if (perm == LocationPermission.denied ||
        perm == LocationPermission.deniedForever) {
      if (mounted) setState(() => _locationName = 'Location permission denied');
      return null;
    }
    return Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
    );
  }

  Future<void> _autoFetchLocation() async {
    if (!mounted) return;
    setState(() {
      _fetching = true;
      _coordsText = '';
      _locationName = 'Fetching location...';
    });

    final pos = await _getLocation();
    if (!mounted) return;

    if (pos == null) {
      setState(() => _fetching = false);
      return;
    }

    _position = pos;
    final lat = pos.latitude.toStringAsFixed(5);
    final lng = pos.longitude.toStringAsFixed(5);

    setState(() {
      _coordsText = '$lat°N, $lng°E';
      _locationName = 'Resolving address...';
    });

    // Reverse geocode
    try {
      final marks = await placemarkFromCoordinates(pos.latitude, pos.longitude);
      if (mounted && marks.isNotEmpty) {
        final p = marks.first;
        final parts = <String>[
          if (p.subLocality != null && p.subLocality!.isNotEmpty)
            p.subLocality!,
          if (p.locality != null && p.locality!.isNotEmpty) p.locality!,
          if (p.administrativeArea != null && p.administrativeArea!.isNotEmpty)
            p.administrativeArea!,
        ];
        setState(() {
          _locationName = parts.isNotEmpty
              ? parts.join(', ')
              : (p.country ?? '');
        });
      }
    } catch (_) {
      if (mounted) setState(() => _locationName = '');
    }

    if (mounted) setState(() => _fetching = false);
  }

  Future<void> _triggerSOS() async {
    HapticFeedback.heavyImpact();
    final profile = ref.read(userProfileProvider);
    final contact = profile?.emergencyContact.trim() ?? '';

    if (contact.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No emergency contact saved. Update your profile.'),
          backgroundColor: _kRed,
        ),
      );
      return;
    }

    if (_position == null) {
      setState(() {
        _fetching = true;
        _locationName = 'Fetching location...';
      });
      final pos = await _getLocation();
      if (!mounted) return;
      if (pos == null) {
        setState(() => _fetching = false);
        return;
      }
      _position = pos;
      final lat = pos.latitude.toStringAsFixed(5);
      final lng = pos.longitude.toStringAsFixed(5);
      setState(() {
        _coordsText = '$lat°N, $lng°E';
        _fetching = false;
      });
    }

    final pos = _position!;
    final mapsLink =
        'https://maps.google.com/?q=${pos.latitude},${pos.longitude}';
    final name = profile?.name ?? 'Someone';
    final locationInfo = _locationName.isNotEmpty
        ? '$_locationName\n$_coordsText'
        : _coordsText;

    final msg =
        '🚨 *EMERGENCY SOS* 🚨\n\n'
        'Hi, I am *$name* and I need help!\n\n'
        '📍 *My current location:*\n$locationInfo\n$mapsLink\n\n'
        'Please respond immediately!';

    final phone = contact.replaceAll(RegExp(r'[\s\-+]'), '');
    final waUrl = Uri.parse(
      'https://wa.me/$phone?text=${Uri.encodeComponent(msg)}',
    );

    if (await canLaunchUrl(waUrl)) {
      await launchUrl(waUrl, mode: LaunchMode.externalApplication);
      if (mounted) setState(() => _sent = true);
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not open WhatsApp. Is it installed?'),
            backgroundColor: _kRed,
          ),
        );
      }
    }
  }

  Future<void> _notifyFamily() async {
    final profile = ref.read(userProfileProvider);
    final contact = profile?.emergencyContact.trim() ?? '';
    if (contact.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No emergency contact saved.'),
          backgroundColor: _kRed,
        ),
      );
      return;
    }
    final phone = contact.replaceAll(RegExp(r'[\s\-+]'), '');
    final name = profile?.name ?? 'Someone';
    final msg = Uri.encodeComponent(
      '🏥 Hi, *$name* wants to notify you. Please check on them.',
    );
    final waUrl = Uri.parse('https://wa.me/$phone?text=$msg');
    if (await canLaunchUrl(waUrl)) {
      await launchUrl(waUrl, mode: LaunchMode.externalApplication);
    }
  }

  Future<void> _alertHospital() async {
    final pos = _position;
    final uri = pos != null
        ? Uri.parse(
            'https://www.google.com/maps/search/hospital/@${pos.latitude},${pos.longitude},14z',
          )
        : Uri.parse('https://www.google.com/maps/search/hospital+near+me');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  // ── Build ──────────────────────────────────────────────────────────────────

  Widget _buildButtonContent() {
    if (_fetching) {
      return const SizedBox(
        width: 40,
        height: 40,
        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 3),
      );
    }
    if (_sent) {
      return Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: const [
          Icon(Icons.check_circle_rounded, color: Colors.white, size: 48),
          SizedBox(height: 6),
          Text(
            'SENT',
            style: TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w900,
              letterSpacing: 2,
            ),
          ),
        ],
      );
    }
    return const Text(
      'SOS',
      style: TextStyle(
        color: Colors.white,
        fontSize: 42,
        fontWeight: FontWeight.w900,
        letterSpacing: 3,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kBg,
      appBar: AppBar(
        backgroundColor: _kBg,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: _kText, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Emergency SOS',
          style: TextStyle(
            color: _kBlueDeep,
            fontSize: 22,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Column(
            children: [
              const SizedBox(height: 40),

              // ── Pulsing SOS circle ────────────────────────────────────
              GestureDetector(
                onTap: _fetching ? null : _triggerSOS,
                child: AnimatedBuilder(
                  animation: _pulseCtrl,
                  builder: (_, child) => Transform.scale(
                    scale: 1.0 + _pulseCtrl.value * 0.05,
                    child: child,
                  ),
                  child: Container(
                    width: 200,
                    height: 200,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _kRedFaint,
                      border: Border.all(color: _kRed, width: 4),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Container(
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: _kRed,
                        ),
                        child: Center(child: _buildButtonContent()),
                      ),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 36),

              // ── Location card ─────────────────────────────────────────
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 16,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: const Color(0xFFB8D0F0),
                    width: 1.2,
                  ),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x14000000),
                      blurRadius: 8,
                      offset: Offset(0, 3),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: const [
                        Icon(Icons.location_on_rounded, color: _kRed, size: 18),
                        SizedBox(width: 6),
                        Text(
                          'Current Location',
                          style: TextStyle(
                            color: _kText,
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    if (_fetching && _position == null)
                      const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: _kBlueDeep,
                        ),
                      )
                    else ...[
                      if (_locationName.isNotEmpty)
                        Text(
                          _locationName,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: _kText,
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            height: 1.4,
                          ),
                        ),
                      if (_coordsText.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          _coordsText,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: _kSubtext,
                            fontSize: 13,
                          ),
                        ),
                      ],
                      if (_locationName.isEmpty && _coordsText.isEmpty)
                        const Text(
                          'Tap SOS to fetch location',
                          style: TextStyle(color: _kSubtext, fontSize: 13),
                        ),
                    ],
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // ── Notify Family ─────────────────────────────────────────
              _ActionBtn(
                icon: Icons.group_rounded,
                label: 'Notify Family',
                onTap: _notifyFamily,
              ),
              const SizedBox(height: 12),

              // ── Alert Nearest Hospital ────────────────────────────────
              _ActionBtn(
                icon: Icons.local_hospital_rounded,
                label: 'Alert Nearest Hospital',
                onTap: _alertHospital,
              ),

              const Spacer(),
              Padding(
                padding: const EdgeInsets.only(bottom: 20),
                child: Text(
                  'SOS sends your live location via WhatsApp\nto your saved emergency contact.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: _kSubtext.withValues(alpha: 0.7),
                    fontSize: 12,
                    height: 1.5,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ActionBtn extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _ActionBtn({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(50),
          border: Border.all(color: const Color(0xFFDDE6F5), width: 1.5),
          boxShadow: const [
            BoxShadow(
              color: Color(0x14000000),
              blurRadius: 8,
              offset: Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: _kBlueDeep, size: 22),
            const SizedBox(width: 10),
            Text(
              label,
              style: const TextStyle(
                color: _kBlueDeep,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
