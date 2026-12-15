import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lockinapp/core/native/blocker_bridge.dart';
import 'package:lockinapp/presentation/providers/blocker_provider.dart';
import 'package:lockinapp/presentation/providers/streak_provider.dart';

final screenTimeAnalyticsProvider =
    FutureProvider.family<ScreenTimeAnalyticsData, int>((ref, days) async {
  final bridge = ref.read(blockerBridgeProvider);
  final data = await bridge.getScreenTimeAnalytics(days: days);

  // Sinkronkan menit pemakaian sosmed hari ini ke daily_stats untuk evaluasi Streak Goals
  if (days == 1 && data.hasPermission) {
    final blocked =
        ref.read(blockerControllerProvider).value?.blockedPackages ?? const {};
    if (blocked.isNotEmpty) {
      final socialMs = data.apps
          .where((a) => blocked.contains(a.packageName))
          .fold<int>(0, (sum, a) => sum + a.totalMs);
      final socialMinutes = (socialMs / 60000).round();
      await ref
          .read(streakRepositoryProvider)
          .updateTodayWellnessMetrics(socialMediaMinutes: socialMinutes);
    }
  }

  return data;
});
