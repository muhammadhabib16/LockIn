import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lockinapp/core/native/blocker_bridge.dart';
import 'package:lockinapp/core/services/media_storage_helper.dart';
import 'package:lockinapp/data/models/blocker_config.dart';
import 'package:lockinapp/data/models/schedule_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

class BlockerPrefsKeys {
  BlockerPrefsKeys._();

  static const String isBlockerActive = 'is_blocker_active';
  static const String blockedPackagesJson = 'blocked_packages_json';
  static const String usageLimitMinutes = 'usage_limit_minutes';
  static const String usageLimitMode = 'usage_limit_mode';
  static const String cooldownDurationMinutes = 'cooldown_duration_minutes';
  static const String unlockTimestampsJson = 'unlock_timestamps_json';
  static const String dailyUsageTrackerJson = 'daily_usage_tracker_json';
  static const String customPopupTitle = 'custom_popup_title';
  static const String customPopupMessage = 'custom_popup_message';
  static const String popupMediaType = 'popup_media_type';
  static const String popupMediaPath = 'popup_media_path';
  static const String popupVideoMuted = 'popup_video_muted';
  static const String showPinnedTasksOnPopup = 'show_pinned_tasks_on_popup';
  static const String syncBlockAcrossApps = 'sync_block_across_apps';
  static const String schedulesJson = 'schedules_json';
}

final installedAppsProvider = FutureProvider<List<InstalledApp>>((ref) async {
  return ref.read(blockerBridgeProvider).getInstalledApps();
});

class BlockerController extends AsyncNotifier<BlockerConfig> {
  @override
  Future<BlockerConfig> build() async {
    return _loadFromPrefs();
  }

  Future<void> refresh() async {
    state = await AsyncValue.guard(_loadFromPrefs);
  }

  Future<BlockerConfig> _loadFromPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    // Wajib reload agar data yang ditulis Kotlin di background selalu sinkron
    await prefs.reload();

    final blockedRaw = prefs.getString(BlockerPrefsKeys.blockedPackagesJson);
    final blockedPackages = <String>{};
    if (blockedRaw != null && blockedRaw.isNotEmpty) {
      try {
        final decoded = jsonDecode(blockedRaw);
        if (decoded is List) {
          blockedPackages.addAll(decoded.whereType<String>());
        }
      } catch (_) {}
    }

    final unlockRaw = prefs.getString(BlockerPrefsKeys.unlockTimestampsJson);
    final unlockTimestamps = <String, int>{};
    if (unlockRaw != null && unlockRaw.isNotEmpty) {
      try {
        final decoded = jsonDecode(unlockRaw);
        if (decoded is Map) {
          for (final entry in decoded.entries) {
            final value = entry.value;
            if (entry.key is String && value is num) {
              unlockTimestamps[entry.key as String] = value.toInt();
            }
          }
        }
      } catch (_) {}
    }

    final dailyRaw = prefs.getString(BlockerPrefsKeys.dailyUsageTrackerJson);
    final dailyUsageSeconds = <String, int>{};
    if (dailyRaw != null && dailyRaw.isNotEmpty) {
      try {
        final decoded = jsonDecode(dailyRaw);
        if (decoded is Map && decoded['date_key'] == _todayDateKey()) {
          final usageMap = decoded['usage'];
          if (usageMap is Map) {
            for (final entry in usageMap.entries) {
              final value = entry.value;
              if (entry.key is String && value is num) {
                dailyUsageSeconds[entry.key as String] = value.toInt();
              }
            }
          }
        }
      } catch (_) {}
    }

    final schedulesRaw = prefs.getString(BlockerPrefsKeys.schedulesJson);
    final schedules = <FocusScheduleModel>[];
    if (schedulesRaw != null && schedulesRaw.isNotEmpty) {
      try {
        final decoded = jsonDecode(schedulesRaw);
        if (decoded is List) {
          for (final item in decoded) {
            if (item is Map<String, dynamic>) {
              schedules.add(FocusScheduleModel.fromJson(item));
            }
          }
        }
      } catch (_) {}
    }

