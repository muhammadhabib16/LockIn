import 'package:lockinapp/data/models/schedule_model.dart';

enum UsageLimitMode {
  perSession('PER_SESSION'),
  dailyTotal('DAILY_TOTAL');

  const UsageLimitMode(this.storageValue);
  final String storageValue;

  static UsageLimitMode fromStorage(String? value) {
    return UsageLimitMode.values.firstWhere(
      (mode) => mode.storageValue == value,
      orElse: () => UsageLimitMode.perSession,
    );
  }
}

enum PopupMediaType {
  none('NONE'),
  image('IMAGE'),
  video('VIDEO');

  const PopupMediaType(this.storageValue);
  final String storageValue;

  static PopupMediaType fromStorage(String? value) {
    return PopupMediaType.values.firstWhere(
      (type) => type.storageValue == value,
      orElse: () => PopupMediaType.none,
    );
  }
}

class BlockerConfig {
  const BlockerConfig({
    required this.isBlockerActive,
    required this.blockedPackages,
    required this.usageLimitMinutes,
    required this.usageLimitMode,
    required this.cooldownDurationMinutes,
    required this.customPopupTitle,
    required this.customPopupMessage,
    required this.popupMediaType,
    required this.popupMediaPath,
    required this.popupVideoMuted,
    this.showPinnedTasksOnPopup = true,
    this.syncBlockAcrossApps = true,
    required this.unlockTimestamps,
    required this.dailyUsageSeconds,
    this.schedules = const [],
  });

  final bool isBlockerActive;
  final Set<String> blockedPackages;
  final int usageLimitMinutes;
  final UsageLimitMode usageLimitMode;
  final int cooldownDurationMinutes;
  final String customPopupTitle;
  final String customPopupMessage;
  final PopupMediaType popupMediaType;
  final String popupMediaPath;
  final bool popupVideoMuted;
  final bool showPinnedTasksOnPopup;
  final bool syncBlockAcrossApps;
  final Map<String, int> unlockTimestamps;
  final Map<String, int> dailyUsageSeconds;
  final List<FocusScheduleModel> schedules;

  int activeCooldownRemainingMinutes(String packageName) {
    int unlockAt = unlockTimestamps[packageName] ?? 0;
    if (syncBlockAcrossApps && blockedPackages.contains(packageName)) {
      for (final pkg in blockedPackages) {
        final ts = unlockTimestamps[pkg] ?? 0;
        if (ts > unlockAt) unlockAt = ts;
      }
    }
    final diffMs = unlockAt - DateTime.now().millisecondsSinceEpoch;
    if (diffMs <= 0) return 0;
    return (diffMs / 60000).ceil();
  }

  int get activeCooldownCount {
    final now = DateTime.now().millisecondsSinceEpoch;
    return unlockTimestamps.values.where((ts) => ts > now).length;
  }

  BlockerConfig copyWith({
    bool? isBlockerActive,
    Set<String>? blockedPackages,
    int? usageLimitMinutes,
    UsageLimitMode? usageLimitMode,
    int? cooldownDurationMinutes,
    String? customPopupTitle,
    String? customPopupMessage,
    PopupMediaType? popupMediaType,
    String? popupMediaPath,
    bool? popupVideoMuted,
    bool? showPinnedTasksOnPopup,
    bool? syncBlockAcrossApps,
    Map<String, int>? unlockTimestamps,
    Map<String, int>? dailyUsageSeconds,
    List<FocusScheduleModel>? schedules,
  }) {
    return BlockerConfig(
      isBlockerActive: isBlockerActive ?? this.isBlockerActive,
      blockedPackages: blockedPackages ?? this.blockedPackages,
      usageLimitMinutes: usageLimitMinutes ?? this.usageLimitMinutes,
      usageLimitMode: usageLimitMode ?? this.usageLimitMode,
      cooldownDurationMinutes:
          cooldownDurationMinutes ?? this.cooldownDurationMinutes,
      customPopupTitle: customPopupTitle ?? this.customPopupTitle,
      customPopupMessage: customPopupMessage ?? this.customPopupMessage,
      popupMediaType: popupMediaType ?? this.popupMediaType,
      popupMediaPath: popupMediaPath ?? this.popupMediaPath,
      popupVideoMuted: popupVideoMuted ?? this.popupVideoMuted,
      showPinnedTasksOnPopup:
          showPinnedTasksOnPopup ?? this.showPinnedTasksOnPopup,
      syncBlockAcrossApps: syncBlockAcrossApps ?? this.syncBlockAcrossApps,
      unlockTimestamps: unlockTimestamps ?? this.unlockTimestamps,
      dailyUsageSeconds: dailyUsageSeconds ?? this.dailyUsageSeconds,
      schedules: schedules ?? this.schedules,
    );
  }
}
