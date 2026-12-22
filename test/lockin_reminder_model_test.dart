import 'package:flutter_test/flutter_test.dart';
import 'package:lockinapp/core/services/notification_service.dart';
import 'package:lockinapp/data/models/lockin_reminder_model.dart';

void main() {
  group('LockInReminderModel', () {
    test('formattedTime pads single-digit hours and minutes', () {
      const r1 = LockInReminderModel(
        id: '1',
        title: 'Pagi',
        message: '',
        hour: 8,
        minute: 5,
        days: [1],
      );
      const r2 = LockInReminderModel(
        id: '2',
        title: 'Malam',
        message: '',
        hour: 20,
        minute: 30,
        days: [1],
      );
      expect(r1.formattedTime, '08:05');
      expect(r2.formattedTime, '20:30');
    });

    test('formattedDays formats every day pattern correctly', () {
      LockInReminderModel make(List<int> days) => LockInReminderModel(
            id: 'd',
            title: 'Test',
            message: '',
            hour: 8,
            minute: 0,
            days: days,
          );

      expect(make([1, 2, 3, 4, 5, 6, 7]).formattedDays, 'Setiap hari');
      expect(make([1, 2, 3, 4, 5]).formattedDays, 'Sen – Jum');
      expect(make([6, 7]).formattedDays, 'Akhir pekan');
      expect(make([5, 1, 3, 3]).formattedDays, 'Sen, Rab, Jum');
      expect(make([]).formattedDays, 'Tidak ada hari');
    });

    test('nextOccurrence returns null when disabled or days are empty', () {
      final now = DateTime(2026, 12, 21, 7, 0); // Monday
      const disabled = LockInReminderModel(
        id: 'dis',
        title: 'Off',
        message: '',
        hour: 8,
        minute: 0,
        days: [1, 2, 3],
        enabled: false,
      );
      const noDays = LockInReminderModel(
        id: 'empty',
        title: 'Empty',
        message: '',
        hour: 8,
        minute: 0,
        days: [],
        enabled: true,
      );

      expect(disabled.nextOccurrence(now), isNull);
      expect(noDays.nextOccurrence(now), isNull);
    });

    test('nextOccurrence returns same day when time is strictly ahead', () {
      final mondayMorning = DateTime(2026, 12, 21, 7, 30); // Monday
      const reminder = LockInReminderModel(
        id: 'morn',
        title: 'Pagi',
        message: '',
        hour: 8,
        minute: 0,
        days: [1, 3, 5],
        enabled: true,
      );

      expect(
        reminder.nextOccurrence(mondayMorning),
        DateTime(2026, 12, 21, 8, 0),
      );
    });

    test('nextOccurrence advances to next active weekday and wraps Sunday to Monday', () {
      final mondayPassed = DateTime(2026, 12, 21, 8, 0); // exact match -> advance
      const monWedFri = LockInReminderModel(
        id: 'mwf',
        title: 'MWF',
        message: '',
        hour: 8,
        minute: 0,
        days: [1, 3, 5],
        enabled: true,
      );
      expect(
        monWedFri.nextOccurrence(mondayPassed),
        DateTime(2026, 12, 23, 8, 0), // Wednesday
      );

      final sundayNight = DateTime(2026, 12, 27, 21, 0); // Sunday
      const weekdaysOnly = LockInReminderModel(
        id: 'wd',
        title: 'Weekdays',
        message: '',
        hour: 8,
        minute: 0,
        days: [1, 2, 3, 4, 5],
        enabled: true,
      );
      expect(
        weekdaysOnly.nextOccurrence(sundayNight),
        DateTime(2026, 12, 28, 8, 0), // Monday next week
      );
    });

    test('toJson / fromJson round-trips, deduplicates days, and clamps bounds', () {
      const original = LockInReminderModel(
        id: 'r1',
        title: 'Deep Work',
        message: 'Fokus penuh',
        hour: 9,
        minute: 15,
        days: [1, 3, 5],
        enabled: true,
        targetFocusMinutes: 50,
      );
      final restored = LockInReminderModel.fromJson(
        original.toJson().cast<String, dynamic>(),
      );
      expect(restored.id, 'r1');
      expect(restored.title, 'Deep Work');
      expect(restored.message, 'Fokus penuh');
      expect(restored.hour, 9);
      expect(restored.minute, 15);
      expect(restored.days, [1, 3, 5]);
      expect(restored.enabled, isTrue);
      expect(restored.targetFocusMinutes, 50);

      final clamped = LockInReminderModel.fromJson({
        'id': 'clamped',
        'hour': 99,
        'minute': -5,
        'days': [5, 2, 5, 0, 8, 1],
        'targetFocusMinutes': 500,
      });
      expect(clamped.hour, 23);
      expect(clamped.minute, 0);
      expect(clamped.days, [1, 2, 5]);
      expect(clamped.targetFocusMinutes, 180);
    });
  });

  group('ReminderSettingsState', () {
    test('defaults contain two disabled starter reminders', () {
      final defaults = ReminderSettingsState.defaults();
      expect(defaults.masterEnabled, isTrue);
      expect(defaults.reminders.length, 2);
      expect(defaults.reminders.every((r) => !r.enabled), isTrue);
      expect(defaults.enabledReminderCount, 0);
      expect(defaults.nextUpcomingReminder, isNull);
    });

    test('enabledReminderCount returns 0 when masterEnabled is false', () {
      final state = ReminderSettingsState(
        masterEnabled: false,
        reminders: const [
          LockInReminderModel(
            id: 'a',
            title: 'A',
            message: '',
            hour: 8,
            minute: 0,
            days: [1, 2, 3, 4, 5, 6, 7],
            enabled: true,
          ),
        ],
      );
      expect(state.enabledReminderCount, 0);
      expect(state.nextUpcomingReminder, isNull);
    });

    test('nextUpcomingReminder picks the earliest upcoming enabled reminder', () {
      final now = DateTime.now();
      final soon = now.add(const Duration(minutes: 20));
      final later = now.add(const Duration(hours: 3));

      final state = ReminderSettingsState(
        masterEnabled: true,
        reminders: [
          LockInReminderModel(
            id: 'later',
            title: 'Later',
            message: '',
            hour: later.hour,
            minute: later.minute,
            days: const [1, 2, 3, 4, 5, 6, 7],
            enabled: true,
          ),
          LockInReminderModel(
            id: 'soon',
            title: 'Soon',
            message: '',
            hour: soon.hour,
            minute: soon.minute,
            days: const [1, 2, 3, 4, 5, 6, 7],
            enabled: true,
          ),
          LockInReminderModel(
            id: 'off',
            title: 'Off',
            message: '',
            hour: now.add(const Duration(minutes: 5)).hour,
            minute: now.add(const Duration(minutes: 5)).minute,
            days: const [1, 2, 3, 4, 5, 6, 7],
            enabled: false,
          ),
        ],
      );

      final next = state.nextUpcomingReminder;
      expect(next, isNotNull);
      expect(next!.reminder.id, 'soon');
    });

    test('toJson / fromJson round-trip preserves all fields', () {
      const original = ReminderSettingsState(
        masterEnabled: true,
        notifyBeforeFocusSchedule: false,
        preScheduleOffsetMinutes: 15,
        dailyStreakNudgeEnabled: true,
        streakNudgeHour: 21,
        streakNudgeMinute: 5,
        reminders: [
          LockInReminderModel(
            id: 'morning',
            title: 'LockIn Pagi',
            message: 'Ayo fokus',
            hour: 7,
            minute: 30,
            days: [1, 2, 3, 4, 5],
            enabled: true,
            targetFocusMinutes: 45,
          ),
        ],
      );

      final restored = ReminderSettingsState.fromJson(
        original.toJson().cast<String, dynamic>(),
      );

      expect(restored.masterEnabled, isTrue);
      expect(restored.notifyBeforeFocusSchedule, isFalse);
      expect(restored.preScheduleOffsetMinutes, 15);
      expect(restored.dailyStreakNudgeEnabled, isTrue);
      expect(restored.streakNudgeHour, 21);
      expect(restored.streakNudgeMinute, 5);
      expect(restored.formattedStreakNudgeTime, '21:05');
      expect(restored.reminders.length, 1);
      expect(restored.reminders.first.id, 'morning');
    });

    test('computeNextStreakNudgeTime skips today when streak is already met', () {
      final beforeNudge = DateTime(2026, 12, 22, 18, 0);
      final afterNudge = DateTime(2026, 12, 22, 21, 0);

      expect(
        NotificationService.computeNextStreakNudgeTime(
          now: beforeNudge,
          hour: 20,
          minute: 30,
          isTodayStreakMet: false,
        ),
        DateTime(2026, 12, 22, 20, 30),
      );
      expect(
        NotificationService.computeNextStreakNudgeTime(
          now: afterNudge,
          hour: 20,
          minute: 30,
          isTodayStreakMet: false,
        ),
        DateTime(2026, 12, 23, 20, 30),
      );
      // Skip tonight even when current time is before 20:30
      expect(
        NotificationService.computeNextStreakNudgeTime(
          now: beforeNudge,
          hour: 20,
          minute: 30,
          isTodayStreakMet: true,
        ),
        DateTime(2026, 12, 23, 20, 30),
      );
    });
  });
}
