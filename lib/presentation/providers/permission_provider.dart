import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lockinapp/core/native/blocker_bridge.dart';
import 'package:lockinapp/core/services/notification_service.dart';

class PermissionStatusState {
  const PermissionStatusState({
    required this.hasOverlay,
    required this.hasUsageAccess,
    required this.hasExactAlarm,
    required this.isBatteryOptimizationIgnored,
    this.hasNotification = true,
  });

  final bool hasOverlay;
  final bool hasUsageAccess;
  final bool hasExactAlarm;
  final bool isBatteryOptimizationIgnored;
  final bool hasNotification;

  bool get isTimerAlarmReady => hasExactAlarm && hasNotification;

  bool get allCriticalGranted =>
      hasOverlay && hasUsageAccess && hasExactAlarm;

  bool get allGranted =>
      allCriticalGranted && isBatteryOptimizationIgnored && hasNotification;

  int get grantedCount {
    var count = 0;
    if (hasOverlay) count++;
    if (hasUsageAccess) count++;
    if (hasExactAlarm) count++;
    if (isBatteryOptimizationIgnored) count++;
    return count;
  }
}

class PermissionController extends AsyncNotifier<PermissionStatusState> {
  @override
  Future<PermissionStatusState> build() async {
    return _fetchPermissions();
  }

  Future<PermissionStatusState> _fetchPermissions() async {
    final bridge = ref.read(blockerBridgeProvider);
    final results = await Future.wait<bool>([
      bridge.hasOverlayPermission(),
      bridge.hasUsageAccessPermission(),
      bridge.hasExactAlarmPermission(),
      bridge.isBatteryOptimizationIgnored(),
      bridge.hasNotificationPermission(),
    ]);

    return PermissionStatusState(
      hasOverlay: results[0],
      hasUsageAccess: results[1],
      hasExactAlarm: results[2],
      isBatteryOptimizationIgnored: results[3],
      hasNotification: results[4],
    );
  }

  Future<void> refresh() async {
    state = await AsyncValue.guard(_fetchPermissions);
    await ref.read(blockerBridgeProvider).syncBlockerService();
  }

  Future<void> requestOverlay() async {
    await ref.read(blockerBridgeProvider).requestOverlayPermission();
  }

  Future<void> openUsageAccessSettings() async {
    await ref.read(blockerBridgeProvider).openUsageAccessSettings();
  }

  Future<void> requestExactAlarm() async {
    await ref.read(blockerBridgeProvider).requestExactAlarmPermission();
  }

  Future<void> requestTimerNotificationPermission() async {
    final granted =
        await ref.read(notificationServiceProvider).requestPermissionIfNeeded();
    final stillGranted =
        await ref.read(blockerBridgeProvider).hasNotificationPermission();
    if (!granted || !stillGranted) {
      await ref.read(blockerBridgeProvider).openNotificationSettings();
    }
    await refresh();
  }

  Future<void> requestIgnoreBatteryOptimization() async {
    await ref.read(blockerBridgeProvider).requestIgnoreBatteryOptimization();
  }
}

final permissionControllerProvider =
    AsyncNotifierProvider<PermissionController, PermissionStatusState>(
  PermissionController.new,
);
