import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lockinapp/core/native/blocker_bridge.dart';
import 'package:lockinapp/core/services/notification_service.dart';
import 'package:lockinapp/data/models/lockin_reminder_model.dart';
import 'package:lockinapp/data/models/schedule_model.dart';
import 'package:lockinapp/data/repositories/streak_repository.dart';
import 'package:lockinapp/presentation/providers/blocker_provider.dart';
import 'package:lockinapp/presentation/providers/permission_provider.dart';
import 'package:lockinapp/presentation/providers/streak_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ReminderPrefsKeys {
  ReminderPrefsKeys._();

  static const String settingsJson = 'lockin_reminders_settings_json';
}

class ReminderController extends AsyncNotifier<ReminderSettingsState> {
  @override
  Future<ReminderSettingsState> build() async {
    ref.listen(blockerControllerProvider, (previous, next) {
      final prevScheds = previous?.value?.schedules;
      final nextScheds = next.value?.schedules;
      if (nextScheds != null &&
          jsonEncode(prevScheds?.map((s) => s.toJson()).toList()) !=
              jsonEncode(nextScheds.map((s) => s.toJson()).toList())) {
        resyncNotifications(schedulesOverride: nextScheds);
      }
    });
    ref.listen(streakProvider, (previous, next) {
      final prevMet = previous?.value?.todayStat.isStreakMet;
      final nextMet = next.value?.todayStat.isStreakMet;
      if (nextMet != null && nextMet != prevMet) {
        resyncNotifications(isTodayStreakMetOverride: nextMet);
      }
    });
    return _loadFromPrefs();
  }

  Future<ReminderSettingsState> _loadFromPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(ReminderPrefsKeys.settingsJson);
    if (raw == null || raw.isEmpty) {
      return ReminderSettingsState.defaults();
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return ReminderSettingsState.fromJson(decoded);
      }
    } catch (_) {}
    return ReminderSettingsState.defaults();
  }

  Future<void> _saveAndSync(
    ReminderSettingsState next, {
    bool requestPermission = false,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      ReminderPrefsKeys.settingsJson,
      jsonEncode(next.toJson()),
    );
    state = AsyncData(next);

    if (requestPermission) {
      await ref.read(notificationServiceProvider).requestPermissionIfNeeded();
      ref.invalidate(permissionControllerProvider);
    }

    await resyncNotifications(settingsOverride: next);
  }

  Future<void> refresh() async {
    state = await AsyncValue.guard(_loadFromPrefs);
    await resyncNotifications();
  }

  Future<void> toggleMaster(bool enabled) async {
    final current = state.value ?? await _loadFromPrefs();
    await _saveAndSync(
      current.copyWith(masterEnabled: enabled),
      requestPermission: enabled,
    );
  }

  Future<void> addReminder(LockInReminderModel reminder) async {
    final current = state.value ?? await _loadFromPrefs();
    final updated = [...current.reminders, reminder];
    await _saveAndSync(
      current.copyWith(reminders: updated),
      requestPermission: reminder.enabled && current.masterEnabled,
    );
  }

  Future<void> updateReminder(LockInReminderModel reminder) async {
    final current = state.value ?? await _loadFromPrefs();
    final updated = [
      for (final item in current.reminders)
        if (item.id == reminder.id) reminder else item,
    ];
    await _saveAndSync(
      current.copyWith(reminders: updated),
      requestPermission: reminder.enabled && current.masterEnabled,
    );
  }

  Future<void> deleteReminder(String id) async {
    final current = state.value ?? await _loadFromPrefs();
    final updated = current.reminders.where((r) => r.id != id).toList();
    await _saveAndSync(current.copyWith(reminders: updated));
  }

  Future<void> toggleReminder(String id, bool enabled) async {
    final current = state.value ?? await _loadFromPrefs();
    final updated = [
      for (final item in current.reminders)
        if (item.id == id) item.copyWith(enabled: enabled) else item,
    ];
    await _saveAndSync(
      current.copyWith(reminders: updated),
      requestPermission: enabled && current.masterEnabled,
    );
  }

  Future<void> togglePreScheduleReminder(bool enabled) async {
    final current = state.value ?? await _loadFromPrefs();
    await _saveAndSync(
      current.copyWith(notifyBeforeFocusSchedule: enabled),
      requestPermission: enabled && current.masterEnabled,
    );
  }

  Future<void> setPreScheduleOffsetMinutes(int minutes) async {
    final current = state.value ?? await _loadFromPrefs();
    await _saveAndSync(
      current.copyWith(preScheduleOffsetMinutes: minutes.clamp(1, 120)),
    );
  }

  Future<void> toggleDailyStreakNudge(bool enabled) async {
    final current = state.value ?? await _loadFromPrefs();
    await _saveAndSync(
      current.copyWith(dailyStreakNudgeEnabled: enabled),
      requestPermission: enabled && current.masterEnabled,
    );
  }

  Future<void> setStreakNudgeTime(int hour, int minute) async {
    final current = state.value ?? await _loadFromPrefs();
    await _saveAndSync(
      current.copyWith(
        streakNudgeHour: hour.clamp(0, 23),
        streakNudgeMinute: minute.clamp(0, 59),
      ),
      requestPermission: current.dailyStreakNudgeEnabled && current.masterEnabled,
    );
  }

  Future<void> resyncNotifications({
    ReminderSettingsState? settingsOverride,
    List<FocusScheduleModel>? schedulesOverride,
    bool? isTodayStreakMetOverride,
  }) async {
    final settings = settingsOverride ?? state.value ?? await _loadFromPrefs();
    final schedules =
        schedulesOverride ?? await _loadSchedules(fallbackFromProvider: true);
    final canExact =
        await ref.read(blockerBridgeProvider).hasExactAlarmPermission();
    final isTodayStreakMet =
        isTodayStreakMetOverride ?? await _resolveTodayStreakMet();

    await ref.read(notificationServiceProvider).syncAllLockInReminders(
          settings: settings,
          focusSchedules: schedules,
          allowExact: canExact,
          isTodayStreakMet: isTodayStreakMet,
        );
  }

  Future<bool> _resolveTodayStreakMet() async {
    final live = ref.read(streakProvider).value;
    if (live != null) {
      return live.todayStat.isStreakMet;
    }
    final prefs = await SharedPreferences.getInstance();
    final savedDate = prefs.getString(StreakRepository.widgetTodayDateKey);
    if (savedDate == StreakRepository.formatDateKey(DateTime.now())) {
      return prefs.getBool(StreakRepository.widgetTodayStreakMetKey) ?? false;
    }
    return false;
  }

  Future<List<FocusScheduleModel>> _loadSchedules({
    bool fallbackFromProvider = false,
  }) async {
    if (fallbackFromProvider) {
      final loaded = ref.read(blockerControllerProvider).value;
      if (loaded != null) return loaded.schedules;
    }
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(BlockerPrefsKeys.schedulesJson);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded
            .whereType<Map<String, dynamic>>()
            .map(FocusScheduleModel.fromJson)
            .toList(growable: false);
      }
    } catch (_) {}
    return const [];
  }

  Future<void> sendTestNotification({bool isAnime = false}) async {
    final notif = ref.read(notificationServiceProvider);
    await notif.requestPermissionIfNeeded();
    ref.invalidate(permissionControllerProvider);
    await notif.showTestLockInReminder(isAnime: isAnime);
  }
}

final reminderControllerProvider =
    AsyncNotifierProvider<ReminderController, ReminderSettingsState>(
  ReminderController.new,
);
