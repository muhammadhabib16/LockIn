import 'package:flutter_test/flutter_test.dart';
import 'package:lockinapp/data/models/daily_stat_model.dart';

void main() {
  group('DailyStatModel', () {
    test('empty and fromMap populate all fields accurately', () {
      final empty = DailyStatModel.empty('2026-12-21');
      expect(empty.dateKey, '2026-12-21');
      expect(empty.totalFocusMinutes, 0);
      expect(empty.completedPomodoros, 0);
      expect(empty.completedTasks, 0);
      expect(empty.totalSocialMediaMinutes, 0);
      expect(empty.dailySteps, 0);
      expect(empty.isStreakMet, isFalse);

      final stat = DailyStatModel.fromMap({
        'date_key': '2026-12-21',
        'total_focus_minutes': 50,
        'completed_pomodoros': 2,
        'completed_tasks': 3,
        'total_social_media_minutes': 20,
        'daily_steps': 7500,
        'is_streak_met': 1,
      });
      expect(stat.totalFocusMinutes, 50);
      expect(stat.completedPomodoros, 2);
      expect(stat.completedTasks, 3);
      expect(stat.totalSocialMediaMinutes, 20);
      expect(stat.dailySteps, 7500);
      expect(stat.isStreakMet, isTrue);
    });
  });

  group('StreakGoalsConfig', () {
    test('anyOne rule succeeds when at least one active goal is met', () {
      const cfg = StreakGoalsConfig(
        rule: StreakGoalRule.anyOne,
        enableFocusGoal: true,
        minFocusSessions: 2,
        enableTasksGoal: true,
        minCompletedTasks: 1,
      );
      const onlyTaskMet = DailyStatModel(
        dateKey: '2026-12-21',
        totalFocusMinutes: 0,
        completedPomodoros: 0,
        completedTasks: 1,
        isStreakMet: false,
      );
      const noneMet = DailyStatModel(
        dateKey: '2026-12-21',
        totalFocusMinutes: 10,
        completedPomodoros: 1,
        completedTasks: 0,
        isStreakMet: false,
      );

      expect(cfg.activeGoalsCount, 2);
      expect(cfg.metGoalsCount(onlyTaskMet), 1);
      expect(cfg.isStreakMetFor(onlyTaskMet), isTrue);
      expect(cfg.isStreakMetFor(noneMet), isFalse);
    });

    test('allActive rule requires every active goal to be met', () {
      const cfg = StreakGoalsConfig(
        rule: StreakGoalRule.allActive,
        enableFocusGoal: true,
        minFocusSessions: 1,
        enableTasksGoal: true,
        minCompletedTasks: 2,
        enableStepsGoal: true,
        minDailySteps: 5000,
      );
      const partial = DailyStatModel(
        dateKey: '2026-12-21',
        totalFocusMinutes: 25,
        completedPomodoros: 1,
        completedTasks: 2,
        dailySteps: 3000,
        isStreakMet: false,
      );
      const full = DailyStatModel(
        dateKey: '2026-12-21',
        totalFocusMinutes: 25,
        completedPomodoros: 1,
        completedTasks: 2,
        dailySteps: 6000,
        isStreakMet: false,
      );

      expect(cfg.activeGoalsCount, 3);
      expect(cfg.isStreakMetFor(partial), isFalse);
      expect(cfg.isStreakMetFor(full), isTrue);
    });

    test('social cap goal requires some activity on that day', () {
      const cfg = StreakGoalsConfig(
        rule: StreakGoalRule.allActive,
        enableFocusGoal: false,
        enableTasksGoal: false,
        enableSocialCapGoal: true,
        maxSocialMediaMinutes: 45,
      );
      final completelyEmpty = DailyStatModel.empty('2026-12-21');
      const underCapWithActivity = DailyStatModel(
        dateKey: '2026-12-21',
        totalFocusMinutes: 0,
        completedPomodoros: 0,
        completedTasks: 0,
        totalSocialMediaMinutes: 30,
        isStreakMet: false,
      );
      const overCap = DailyStatModel(
        dateKey: '2026-12-21',
        totalFocusMinutes: 0,
        completedPomodoros: 0,
        completedTasks: 0,
        totalSocialMediaMinutes: 60,
        isStreakMet: false,
      );

      expect(cfg.isStreakMetFor(completelyEmpty), isFalse);
      expect(cfg.isStreakMetFor(underCapWithActivity), isTrue);
      expect(cfg.isStreakMetFor(overCap), isFalse);
    });

    test('falls back to pomodoro or task completion when no goals are active', () {
      const cfg = StreakGoalsConfig(
        enableFocusGoal: false,
        enableTasksGoal: false,
        enableSocialCapGoal: false,
        enableStepsGoal: false,
      );
      expect(cfg.activeGoalsCount, 0);
      expect(cfg.isStreakMetFor(DailyStatModel.empty('2026-12-21')), isFalse);
      expect(
        cfg.isStreakMetFor(
          const DailyStatModel(
            dateKey: '2026-12-21',
            totalFocusMinutes: 25,
            completedPomodoros: 1,
            completedTasks: 0,
            isStreakMet: false,
          ),
        ),
        isTrue,
      );
    });

    test('toJson / fromJson round-trip and clamping', () {
      const cfg = StreakGoalsConfig(
        rule: StreakGoalRule.allActive,
        enableFocusGoal: true,
        minFocusSessions: 3,
        enableTasksGoal: true,
        minCompletedTasks: 4,
        enableSocialCapGoal: true,
        maxSocialMediaMinutes: 60,
        enableStepsGoal: true,
        minDailySteps: 8000,
      );
      final restored = StreakGoalsConfig.fromJson(
        cfg.toJson().cast<String, dynamic>(),
      );
      expect(restored.rule, StreakGoalRule.allActive);
      expect(restored.minFocusSessions, 3);
      expect(restored.minCompletedTasks, 4);
      expect(restored.maxSocialMediaMinutes, 60);
      expect(restored.minDailySteps, 8000);

      final clamped = StreakGoalsConfig.fromJson({
        'rule': 'unknown',
        'minFocusSessions': 99,
        'minCompletedTasks': 0,
        'maxSocialMediaMinutes': 500,
        'minDailySteps': 100,
      });
      expect(clamped.rule, StreakGoalRule.anyOne);
      expect(clamped.minFocusSessions, 12);
      expect(clamped.minCompletedTasks, 1);
      expect(clamped.maxSocialMediaMinutes, 240);
      expect(clamped.minDailySteps, 1000);
    });
  });
}
