class LockInReminderModel {
  const LockInReminderModel({
    required this.id,
    required this.title,
    required this.message,
    required this.hour,
    required this.minute,
    required this.days,
    this.enabled = true,
    this.targetFocusMinutes = 25,
  });

  final String id;
  final String title;
  final String message;
  final int hour; // 0..23
  final int minute; // 0..59
  final List<int> days; // ISO 1=Sen .. 7=Min
  final bool enabled;
  final int targetFocusMinutes;

  static const Map<int, String> dayLabels = {
    1: 'Sen',
    2: 'Sel',
    3: 'Rab',
    4: 'Kam',
    5: 'Jum',
    6: 'Sab',
    7: 'Min',
  };

  String get formattedTime =>
      '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';

  String get formattedDays {
    if (days.isEmpty) return 'Tidak ada hari';
    final sorted = days.toSet().toList()..sort();
    if (sorted.length == 7) return 'Setiap hari';
    if (sorted.length == 5 && sorted.first == 1 && sorted.last == 5) {
      return 'Sen – Jum';
    }
    if (sorted.length == 2 && sorted.first == 6 && sorted.last == 7) {
      return 'Akhir pekan';
    }
    return sorted.map((d) => dayLabels[d] ?? '').join(', ');
  }

  DateTime? nextOccurrence([DateTime? from]) {
    if (!enabled || days.isEmpty) return null;
    final base = from ?? DateTime.now();
    final daySet = days.toSet();
    for (int offset = 0; offset <= 7; offset++) {
      final candidate = DateTime(
        base.year,
        base.month,
        base.day + offset,
        hour,
        minute,
      );
      if (daySet.contains(candidate.weekday) && candidate.isAfter(base)) {
        return candidate;
      }
    }
    return null;
  }

  LockInReminderModel copyWith({
    String? id,
    String? title,
    String? message,
    int? hour,
    int? minute,
    List<int>? days,
    bool? enabled,
    int? targetFocusMinutes,
  }) {
    return LockInReminderModel(
      id: id ?? this.id,
      title: title ?? this.title,
      message: message ?? this.message,
      hour: hour ?? this.hour,
      minute: minute ?? this.minute,
      days: days ?? this.days,
      enabled: enabled ?? this.enabled,
      targetFocusMinutes: targetFocusMinutes ?? this.targetFocusMinutes,
    );
  }

  Map<String, Object?> toJson() {
    return {
      'id': id,
      'title': title,
      'message': message,
      'hour': hour,
      'minute': minute,
      'days': days,
      'enabled': enabled,
      'targetFocusMinutes': targetFocusMinutes,
    };
  }

  factory LockInReminderModel.fromJson(Map<String, dynamic> json) {
    final rawDays = json['days'];
    final parsedDays = <int>[];
    if (rawDays is List) {
      for (final d in rawDays) {
        if (d is num) {
          final v = d.toInt();
          if (v >= 1 && v <= 7 && !parsedDays.contains(v)) {
            parsedDays.add(v);
          }
        }
      }
    }
    parsedDays.sort();

    return LockInReminderModel(
      id: (json['id'] as String?) ??
          DateTime.now().millisecondsSinceEpoch.toString(),
      title: (json['title'] as String?) ?? 'Waktunya LockIn!',
      message: (json['message'] as String?) ??
          'Mulai sesi fokus dan kunci aplikasi distraksi.',
      hour: ((json['hour'] as num?)?.toInt() ?? 8).clamp(0, 23),
      minute: ((json['minute'] as num?)?.toInt() ?? 0).clamp(0, 59),
      days: parsedDays.isEmpty ? const [1, 2, 3, 4, 5] : parsedDays,
      enabled: (json['enabled'] as bool?) ?? true,
      targetFocusMinutes:
          ((json['targetFocusMinutes'] as num?)?.toInt() ?? 25).clamp(1, 180),
    );
  }
}

class ReminderSettingsState {
  const ReminderSettingsState({
    this.masterEnabled = true,
    this.notifyBeforeFocusSchedule = true,
    this.preScheduleOffsetMinutes = 10,
    this.dailyStreakNudgeEnabled = false,
    this.streakNudgeHour = 20,
    this.streakNudgeMinute = 30,
    this.reminders = const [],
  });

  final bool masterEnabled;
  final bool notifyBeforeFocusSchedule;
  final int preScheduleOffsetMinutes;
  final bool dailyStreakNudgeEnabled;
  final int streakNudgeHour;
  final int streakNudgeMinute;
  final List<LockInReminderModel> reminders;

