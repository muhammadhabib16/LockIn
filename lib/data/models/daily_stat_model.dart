class DailyStatModel {
  const DailyStatModel({
    required this.dateKey,
    required this.totalFocusMinutes,
    required this.completedPomodoros,
    required this.completedTasks,
    this.totalSocialMediaMinutes = 0,
    this.dailySteps = 0,
    required this.isStreakMet,
  });

  final String dateKey;
  final int totalFocusMinutes;
  final int completedPomodoros;
  final int completedTasks;
  final int totalSocialMediaMinutes;
  final int dailySteps;
  final bool isStreakMet;

  factory DailyStatModel.empty(String dateKey) {
    return DailyStatModel(
      dateKey: dateKey,
      totalFocusMinutes: 0,
      completedPomodoros: 0,
      completedTasks: 0,
      totalSocialMediaMinutes: 0,
      dailySteps: 0,
      isStreakMet: false,
    );
  }

  factory DailyStatModel.fromMap(Map<String, Object?> map) {
    return DailyStatModel(
      dateKey: (map['date_key'] as String?) ?? '',
      totalFocusMinutes: (map['total_focus_minutes'] as int?) ?? 0,
      completedPomodoros: (map['completed_pomodoros'] as int?) ?? 0,
      completedTasks: (map['completed_tasks'] as int?) ?? 0,
      totalSocialMediaMinutes: (map['total_social_media_minutes'] as int?) ?? 0,
      dailySteps: (map['daily_steps'] as int?) ?? 0,
      isStreakMet: ((map['is_streak_met'] as int?) ?? 0) == 1,
    );
  }
}

enum StreakGoalRule {
  anyOne('any_one'),
  allActive('all_active');

  const StreakGoalRule(this.storageValue);
  final String storageValue;

  static StreakGoalRule fromStorage(String? value) {
    return StreakGoalRule.values.firstWhere(
      (r) => r.storageValue == value,
      orElse: () => StreakGoalRule.anyOne,
    );
  }
}

class StreakGoalsConfig {
  const StreakGoalsConfig({
    this.rule = StreakGoalRule.anyOne,
    this.enableFocusGoal = true,
    this.minFocusSessions = 1,
    this.enableTasksGoal = true,
    this.minCompletedTasks = 1,
    this.enableSocialCapGoal = false,
    this.maxSocialMediaMinutes = 45,
    this.enableStepsGoal = false,
    this.minDailySteps = 6000,
  });

  final StreakGoalRule rule;
  final bool enableFocusGoal;
  final int minFocusSessions;
  final bool enableTasksGoal;
  final int minCompletedTasks;
  final bool enableSocialCapGoal;
  final int maxSocialMediaMinutes;
  final bool enableStepsGoal;
  final int minDailySteps;

  int get activeGoalsCount {
    var count = 0;
    if (enableFocusGoal) count++;
    if (enableTasksGoal) count++;
    if (enableSocialCapGoal) count++;
    if (enableStepsGoal) count++;
    return count;
  }

  int metGoalsCount(DailyStatModel stat) {
    var met = 0;
    if (enableFocusGoal && stat.completedPomodoros >= minFocusSessions) met++;
    if (enableTasksGoal && stat.completedTasks >= minCompletedTasks) met++;
    if (enableSocialCapGoal &&
        stat.totalSocialMediaMinutes <= maxSocialMediaMinutes &&
        (stat.completedPomodoros > 0 ||
            stat.completedTasks > 0 ||
            stat.dailySteps > 0 ||
            stat.totalSocialMediaMinutes > 0)) {
      met++;
    }
    if (enableStepsGoal && stat.dailySteps >= minDailySteps) met++;
    return met;
  }

  bool isStreakMetFor(DailyStatModel stat) {
    final active = activeGoalsCount;
    if (active == 0) {
      return stat.completedPomodoros > 0 || stat.completedTasks > 0;
    }
    final met = metGoalsCount(stat);
    return rule == StreakGoalRule.allActive ? met >= active : met >= 1;
  }

  Map<String, Object?> toJson() => {
        'rule': rule.storageValue,
        'enableFocusGoal': enableFocusGoal,
        'minFocusSessions': minFocusSessions,
        'enableTasksGoal': enableTasksGoal,
        'minCompletedTasks': minCompletedTasks,
        'enableSocialCapGoal': enableSocialCapGoal,
        'maxSocialMediaMinutes': maxSocialMediaMinutes,
        'enableStepsGoal': enableStepsGoal,
        'minDailySteps': minDailySteps,
      };

  factory StreakGoalsConfig.fromJson(Map<String, dynamic> json) {
    return StreakGoalsConfig(
      rule: StreakGoalRule.fromStorage(json['rule'] as String?),
      enableFocusGoal: (json['enableFocusGoal'] as bool?) ?? true,
      minFocusSessions: ((json['minFocusSessions'] as num?)?.toInt() ?? 1)
          .clamp(1, 12),
      enableTasksGoal: (json['enableTasksGoal'] as bool?) ?? true,
      minCompletedTasks: ((json['minCompletedTasks'] as num?)?.toInt() ?? 1)
          .clamp(1, 20),
      enableSocialCapGoal: (json['enableSocialCapGoal'] as bool?) ?? false,
      maxSocialMediaMinutes:
          ((json['maxSocialMediaMinutes'] as num?)?.toInt() ?? 45)
              .clamp(10, 240),
      enableStepsGoal: (json['enableStepsGoal'] as bool?) ?? false,
      minDailySteps: ((json['minDailySteps'] as num?)?.toInt() ?? 6000)
          .clamp(1000, 30000),
    );
  }

  StreakGoalsConfig copyWith({
    StreakGoalRule? rule,
    bool? enableFocusGoal,
    int? minFocusSessions,
    bool? enableTasksGoal,
    int? minCompletedTasks,
    bool? enableSocialCapGoal,
    int? maxSocialMediaMinutes,
    bool? enableStepsGoal,
    int? minDailySteps,
  }) {
    return StreakGoalsConfig(
      rule: rule ?? this.rule,
      enableFocusGoal: enableFocusGoal ?? this.enableFocusGoal,
      minFocusSessions: minFocusSessions ?? this.minFocusSessions,
      enableTasksGoal: enableTasksGoal ?? this.enableTasksGoal,
      minCompletedTasks: minCompletedTasks ?? this.minCompletedTasks,
      enableSocialCapGoal: enableSocialCapGoal ?? this.enableSocialCapGoal,
      maxSocialMediaMinutes:
          maxSocialMediaMinutes ?? this.maxSocialMediaMinutes,
      enableStepsGoal: enableStepsGoal ?? this.enableStepsGoal,
      minDailySteps: minDailySteps ?? this.minDailySteps,
    );
  }
}

class StreakSummary {
  const StreakSummary({
    required this.currentStreak,
    required this.longestStreak,
    required this.todayStat,
    required this.last7Days,
  });

  final int currentStreak;
  final int longestStreak;
  final DailyStatModel todayStat;
  final List<DailyStatModel> last7Days;
}
