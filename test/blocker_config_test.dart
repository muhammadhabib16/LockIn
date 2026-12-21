import 'package:flutter_test/flutter_test.dart';
import 'package:lockinapp/data/models/blocker_config.dart';
import 'package:lockinapp/data/models/schedule_model.dart';

void main() {
  group('Blocker enums', () {
    test('UsageLimitMode and PopupMediaType parse storage strings safely', () {
      expect(UsageLimitMode.fromStorage('PER_SESSION'), UsageLimitMode.perSession);
      expect(UsageLimitMode.fromStorage('DAILY_TOTAL'), UsageLimitMode.dailyTotal);
      expect(UsageLimitMode.fromStorage('bad'), UsageLimitMode.perSession);

      expect(PopupMediaType.fromStorage('IMAGE'), PopupMediaType.image);
      expect(PopupMediaType.fromStorage('VIDEO'), PopupMediaType.video);
      expect(PopupMediaType.fromStorage('NONE'), PopupMediaType.none);
      expect(PopupMediaType.fromStorage(null), PopupMediaType.none);
    });
  });

  group('BlockerConfig cooldowns', () {
    BlockerConfig makeConfig({
      required bool syncAcrossApps,
      required Map<String, int> unlockTimestamps,
    }) {
      return BlockerConfig(
        isBlockerActive: true,
        blockedPackages: const {
          'com.instagram.android',
          'com.zhiliaoapp.musically',
        },
        usageLimitMinutes: 10,
        usageLimitMode: UsageLimitMode.perSession,
        cooldownDurationMinutes: 30,
        customPopupTitle: 'Take a Breather!',
        customPopupMessage: 'Back to work.',
        popupMediaType: PopupMediaType.none,
        popupMediaPath: '',
        popupVideoMuted: true,
        syncBlockAcrossApps: syncAcrossApps,
        unlockTimestamps: unlockTimestamps,
        dailyUsageSeconds: const {},
      );
    }

    test('returns 0 when cooldown is expired', () {
      final expired = DateTime.now()
          .subtract(const Duration(minutes: 5))
          .millisecondsSinceEpoch;
      final cfg = makeConfig(
        syncAcrossApps: true,
        unlockTimestamps: {'com.instagram.android': expired},
      );
      expect(cfg.activeCooldownRemainingMinutes('com.instagram.android'), 0);
      expect(cfg.activeCooldownCount, 0);
    });

    test('synced cooldown propagates maximum cooldown across monitored apps only', () {
      final in25Min = DateTime.now()
          .add(const Duration(minutes: 25))
          .millisecondsSinceEpoch;
      final in10Min = DateTime.now()
          .add(const Duration(minutes: 10))
          .millisecondsSinceEpoch;

      final cfg = makeConfig(
        syncAcrossApps: true,
        unlockTimestamps: {
          'com.instagram.android': in25Min,
          'com.zhiliaoapp.musically': in10Min,
        },
      );

      expect(
        cfg.activeCooldownRemainingMinutes('com.zhiliaoapp.musically'),
        inInclusiveRange(24, 25),
      );
      expect(
        cfg.activeCooldownRemainingMinutes('com.example.bank'),
        0,
      );
      expect(cfg.activeCooldownCount, 2);
    });

    test('unsynced cooldown isolates cooldown per package', () {
      final in20Min = DateTime.now()
          .add(const Duration(minutes: 20))
          .millisecondsSinceEpoch;
      final cfg = makeConfig(
        syncAcrossApps: false,
        unlockTimestamps: {'com.instagram.android': in20Min},
      );

      expect(
        cfg.activeCooldownRemainingMinutes('com.instagram.android'),
        inInclusiveRange(19, 20),
      );
      expect(cfg.activeCooldownRemainingMinutes('com.zhiliaoapp.musically'), 0);
    });
  });

  group('FocusScheduleModel', () {
    test('formats time range and days cleanly', () {
      const daily = FocusScheduleModel(
        id: 's1',
        name: 'Pagi',
        startHour: 8,
        startMinute: 5,
        endHour: 11,
        endMinute: 30,
        days: [1, 2, 3, 4, 5, 6, 7],
      );
      const weekdays = FocusScheduleModel(
        id: 's2',
        name: 'Kerja',
        startHour: 9,
        startMinute: 0,
        endHour: 12,
        endMinute: 0,
        days: [1, 2, 3, 4, 5],
      );
      const custom = FocusScheduleModel(
        id: 's3',
        name: 'Malam',
        startHour: 19,
        startMinute: 0,
        endHour: 21,
        endMinute: 0,
        days: [4, 2],
      );

      expect(daily.formattedRange, '08:05 – 11:30');
      expect(daily.formattedDays, 'Setiap hari');
      expect(weekdays.formattedDays, 'Sen – Jum');
      expect(custom.formattedDays, 'Sel, Kam');
    });

    test('toJson / fromJson round-trips all fields', () {
      const sched = FocusScheduleModel(
        id: 'id-1',
        name: 'Deep Work',
        startHour: 13,
        startMinute: 15,
        endHour: 15,
        endMinute: 45,
        days: [1, 3, 5],
        enabled: false,
      );
      final restored = FocusScheduleModel.fromJson(
        sched.toJson().cast<String, dynamic>(),
      );

      expect(restored.id, 'id-1');
      expect(restored.name, 'Deep Work');
      expect(restored.startHour, 13);
      expect(restored.startMinute, 15);
      expect(restored.endHour, 15);
      expect(restored.endMinute, 45);
      expect(restored.days, [1, 3, 5]);
      expect(restored.enabled, isFalse);
    });
  });
}
