import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class InstalledApp {
  const InstalledApp({
    required this.name,
    required this.packageName,
  });

  final String name;
  final String packageName;

  factory InstalledApp.fromMap(Map<Object?, Object?> map) {
    return InstalledApp(
      name: (map['name'] as String?) ?? '',
      packageName: (map['packageName'] as String?) ?? '',
    );
  }
}

class BlockerBridge {
  const BlockerBridge();

  static const MethodChannel _channel =
      MethodChannel('com.bos.productivity/blocker');

  Future<bool> hasOverlayPermission() async {
    final result = await _channel.invokeMethod<bool>('hasOverlayPermission');
    return result ?? false;
  }

  Future<void> requestOverlayPermission() async {
    await _channel.invokeMethod<void>('requestOverlayPermission');
  }

  Future<bool> hasUsageAccessPermission() async {
    final result =
        await _channel.invokeMethod<bool>('hasUsageAccessPermission');
    return result ?? false;
  }

  Future<void> openUsageAccessSettings() async {
    await _channel.invokeMethod<void>('openUsageAccessSettings');
  }

  Future<void> syncBlockerService() async {
    await _channel.invokeMethod<void>('syncBlockerService');
  }

  Future<bool> hasExactAlarmPermission() async {
    final result = await _channel.invokeMethod<bool>('hasExactAlarmPermission');
    return result ?? false;
  }

  Future<void> requestExactAlarmPermission() async {
    await _channel.invokeMethod<void>('requestExactAlarmPermission');
  }

  Future<bool> isBatteryOptimizationIgnored() async {
    final result =
        await _channel.invokeMethod<bool>('isBatteryOptimizationIgnored');
    return result ?? false;
  }

  Future<void> requestIgnoreBatteryOptimization() async {
    await _channel.invokeMethod<void>('requestIgnoreBatteryOptimization');
  }

  Future<List<InstalledApp>> getInstalledApps() async {
    final rawList =
        await _channel.invokeMethod<List<Object?>>('getInstalledApps');
    if (rawList == null) return const [];
    return rawList
        .whereType<Map<Object?, Object?>>()
        .map(InstalledApp.fromMap)
        .toList(growable: false);
  }
}

final blockerBridgeProvider = Provider<BlockerBridge>((ref) {
  return const BlockerBridge();
});