    return BlockerConfig(
      isBlockerActive: prefs.getBool(BlockerPrefsKeys.isBlockerActive) ?? false,
      blockedPackages: blockedPackages,
      usageLimitMinutes:
          prefs.getInt(BlockerPrefsKeys.usageLimitMinutes) ?? 10,
      usageLimitMode: UsageLimitMode.fromStorage(
        prefs.getString(BlockerPrefsKeys.usageLimitMode),
      ),
      cooldownDurationMinutes:
          prefs.getInt(BlockerPrefsKeys.cooldownDurationMinutes) ?? 30,
      customPopupTitle:
          prefs.getString(BlockerPrefsKeys.customPopupTitle) ??
              'Waktunya Kembali Fokus',
      customPopupMessage:
          prefs.getString(BlockerPrefsKeys.customPopupMessage) ??
              'Batas pemakaian media sosial sudah tercapai. Tutup aplikasi ini dan lanjutkan prioritasmu.',
      popupMediaType: PopupMediaType.fromStorage(
        prefs.getString(BlockerPrefsKeys.popupMediaType),
      ),
      popupMediaPath:
          prefs.getString(BlockerPrefsKeys.popupMediaPath) ?? '',
      popupVideoMuted:
          prefs.getBool(BlockerPrefsKeys.popupVideoMuted) ?? true,
      showPinnedTasksOnPopup:
          prefs.getBool(BlockerPrefsKeys.showPinnedTasksOnPopup) ?? true,
      syncBlockAcrossApps:
          prefs.getBool(BlockerPrefsKeys.syncBlockAcrossApps) ?? true,
      unlockTimestamps: unlockTimestamps,
      dailyUsageSeconds: dailyUsageSeconds,
      schedules: schedules,
    );
  }

  Future<void> toggleBlockerActive(bool value) async {
    final current = state.value ?? await _loadFromPrefs();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(BlockerPrefsKeys.isBlockerActive, value);
    state = AsyncData(current.copyWith(isBlockerActive: value));
    await ref.read(blockerBridgeProvider).syncBlockerService();
    await ref.read(blockerBridgeProvider).refreshHomeWidgets();
  }

  Future<void> toggleBlockedPackage(String packageName) async {
    final current = state.value ?? await _loadFromPrefs();
    final updated = Set<String>.from(current.blockedPackages);
    if (updated.contains(packageName)) {
      updated.remove(packageName);
    } else {
      updated.add(packageName);
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      BlockerPrefsKeys.blockedPackagesJson,
      jsonEncode(updated.toList()),
    );
    state = AsyncData(current.copyWith(blockedPackages: updated));
  }

  Future<void> updateTimingSettings({
    int? usageLimitMinutes,
    UsageLimitMode? usageLimitMode,
    int? cooldownDurationMinutes,
  }) async {
    final current = state.value ?? await _loadFromPrefs();
    final prefs = await SharedPreferences.getInstance();

    if (usageLimitMinutes != null) {
      await prefs.setInt(
        BlockerPrefsKeys.usageLimitMinutes,
        usageLimitMinutes.clamp(1, 180),
      );
    }
    if (usageLimitMode != null) {
      await prefs.setString(
        BlockerPrefsKeys.usageLimitMode,
        usageLimitMode.storageValue,
      );
    }
    if (cooldownDurationMinutes != null) {
      await prefs.setInt(
        BlockerPrefsKeys.cooldownDurationMinutes,
        cooldownDurationMinutes.clamp(1, 180),
      );
    }

    state = AsyncData(
      current.copyWith(
        usageLimitMinutes: usageLimitMinutes ?? current.usageLimitMinutes,
        usageLimitMode: usageLimitMode ?? current.usageLimitMode,
        cooldownDurationMinutes:
            cooldownDurationMinutes ?? current.cooldownDurationMinutes,
      ),
    );
  }

  Future<void> updatePopupText({
    required String title,
    required String message,
  }) async {
    final current = state.value ?? await _loadFromPrefs();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(BlockerPrefsKeys.customPopupTitle, title.trim());
    await prefs.setString(BlockerPrefsKeys.customPopupMessage, message.trim());

    state = AsyncData(
      current.copyWith(
        customPopupTitle: title.trim(),
        customPopupMessage: message.trim(),
      ),
    );
  }

  Future<void> pickPopupMedia(PopupMediaType type) async {
    final current = state.value ?? await _loadFromPrefs();
    final storage = ref.read(mediaStorageHelperProvider);
    final prefs = await SharedPreferences.getInstance();

    if (type == PopupMediaType.none) {
      await storage.clearPopupMedia();
      await prefs.setString(
        BlockerPrefsKeys.popupMediaType,
        PopupMediaType.none.storageValue,
      );
      await prefs.setString(BlockerPrefsKeys.popupMediaPath, '');
      state = AsyncData(
        current.copyWith(
          popupMediaType: PopupMediaType.none,
          popupMediaPath: '',
        ),
      );
      return;
    }

    final savedPath = type == PopupMediaType.image
        ? await storage.pickAndSaveImage()
        : await storage.pickAndSaveVideo();
    if (savedPath == null) return;

    await prefs.setString(BlockerPrefsKeys.popupMediaType, type.storageValue);
    await prefs.setString(BlockerPrefsKeys.popupMediaPath, savedPath);

    state = AsyncData(
      current.copyWith(
        popupMediaType: type,
        popupMediaPath: savedPath,
      ),
    );
  }

  Future<void> toggleVideoMuted(bool muted) async {
    final current = state.value ?? await _loadFromPrefs();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(BlockerPrefsKeys.popupVideoMuted, muted);
    state = AsyncData(current.copyWith(popupVideoMuted: muted));
  }

  Future<void> toggleShowPinnedTasks(bool show) async {
    final current = state.value ?? await _loadFromPrefs();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(BlockerPrefsKeys.showPinnedTasksOnPopup, show);
    state = AsyncData(current.copyWith(showPinnedTasksOnPopup: show));
  }

  Future<void> toggleSyncBlockAcrossApps(bool enabled) async {
    final current = state.value ?? await _loadFromPrefs();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(BlockerPrefsKeys.syncBlockAcrossApps, enabled);
    state = AsyncData(current.copyWith(syncBlockAcrossApps: enabled));
  }

  Future<void> addSchedule(FocusScheduleModel schedule) async {
    final current = state.value ?? await _loadFromPrefs();
    final updated = [...current.schedules, schedule];
    await _saveSchedules(current, updated);
  }

  Future<void> toggleSchedule(String id, bool enabled) async {
    final current = state.value ?? await _loadFromPrefs();
    final updated = current.schedules
        .map((s) => s.id == id ? s.copyWith(enabled: enabled) : s)
        .toList(growable: false);
    await _saveSchedules(current, updated);
  }

  Future<void> deleteSchedule(String id) async {
    final current = state.value ?? await _loadFromPrefs();
    final updated =
        current.schedules.where((s) => s.id != id).toList(growable: false);
    await _saveSchedules(current, updated);
  }

  Future<void> _saveSchedules(
    BlockerConfig current,
    List<FocusScheduleModel> schedules,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      BlockerPrefsKeys.schedulesJson,
      jsonEncode(schedules.map((s) => s.toJson()).toList()),
    );
    state = AsyncData(current.copyWith(schedules: schedules));
  }

  String _todayDateKey() {
    final now = DateTime.now();
    final y = now.year.toString().padLeft(4, '0');
    final m = now.month.toString().padLeft(2, '0');
    final d = now.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }
}

final blockerControllerProvider =
    AsyncNotifierProvider<BlockerController, BlockerConfig>(
  BlockerController.new,
);
