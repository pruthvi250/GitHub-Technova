import 'dart:async';
import 'dart:math';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sensors_plus/sensors_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import 'firebase_options.dart';
import 'l10n/app_localizations.dart';
import 'screens/anatomy/anatomy_explorer_screen.dart';
import 'screens/auth/auth_screen.dart';
import 'screens/home/dashboard_screen.dart';
import 'screens/health_dashboard/health_dashboard_screen.dart';
import 'screens/history/history_screen.dart';
import 'screens/profile/profile_setup_screen.dart';
import 'screens/splash/splash_screen.dart';
import 'services/local_storage_service.dart';
import 'services/notification_service.dart';
import 'services/permission_service.dart';
import 'utils/theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await LocalStorageService.instance.init();
  await NotificationService.instance.init();

  bool firebaseReady = false;
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    firebaseReady = true;
  } catch (_) {}

  final savedLang = await LanguageNotifier.loadSaved();

  runApp(
    ProviderScope(
      overrides: [
        languageProvider.overrideWith((_) => LanguageNotifier(savedLang)),
      ],
      child: HealthApp(firebaseReady: firebaseReady),
    ),
  );
}

class HealthApp extends ConsumerWidget {
  final bool firebaseReady;
  const HealthApp({super.key, required this.firebaseReady});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lang = ref.watch(languageProvider);
    return MaterialApp(
      title: 'SimpLY',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      locale: lang.locale,
      supportedLocales: AppLanguage.values.map((l) => l.locale).toList(),
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: SplashScreen(firebaseReady: firebaseReady),
      routes: {
        '/auth': (_) => const AuthScreen(),
        '/home': (_) => const _HomeShell(),
        '/history': (_) => const HistoryScreen(),
        '/profile': (_) => const ProfileSetupScreen(),
        '/profile-setup': (_) => const ProfileSetupScreen(),
        '/anatomy': (_) => const AnatomyExplorerScreen(),
      },
    );
  }
}

class _HomeShell extends ConsumerStatefulWidget {
  const _HomeShell();
  @override
  ConsumerState<_HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<_HomeShell> {
  int _index = 0;
  StreamSubscription<AccelerometerEvent>? _accelSub;
  int _shakeCount = 0;
  DateTime? _lastShake;
  static const _kThreshold = 20.0;
  static const _kResetSeconds = 3;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await PermissionService.requestAll(context);
      final profile = LocalStorageService.instance.getProfile();
      await NotificationService.instance.scheduleDaily(
        userName: profile?.name ?? '',
      );
    });

    // Shake 3× → dial 108
    _accelSub = accelerometerEventStream().listen((AccelerometerEvent e) {
      final magnitude = sqrt(e.x * e.x + e.y * e.y + e.z * e.z);
      if (magnitude > _kThreshold) {
        final now = DateTime.now();
        if (_lastShake != null &&
            now.difference(_lastShake!).inSeconds > _kResetSeconds) {
          _shakeCount = 0;
        }
        _lastShake = now;
        _shakeCount++;
        if (_shakeCount >= 3) {
          _shakeCount = 0;
          _dial108();
        }
      }
    });
  }

  Future<void> _dial108() async {
    final uri = Uri.parse('tel:108');
    if (await canLaunchUrl(uri)) await launchUrl(uri);
  }

  @override
  void dispose() {
    _accelSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = ref.l;
    // Watch language so the shell rebuilds on language change
    ref.watch(languageProvider);

    final screens = [
      const DashboardScreen(),
      const HistoryScreen(),
      const HealthDashboardScreen(),
      const ProfileSetupScreen(),
    ];
    return Scaffold(
      body: IndexedStack(index: _index, children: screens),
      bottomNavigationBar: NavigationBar(
        backgroundColor: AppTheme.kCard,
        indicatorColor: AppTheme.kBluePastel,
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        destinations: [
          NavigationDestination(
            icon: const Icon(
              Icons.dashboard_outlined,
              color: AppTheme.kSubtext,
            ),
            selectedIcon: const Icon(
              Icons.dashboard_rounded,
              color: AppTheme.kBlueDeep,
            ),
            label: l.dashboard,
          ),
          NavigationDestination(
            icon: const Icon(Icons.history_outlined, color: AppTheme.kSubtext),
            selectedIcon: const Icon(
              Icons.history_rounded,
              color: AppTheme.kBlueDeep,
            ),
            label: l.history,
          ),
          NavigationDestination(
            icon: const Icon(
              Icons.monitor_heart_outlined,
              color: AppTheme.kSubtext,
            ),
            selectedIcon: const Icon(
              Icons.monitor_heart_rounded,
              color: AppTheme.kBlueDeep,
            ),
            label: 'Health',
          ),
          NavigationDestination(
            icon: const Icon(
              Icons.person_outline_rounded,
              color: AppTheme.kSubtext,
            ),
            selectedIcon: const Icon(
              Icons.person_rounded,
              color: AppTheme.kBlueDeep,
            ),
            label: l.myProfile,
          ),
        ],
      ),
    );
  }
}
