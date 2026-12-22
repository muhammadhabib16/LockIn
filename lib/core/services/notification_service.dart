import 'dart:convert';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lockinapp/core/native/blocker_bridge.dart';
import 'package:lockinapp/data/models/lockin_reminder_model.dart';
import 'package:lockinapp/data/models/schedule_model.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  static const int _pomodoroNotificationId = 4101;
  static const int _taskReminderIdBase = 50000;
  static const int _customReminderIdBase = 90000;
  static const int _preScheduleReminderIdBase = 95000;
  static const int _dailyStreakNudgeId = 96000;
  static const int _testReminderId = 96999;

  static const String payloadOpenTimer = 'open_timer';
  static const String _scheduledIdsPrefsKey =
      'scheduled_lockin_reminder_ids_json';

  static const String _channelId = 'lockin_pomodoro_alarm_channel';
  static const String _channelName = 'Pomodoro Timer Alarm';
  static const String _channelDescription =
      'Alarm saat sesi fokus atau istirahat Pomodoro selesai.';
  static const String _taskChannelId = 'lockin_task_reminder_channel';
  static const String _taskChannelName = 'Task Reminders';
  static const String _taskChannelDescription =
      'Pengingat otomatis sebelum atau saat deadline tugas tiba.';
  static const String _reminderChannelId = 'lockin_start_reminder_channel';
  static const String _reminderChannelName = 'LockIn Start Reminders';
  static const String _reminderChannelDescription =
      'Pengingat terjadwal kapan waktunya mulai sesi fokus LockIn.';

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;
  void Function(String? payload)? _onNotificationTap;

  Future<void> initialize({
    void Function(String? payload)? onNotificationTap,
  }) async {
    if (onNotificationTap != null) {
      _onNotificationTap = onNotificationTap;
    }
    if (_initialized) return;

    tz_data.initializeTimeZones();
    await _configureLocalTimezone();

    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const settings = InitializationSettings(android: androidSettings);

    await _plugin.initialize(
      settings: settings,
      onDidReceiveNotificationResponse: (response) {
        _onNotificationTap?.call(response.payload);
      },
    );
    _initialized = true;
  }

  Future<void> _configureLocalTimezone() async {
    try {
      final tzName = await const BlockerBridge().getLocalTimezone();
      if (tzName != null && tzName.isNotEmpty) {
        tz.setLocalLocation(tz.getLocation(tzName));
        return;
      }
    } catch (_) {
      // Fallback pencocokan offset zona waktu di bawah
    }

    final offset = DateTime.now().timeZoneOffset;
    for (final entry in tz.timeZoneDatabase.locations.entries) {
      if (entry.value.currentTimeZone.offset == offset) {
        tz.setLocalLocation(entry.value);
        return;
      }
    }
    tz.setLocalLocation(tz.UTC);
  }

  Future<String?> getInitialNotificationPayload() async {
    await initialize();
    final details = await _plugin.getNotificationAppLaunchDetails();
    if (details != null && details.didNotificationLaunchApp) {
      return details.notificationResponse?.payload;
    }
    return null;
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
        payload: payloadOpenTimer,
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
        payload: payloadOpenTimer,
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
      payload: payloadOpenTimer,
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

  static DateTime computeNextStreakNudgeTime({
    required DateTime now,
    required int hour,
    required int minute,
    required bool isTodayStreakMet,
  }) {
    if (isTodayStreakMet) {
      // Target hari ini sudah tercapai — lewati pengingat malam ini, jadwalkan besok
      return DateTime(now.year, now.month, now.day + 1, hour, minute);
    }
    final todayCandidate = DateTime(now.year, now.month, now.day, hour, minute);
    if (todayCandidate.isAfter(now)) {
      return todayCandidate;
    }
    return DateTime(now.year, now.month, now.day + 1, hour, minute);
  }

  Future<void> syncAllLockInReminders({
    required ReminderSettingsState settings,
    required List<FocusScheduleModel> focusSchedules,
    required bool allowExact,
    bool isTodayStreakMet = false,
  }) async {
    await initialize();

    final prefs = await SharedPreferences.getInstance();
    final oldRaw = prefs.getString(_scheduledIdsPrefsKey);
    if (oldRaw != null && oldRaw.isNotEmpty) {
      try {
        final decoded = jsonDecode(oldRaw);
        if (decoded is List) {
          for (final id in decoded) {
            if (id is num) {
              await _plugin.cancel(id: id.toInt());
            }
          }
        }
      } catch (_) {}
    }

    if (!settings.masterEnabled) {
      await prefs.setString(_scheduledIdsPrefsKey, '[]');
      return;
    }

    const androidDetails = AndroidNotificationDetails(
      _reminderChannelId,
      _reminderChannelName,
      channelDescription: _reminderChannelDescription,
      importance: Importance.high,
      priority: Priority.high,
      category: AndroidNotificationCategory.reminder,
      visibility: NotificationVisibility.public,
      playSound: true,
      enableVibration: true,
    );
    const details = NotificationDetails(android: androidDetails);
    final scheduleMode = allowExact
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle;

    final newIds = <int>[];

    // 1. Custom recurring LockIn start reminders (IDs 90000..94999)
    for (int i = 0; i < settings.reminders.length; i++) {
      final reminder = settings.reminders[i];
      if (!reminder.enabled || reminder.days.isEmpty) continue;
      final uniqueDays = reminder.days.toSet().toList()..sort();
      final baseOffset = ((reminder.id.hashCode.abs() % 450) * 10);

      if (uniqueDays.length == 7) {
        final id = _customReminderIdBase + baseOffset;
        final nextAt = _nextLocalTime(reminder.hour, reminder.minute);
        await _scheduleRecurring(
          id: id,
          title: reminder.title,
          body: reminder.message,
          scheduledDate: nextAt,
          details: details,
          scheduleMode: scheduleMode,
          matchComponents: DateTimeComponents.time,
        );
        newIds.add(id);
      } else {
        for (final isoDay in uniqueDays) {
          final id = _customReminderIdBase + baseOffset + isoDay;
          final nextAt = _nextLocalWeekdayTime(
            isoDay,
            reminder.hour,
            reminder.minute,
          );
          await _scheduleRecurring(
            id: id,
            title: reminder.title,
            body: reminder.message,
            scheduledDate: nextAt,
            details: details,
            scheduleMode: scheduleMode,
            matchComponents: DateTimeComponents.dayOfWeekAndTime,
          );
          newIds.add(id);
        }
      }
    }

    // 2. Smart Pre-Focus-Schedule reminders (IDs 95000..95999)
    if (settings.notifyBeforeFocusSchedule) {
      final offsetMin = settings.preScheduleOffsetMinutes.clamp(1, 120);
      for (int i = 0; i < focusSchedules.length; i++) {
        final sched = focusSchedules[i];
        if (!sched.enabled || sched.days.isEmpty) continue;
        final baseOffset = (i % 100) * 10;

        var remindTotalMin =
            (sched.startHour * 60 + sched.startMinute) - offsetMin;
        var dayShift = 0;
        if (remindTotalMin < 0) {
          remindTotalMin += 1440;
          dayShift = -1;
        }
        final remindHour = remindTotalMin ~/ 60;
        final remindMinute = remindTotalMin % 60;
        final title = 'Jadwal Fokus "${sched.name}" segera mulai';
        final body =
            'Mulai LockIn dalam $offsetMin menit (${sched.formattedRange}).';

        final shiftedDays = sched.days.map((d) {
          var next = d + dayShift;
          if (next < 1) next += 7;
          if (next > 7) next -= 7;
          return next;
        }).toSet().toList()
          ..sort();

        if (shiftedDays.length == 7) {
          final id = _preScheduleReminderIdBase + baseOffset;
          final nextAt = _nextLocalTime(remindHour, remindMinute);
          await _scheduleRecurring(
            id: id,
            title: title,
            body: body,
            scheduledDate: nextAt,
            details: details,
            scheduleMode: scheduleMode,
            matchComponents: DateTimeComponents.time,
          );
          newIds.add(id);
        } else {
          for (final isoDay in shiftedDays) {
            final id = _preScheduleReminderIdBase + baseOffset + isoDay;
            final nextAt = _nextLocalWeekdayTime(
              isoDay,
              remindHour,
              remindMinute,
            );
            await _scheduleRecurring(
              id: id,
              title: title,
              body: body,
              scheduledDate: nextAt,
              details: details,
              scheduleMode: scheduleMode,
              matchComponents: DateTimeComponents.dayOfWeekAndTime,
            );
            newIds.add(id);
          }
        }
      }
    }

    // 3. Smart Daily Streak Nudge (ID 96000) — otomatis lewati malam ini jika target hari ini sudah tercapai
    if (settings.dailyStreakNudgeEnabled) {
      final nowLocal = tz.TZDateTime.now(tz.local);
      final targetLocal = computeNextStreakNudgeTime(
        now: DateTime(
          nowLocal.year,
          nowLocal.month,
          nowLocal.day,
          nowLocal.hour,
          nowLocal.minute,
          nowLocal.second,
        ),
        hour: settings.streakNudgeHour,
        minute: settings.streakNudgeMinute,
        isTodayStreakMet: isTodayStreakMet,
      );
      final nextAt = tz.TZDateTime(
        tz.local,
        targetLocal.year,
        targetLocal.month,
        targetLocal.day,
        targetLocal.hour,
        targetLocal.minute,
      );
      await _scheduleRecurring(
        id: _dailyStreakNudgeId,
        title: 'Jaga Streak LockIn Hari Ini!',
        body:
            'Belum mulai sesi fokus? Buka LockIn dan selesaikan target harianmu.',
        scheduledDate: nextAt,
        details: details,
        scheduleMode: scheduleMode,
        matchComponents:
            isTodayStreakMet ? null : DateTimeComponents.time,
      );
      newIds.add(_dailyStreakNudgeId);
    }

    await prefs.setString(_scheduledIdsPrefsKey, jsonEncode(newIds));
  }

  Future<void> showTestLockInReminder({bool isAnime = false}) async {
    await initialize();
    const androidDetails = AndroidNotificationDetails(
      _reminderChannelId,
      _reminderChannelName,
      channelDescription: _reminderChannelDescription,
      importance: Importance.high,
      priority: Priority.high,
      category: AndroidNotificationCategory.reminder,
      visibility: NotificationVisibility.public,
      playSound: true,
      enableVibration: true,
    );
    await _plugin.show(
      id: _testReminderId,
      title: isAnime
          ? 'MAGI ALERT // Waktunya LockIn!'
          : 'Waktunya Mulai LockIn!',
      body: isAnime
          ? 'Ketuk untuk membuka Timer dan aktifkan A.T. Field fokusmu.'
          : 'Notifikasi pengingat aktif. Ketuk untuk membuka Timer fokus.',
      notificationDetails: const NotificationDetails(android: androidDetails),
      payload: payloadOpenTimer,
    );
  }

  Future<void> _scheduleRecurring({
    required int id,
    required String title,
    required String body,
    required tz.TZDateTime scheduledDate,
    required NotificationDetails details,
    required AndroidScheduleMode scheduleMode,
    DateTimeComponents? matchComponents,
  }) async {
    try {
      await _plugin.zonedSchedule(
        id: id,
        title: title,
        body: body,
        scheduledDate: scheduledDate,
        notificationDetails: details,
        androidScheduleMode: scheduleMode,
        matchDateTimeComponents: matchComponents,
        payload: payloadOpenTimer,
      );
    } catch (_) {
      await _plugin.zonedSchedule(
        id: id,
        title: title,
        body: body,
        scheduledDate: scheduledDate,
        notificationDetails: details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: matchComponents,
        payload: payloadOpenTimer,
      );
    }
  }

  tz.TZDateTime _nextLocalTime(int hour, int minute) {
    final now = tz.TZDateTime.now(tz.local);
    var scheduled =
        tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
    if (!scheduled.isAfter(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
  }

  tz.TZDateTime _nextLocalWeekdayTime(int isoDay, int hour, int minute) {
    var scheduled = _nextLocalTime(hour, minute);
    while (scheduled.weekday != isoDay) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
  }
}

final notificationServiceProvider = Provider<NotificationService>((ref) {
  return NotificationService.instance;
});
