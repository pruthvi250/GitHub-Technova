import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

/// Central service for all runtime permission requests.
/// Call [PermissionService.requestAll] once at app start (after login),
/// or call individual methods before using a feature.
class PermissionService {
  PermissionService._();

  // ── Request all at once (call after login) ────────────────────────────────

  static Future<void> requestAll(BuildContext context) async {
    final statuses = await [
      Permission.camera,
      Permission.microphone,
      Permission.photos, // iOS gallery / Android READ_MEDIA_IMAGES
      Permission.storage, // Android ≤12 READ/WRITE_EXTERNAL_STORAGE
      Permission.location,
      Permission.notification,
    ].request();

    // If any critical permission is permanently denied, show settings prompt
    final denied = statuses.entries
        .where((e) => e.value.isPermanentlyDenied)
        .map((e) => _name(e.key))
        .toList();

    if (denied.isNotEmpty && context.mounted) {
      _showSettingsDialog(context, denied);
    }
  }

  // ── Individual helpers ────────────────────────────────────────────────────

  static Future<bool> camera() async {
    final s = await Permission.camera.request();
    return s.isGranted;
  }

  static Future<bool> gallery() async {
    // Android 13+ uses READ_MEDIA_IMAGES; older uses storage
    final s = await Permission.photos.request();
    if (s.isGranted) return true;
    final s2 = await Permission.storage.request();
    return s2.isGranted;
  }

  static Future<bool> microphone() async {
    final s = await Permission.microphone.request();
    return s.isGranted;
  }

  static Future<bool> location() async {
    final s = await Permission.location.request();
    return s.isGranted;
  }

  static Future<bool> notification() async {
    final s = await Permission.notification.request();
    return s.isGranted;
  }

  // ── Helpers ───────────────────────────────────────────────────────────────

  static String _name(Permission p) {
    if (p == Permission.camera) return 'Camera';
    if (p == Permission.microphone) return 'Microphone';
    if (p == Permission.photos) return 'Photos / Gallery';
    if (p == Permission.storage) return 'Storage';
    if (p == Permission.location) return 'Location';
    if (p == Permission.notification) return 'Notifications';
    return p.toString();
  }

  static void _showSettingsDialog(BuildContext context, List<String> denied) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Permissions Required'),
        content: Text(
          'The following permissions are blocked:\n\n${denied.join(', ')}\n\n'
          'Please enable them in App Settings for the best experience.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Later'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              openAppSettings();
            },
            child: const Text('Open Settings'),
          ),
        ],
      ),
    );
  }
}
