import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lockinapp/core/native/blocker_bridge.dart';
import 'package:lockinapp/data/models/daily_stat_model.dart';
import 'package:lockinapp/presentation/providers/streak_provider.dart';

class WellnessState {
  const WellnessState({
    required this.todaySteps,
    required this.stepGoal,
    required this.hasPermission,
    required this.hasSensor,
    required this.last7Days,
    required this.todayFocusMinutes,
  });

  final int todaySteps;
  final int stepGoal;
  final bool hasPermission;
  final bool hasSensor;
  final List<DailyStatModel> last7Days;
  final int todayFocusMinutes;

  double get progress =>
      stepGoal > 0 ? (todaySteps / stepGoal).clamp(0.0, 1.0) : 0.0;
  int get percent => (progress * 100).round();
  double get distanceKm => todaySteps * 0.00075;
  int get activeKcal => (todaySteps * 0.038).round();
  int get walkingMinutes => (todaySteps / 100).round();

  int get daysHitGoal =>
      last7Days.where((d) => d.dailySteps >= stepGoal).length;
}

class WellnessNotifier extends AsyncNotifier<WellnessState> {
  @override
  Future<WellnessState> build() async {
    return _load();
  }

  Future<WellnessState> _load() async {
    final bridge = ref.read(blockerBridgeProvider);
    final streakRepo = ref.read(streakRepositoryProvider);
    final goals = await streakRepo.loadGoalsConfig();
    final sensorResult = await bridge.getTodaySensorSteps();
    final summary = await streakRepo.getStreakSummary();

    final dbSteps = summary.todayStat.dailySteps;
    final effectiveSteps =
        sensorResult.steps > dbSteps ? sensorResult.steps : dbSteps;

    if (effectiveSteps > dbSteps) {
      await streakRepo.updateTodayWellnessMetrics(dailySteps: effectiveSteps);
    }

    final refreshed = effectiveSteps > dbSteps
        ? await streakRepo.getStreakSummary()
        : summary;

    return WellnessState(
      todaySteps: effectiveSteps,
      stepGoal: goals.minDailySteps,
      hasPermission: sensorResult.hasPermission,
      hasSensor: sensorResult.hasSensor,
      last7Days: refreshed.last7Days,
      todayFocusMinutes: refreshed.todayStat.totalFocusMinutes,
    );
  }

  Future<void> refresh() async {
    state = await AsyncValue.guard(_load);
    ref.invalidate(streakProvider);
  }

  Future<void> requestPermission() async {
    final ok = await ref.read(blockerBridgeProvider).requestActivityPermission();
    if (ok) {
      await refresh();
    }
  }

  Future<void> addManualSteps(int delta) async {
    final current = state.value?.todaySteps ?? 0;
    final next = (current + delta).clamp(0, 200000);
    await ref
        .read(streakRepositoryProvider)
        .updateTodayWellnessMetrics(dailySteps: next);
    await refresh();
  }
}

final wellnessProvider =
    AsyncNotifierProvider<WellnessNotifier, WellnessState>(
  WellnessNotifier.new,
);
