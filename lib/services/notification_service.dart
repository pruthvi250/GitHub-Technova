import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;

  // ── Init ──────────────────────────────────────────────────────────────────

  Future<void> init() async {
    tz.initializeTimeZones();

    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const settings = InitializationSettings(android: android);

    await _plugin.initialize(
      settings,
      onDidReceiveNotificationResponse: (_) {},
    );

    // Request Android 13+ permission
    await _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.requestNotificationsPermission();

    _ready = true;
  }

  // ── Channel details ───────────────────────────────────────────────────────

  static const _channel = AndroidNotificationDetails(
    'symply_daily',
    'Daily Health Reminders',
    channelDescription: 'Daily check-in reminders from SimpLY',
    importance: Importance.high,
    priority: Priority.high,
    icon: '@mipmap/ic_launcher',
    playSound: true,
    enableVibration: true,
  );

  static const _details = NotificationDetails(android: _channel);

  // ── Schedule 3 daily notifications ───────────────────────────────────────

  Future<void> scheduleDaily({String userName = ''}) async {
    if (!_ready) return;
    await cancelDaily();

    final name = userName.isNotEmpty ? userName.split(' ').first : 'there';
    final now = tz.TZDateTime.now(tz.local);

    final slots = [
      (
        id: 1,
        hour: 9,
        minute: 0,
        title: '🌅 Good morning, $name!',
        body: 'How are you feeling today? Tap to log your health check-in.',
      ),
      (
        id: 2,
        hour: 14,
        minute: 0,
        title: '☀️ Afternoon check-in',
        body:
            'Any new symptoms? A quick check keeps you on top of your health.',
      ),
      (
        id: 3,
        hour: 20,
        minute: 0,
        title: '🌙 Evening health reminder',
        body: 'End your day with a quick symptom check. Stay healthy, $name!',
      ),
    ];

    for (final s in slots) {
      var scheduled = tz.TZDateTime(
        tz.local,
        now.year,
        now.month,
        now.day,
        s.hour,
        s.minute,
      );
      // If time already passed today, schedule for tomorrow
      if (scheduled.isBefore(now)) {
        scheduled = scheduled.add(const Duration(days: 1));
      }

      await _plugin.zonedSchedule(
        s.id,
        s.title,
        s.body,
        scheduled,
        _details,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.time,
      );
    }

    // Weekly Sunday tip (id: 10)
    var sunday = now;
    while (sunday.weekday != DateTime.sunday) {
      sunday = sunday.add(const Duration(days: 1));
    }
    final sundayScheduled = tz.TZDateTime(
      tz.local,
      sunday.year,
      sunday.month,
      sunday.day,
      10,
      0,
    );
    await _plugin.zonedSchedule(
      10,
      '💡 Weekly Health Tip',
      'Stay hydrated, sleep 7–8 hours, and move for 30 minutes today!',
      sundayScheduled,
      _details,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
    );
  }

  // ── Cancel ────────────────────────────────────────────────────────────────

  Future<void> cancelDaily() async {
    for (final id in [1, 2, 3, 10]) {
      await _plugin.cancel(id);
    }
  }

  Future<void> cancelAll() => _plugin.cancelAll();

  // ── Show immediate notification (for testing) ─────────────────────────────

  Future<void> showNow({required String title, required String body}) async {
    if (!_ready) return;
    await _plugin.show(99, title, body, _details);
  }
}