  factory ReminderSettingsState.defaults() {
    return const ReminderSettingsState(
      masterEnabled: true,
      notifyBeforeFocusSchedule: true,
      preScheduleOffsetMinutes: 10,
      dailyStreakNudgeEnabled: false,
      streakNudgeHour: 20,
      streakNudgeMinute: 30,
      reminders: [
        LockInReminderModel(
          id: 'morning_lockin',
          title: 'Waktunya LockIn Pagi!',
          message: 'Mulai sesi fokus pagi dan kunci aplikasi distraksi.',
          hour: 8,
          minute: 0,
          days: [1, 2, 3, 4, 5],
          enabled: false,
          targetFocusMinutes: 25,
        ),
        LockInReminderModel(
          id: 'evening_deep_work',
          title: 'Sesi Deep Work Malam',
          message:
              'Luangkan 25 menit fokus tanpa gangguan sebelum istirahat.',
          hour: 20,
          minute: 0,
          days: [1, 2, 3, 4, 5, 6, 7],
          enabled: false,
          targetFocusMinutes: 25,
        ),
      ],
    );
  }

  int get enabledReminderCount =>
      masterEnabled ? reminders.where((r) => r.enabled).length : 0;

  String get formattedStreakNudgeTime =>
      '${streakNudgeHour.toString().padLeft(2, '0')}:${streakNudgeMinute.toString().padLeft(2, '0')}';

  ({LockInReminderModel reminder, DateTime nextAt})? get nextUpcomingReminder {
    if (!masterEnabled) return null;
    final now = DateTime.now();
    ({LockInReminderModel reminder, DateTime nextAt})? best;
    for (final r in reminders) {
      final occ = r.nextOccurrence(now);
      if (occ == null) continue;
      if (best == null || occ.isBefore(best.nextAt)) {
        best = (reminder: r, nextAt: occ);
      }
    }
    return best;
  }

  ReminderSettingsState copyWith({
    bool? masterEnabled,
    bool? notifyBeforeFocusSchedule,
    int? preScheduleOffsetMinutes,
    bool? dailyStreakNudgeEnabled,
    int? streakNudgeHour,
    int? streakNudgeMinute,
    List<LockInReminderModel>? reminders,
  }) {
    return ReminderSettingsState(
      masterEnabled: masterEnabled ?? this.masterEnabled,
      notifyBeforeFocusSchedule:
          notifyBeforeFocusSchedule ?? this.notifyBeforeFocusSchedule,
      preScheduleOffsetMinutes:
          preScheduleOffsetMinutes ?? this.preScheduleOffsetMinutes,
      dailyStreakNudgeEnabled:
          dailyStreakNudgeEnabled ?? this.dailyStreakNudgeEnabled,
      streakNudgeHour: streakNudgeHour ?? this.streakNudgeHour,
      streakNudgeMinute: streakNudgeMinute ?? this.streakNudgeMinute,
      reminders: reminders ?? this.reminders,
    );
  }

  Map<String, Object?> toJson() {
    return {
      'masterEnabled': masterEnabled,
      'notifyBeforeFocusSchedule': notifyBeforeFocusSchedule,
      'preScheduleOffsetMinutes': preScheduleOffsetMinutes,
      'dailyStreakNudgeEnabled': dailyStreakNudgeEnabled,
      'streakNudgeHour': streakNudgeHour,
      'streakNudgeMinute': streakNudgeMinute,
      'reminders': reminders.map((r) => r.toJson()).toList(growable: false),
    };
  }

  factory ReminderSettingsState.fromJson(Map<String, dynamic> json) {
    final rawReminders = json['reminders'];
    final parsedReminders = <LockInReminderModel>[];
    if (rawReminders is List) {
      for (final item in rawReminders) {
        if (item is Map<String, dynamic>) {
          parsedReminders.add(LockInReminderModel.fromJson(item));
        }
      }
    }

    return ReminderSettingsState(
      masterEnabled: (json['masterEnabled'] as bool?) ?? true,
      notifyBeforeFocusSchedule:
          (json['notifyBeforeFocusSchedule'] as bool?) ?? true,
      preScheduleOffsetMinutes:
          ((json['preScheduleOffsetMinutes'] as num?)?.toInt() ?? 10)
              .clamp(1, 120),
      dailyStreakNudgeEnabled:
          (json['dailyStreakNudgeEnabled'] as bool?) ?? false,
      streakNudgeHour:
          ((json['streakNudgeHour'] as num?)?.toInt() ?? 20).clamp(0, 23),
      streakNudgeMinute:
          ((json['streakNudgeMinute'] as num?)?.toInt() ?? 30).clamp(0, 59),
      reminders: rawReminders is List
          ? parsedReminders
          : ReminderSettingsState.defaults().reminders,
    );
  }
}
