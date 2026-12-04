import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lockinapp/data/models/daily_stat_model.dart';
import 'package:lockinapp/data/models/focus_session_model.dart';
import 'package:lockinapp/data/repositories/streak_repository.dart';
import 'package:lockinapp/presentation/providers/notes_provider.dart';

final streakRepositoryProvider = Provider<StreakRepository>((ref) {
  return StreakRepository(ref.read(databaseHelperProvider));
});

class StreakNotifier extends AsyncNotifier<StreakSummary> {
  @override
  Future<StreakSummary> build() async {
    return ref.read(streakRepositoryProvider).getStreakSummary();
  }

  Future<void> refresh() async {
    state = await AsyncValue.guard(
      () => ref.read(streakRepositoryProvider).getStreakSummary(),
    );
  }
}

final streakProvider = AsyncNotifierProvider<StreakNotifier, StreakSummary>(
  StreakNotifier.new,
);

final recentFocusSessionsProvider =
    FutureProvider<List<FocusSessionModel>>((ref) async {
  return ref.read(streakRepositoryProvider).getRecentFocusSessions(limit: 15);
});
