import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lockinapp/core/native/blocker_bridge.dart';

class PermissionStatusState {
  const PermissionStatusState({
    required this.hasOverlay,
    required this.hasAccessibility,
    required this.hasExactAlarm,
    required this.isBatteryOptimizationIgnored,
  });

  final bool hasOverlay;
  final bool hasAccessibility;
  final bool hasExactAlarm;
  final bool isBatteryOptimizationIgnored;

  bool get allCriticalGranted =>
      hasOverlay && hasAccessibility && hasExactAlarm;

  bool get allGranted => allCriticalGranted && isBatteryOptimizationIgnored;

  int get grantedCount {
    var count = 0;
    if (hasOverlay) count++;
    if (hasAccessibility) count++;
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
      bridge.hasAccessibilityPermission(),
      bridge.hasExactAlarmPermission(),
      bridge.isBatteryOptimizationIgnored(),
    ]);

    return PermissionStatusState(
      hasOverlay: results[0],
      hasAccessibility: results[1],
      hasExactAlarm: results[2],
      isBatteryOptimizationIgnored: results[3],
    );
  }

  Future<void> refresh() async {
    state = await AsyncValue.guard(_fetchPermissions);
  }

  Future<void> requestOverlay() async {
    await ref.read(blockerBridgeProvider).requestOverlayPermission();
  }

  Future<void> openAccessibilitySettings() async {
    await ref.read(blockerBridgeProvider).openAccessibilitySettings();
  }

  Future<void> requestExactAlarm() async {
    await ref.read(blockerBridgeProvider).requestExactAlarmPermission();
  }

  Future<void> requestIgnoreBatteryOptimization() async {
    await ref.read(blockerBridgeProvider).requestIgnoreBatteryOptimization();
  }
}

final permissionControllerProvider =
    AsyncNotifierProvider<PermissionController, PermissionStatusState>(
  PermissionController.new,
);
