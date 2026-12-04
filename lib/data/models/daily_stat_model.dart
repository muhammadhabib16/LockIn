class DailyStatModel {
  const DailyStatModel({
    required this.dateKey,
    required this.totalFocusMinutes,
    required this.completedPomodoros,
    required this.completedTasks,
    required this.isStreakMet,
  });

  final String dateKey;
  final int totalFocusMinutes;
  final int completedPomodoros;
  final int completedTasks;
  final bool isStreakMet;

  factory DailyStatModel.empty(String dateKey) {
    return DailyStatModel(
      dateKey: dateKey,
      totalFocusMinutes: 0,
      completedPomodoros: 0,
      completedTasks: 0,
      isStreakMet: false,
    );
  }

  factory DailyStatModel.fromMap(Map<String, Object?> map) {
    return DailyStatModel(
      dateKey: (map['date_key'] as String?) ?? '',
      totalFocusMinutes: (map['total_focus_minutes'] as int?) ?? 0,
      completedPomodoros: (map['completed_pomodoros'] as int?) ?? 0,
      completedTasks: (map['completed_tasks'] as int?) ?? 0,
      isStreakMet: ((map['is_streak_met'] as int?) ?? 0) == 1,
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
