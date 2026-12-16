import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  static const int _pomodoroNotificationId = 4101;
  static const int _taskReminderIdBase = 50000;
  static const String _channelId = 'lockin_pomodoro_alarm_channel';
  static const String _channelName = 'Pomodoro Timer Alarm';
  static const String _channelDescription =
      'Alarm saat sesi fokus atau istirahat Pomodoro selesai.';
  static const String _taskChannelId = 'lockin_task_reminder_channel';
  static const String _taskChannelName = 'Task Reminders';
  static const String _taskChannelDescription =
      'Pengingat otomatis sebelum atau saat deadline tugas tiba.';

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  Future<void> initialize() async {
    if (_initialized) return;
    tz_data.initializeTimeZones();

    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const settings = InitializationSettings(android: androidSettings);

    await _plugin.initialize(settings: settings);
    _initialized = true;
  }

  Future<bool> requestPermissionIfNeeded() async {
    await initialize();
    final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    final granted = await androidPlugin?.requestNotificationsPermission();
    return granted ?? true;
  }

  Future<void> schedulePomodoroEnd({
    required DateTime endAt,
    required String title,
    required String body,
    bool allowExact = true,
  }) async {
    await initialize();
    if (!endAt.isAfter(DateTime.now())) return;

    await cancelPomodoroEnd();

    const androidDetails = AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: _channelDescription,
      importance: Importance.max,
      priority: Priority.max,
      category: AndroidNotificationCategory.alarm,
      audioAttributesUsage: AudioAttributesUsage.alarm,
      visibility: NotificationVisibility.public,
      playSound: true,
      enableVibration: true,
    );
    const details = NotificationDetails(android: androidDetails);

    final scheduled = tz.TZDateTime.from(endAt.toUtc(), tz.UTC);
    final scheduleMode = allowExact
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle;

    try {
      await _plugin.zonedSchedule(
        id: _pomodoroNotificationId,
        title: title,
        body: body,
        scheduledDate: scheduled,
        notificationDetails: details,
        androidScheduleMode: scheduleMode,
      );
    } catch (_) {
      // Fallback jika exact alarm belum diizinkan di Android 12/14+
      await _plugin.zonedSchedule(
        id: _pomodoroNotificationId,
        title: title,
        body: body,
        scheduledDate: scheduled,
        notificationDetails: details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    }
  }

  Future<void> showImmediate({
    required String title,
    required String body,
  }) async {
    await initialize();
    const androidDetails = AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: _channelDescription,
      importance: Importance.max,
      priority: Priority.max,
      category: AndroidNotificationCategory.alarm,
      audioAttributesUsage: AudioAttributesUsage.alarm,
      visibility: NotificationVisibility.public,
      playSound: true,
      enableVibration: true,
    );
    await _plugin.show(
      id: _pomodoroNotificationId,
      title: title,
      body: body,
      notificationDetails: const NotificationDetails(android: androidDetails),
    );
  }

  Future<void> cancelPomodoroEnd() async {
    await initialize();
    await _plugin.cancel(id: _pomodoroNotificationId);
  }

  Future<void> scheduleTaskReminder({
    required int noteId,
    required String title,
    required DateTime dueAt,
    required int offsetMinutes,
  }) async {
    await initialize();
    final notifyId = _taskReminderIdBase + (noteId % 40000);
    await _plugin.cancel(id: notifyId);

    final triggerAt = dueAt.subtract(Duration(minutes: offsetMinutes));
    if (!triggerAt.isAfter(DateTime.now())) return;

    const androidDetails = AndroidNotificationDetails(
      _taskChannelId,
      _taskChannelName,
      channelDescription: _taskChannelDescription,
      importance: Importance.high,
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
    );
    const details = NotificationDetails(android: androidDetails);

    final body = offsetMinutes == 0
        ? 'Deadline tiba sekarang!'
        : (offsetMinutes == 1440
            ? 'Deadline tugas ini 1 hari lagi.'
            : (offsetMinutes >= 60
                ? 'Deadline tugas ini ${offsetMinutes ~/ 60} jam lagi.'
                : 'Deadline tugas ini $offsetMinutes menit lagi.'));

    final scheduled = tz.TZDateTime.from(triggerAt.toUtc(), tz.UTC);
    try {
      await _plugin.zonedSchedule(
        id: notifyId,
        title: 'Task Reminder: $title',
        body: body,
        scheduledDate: scheduled,
        notificationDetails: details,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      );
    } catch (_) {
      await _plugin.zonedSchedule(
        id: notifyId,
        title: 'Task Reminder: $title',
        body: body,
        scheduledDate: scheduled,
        notificationDetails: details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    }
  }

  Future<void> cancelTaskReminder(int noteId) async {
    await initialize();
    final notifyId = _taskReminderIdBase + (noteId % 40000);
    await _plugin.cancel(id: notifyId);
  }
}

final notificationServiceProvider = Provider<NotificationService>((ref) {
  return NotificationService.instance;
});
