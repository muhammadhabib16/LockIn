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

class AppUsageItem {
  const AppUsageItem({
    required this.packageName,
    required this.appName,
    required this.totalMs,
    required this.launchCount,
  });

  final String packageName;
  final String appName;
  final int totalMs;
  final int launchCount;

  int get totalMinutes => (totalMs / 60000).round();

  factory AppUsageItem.fromMap(Map<Object?, Object?> map) {
    return AppUsageItem(
      packageName: (map['packageName'] as String?) ?? '',
      appName: (map['appName'] as String?) ?? '',
      totalMs: ((map['totalMs'] as num?) ?? 0).toInt(),
      launchCount: ((map['launchCount'] as num?) ?? 0).toInt(),
    );
  }
}

class DailyScreenTimePoint {
  const DailyScreenTimePoint({
    required this.dateKey,
    required this.dayLabel,
    required this.totalMinutes,
  });

  final String dateKey;
  final String dayLabel;
  final int totalMinutes;

  factory DailyScreenTimePoint.fromMap(Map<Object?, Object?> map) {
    return DailyScreenTimePoint(
      dateKey: (map['dateKey'] as String?) ?? '',
      dayLabel: (map['dayLabel'] as String?) ?? '',
      totalMinutes: ((map['totalMinutes'] as num?) ?? 0).toInt(),
    );
  }
}

class ScreenTimeAnalyticsData {
  const ScreenTimeAnalyticsData({
    required this.hasPermission,
    required this.totalMs,
    required this.yesterdayTotalMs,
    required this.apps,
    required this.dailyTotals,
  });

  final bool hasPermission;
  final int totalMs;
  final int yesterdayTotalMs;
  final List<AppUsageItem> apps;
  final List<DailyScreenTimePoint> dailyTotals;

  int get totalMinutes => (totalMs / 60000).round();

  factory ScreenTimeAnalyticsData.fromMap(Map<Object?, Object?> map) {
    final rawApps = (map['apps'] as List<Object?>?) ?? const [];
    final rawDaily = (map['dailyTotals'] as List<Object?>?) ?? const [];
    return ScreenTimeAnalyticsData(
      hasPermission: (map['hasPermission'] as bool?) ?? false,
      totalMs: ((map['totalMs'] as num?) ?? 0).toInt(),
      yesterdayTotalMs: ((map['yesterdayTotalMs'] as num?) ?? 0).toInt(),
      apps: rawApps
          .whereType<Map<Object?, Object?>>()
          .map(AppUsageItem.fromMap)
          .toList(growable: false),
      dailyTotals: rawDaily
          .whereType<Map<Object?, Object?>>()
          .map(DailyScreenTimePoint.fromMap)
          .toList(growable: false),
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

  Future<void> setKeepScreenOn(bool enabled) async {
    try {
      await _channel.invokeMethod<bool>('setKeepScreenOn', {'enabled': enabled});
    } catch (_) {
      // Abaikan jika channel belum tersedia (mis. saat hot restart / test)
    }
  }

  Future<bool> hasNotificationPermission() async {
    final result =
        await _channel.invokeMethod<bool>('hasNotificationPermission');
    return result ?? true;
  }

  Future<void> openNotificationSettings() async {
    await _channel.invokeMethod<void>('openNotificationSettings');
  }

  Future<String?> getLocalTimezone() async {
    try {
      return await _channel.invokeMethod<String>('getLocalTimezone');
    } catch (_) {
      return null;
    }
  }

  Future<void> setAmbienceAudio({
    required String mode,
    required double volume,
  }) async {
    try {
      await _channel.invokeMethod<bool>('setAmbienceAudio', {
        'mode': mode,
        'volume': volume.clamp(0.0, 1.0),
      });
    } catch (_) {
      // Abaikan jika channel belum tersedia (mis. saat unit test)
    }
  }

  Future<void> refreshHomeWidgets() async {
    try {
      await _channel.invokeMethod<bool>('refreshHomeWidgets');
    } catch (_) {
      // Abaikan jika channel belum tersedia
    }
  }

  Future<String?> consumePendingWidgetAction() async {
    try {
      return await _channel.invokeMethod<String>('consumePendingWidgetAction');
    } catch (_) {
      return null;
    }
  }

  void setWidgetActionListener(void Function(String action)? onAction) {
    if (onAction == null) {
      _channel.setMethodCallHandler(null);
      return;
    }
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'onWidgetAction' && call.arguments is String) {
        onAction(call.arguments as String);
      }
    });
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

  Future<ScreenTimeAnalyticsData> getScreenTimeAnalytics({int days = 1}) async {
    final raw = await _channel.invokeMethod<Map<Object?, Object?>>(
      'getScreenTimeAnalytics',
      {'days': days},
    );
    if (raw == null) {
      return const ScreenTimeAnalyticsData(
        hasPermission: false,
        totalMs: 0,
        yesterdayTotalMs: 0,
        apps: [],
        dailyTotals: [],
      );
    }
    return ScreenTimeAnalyticsData.fromMap(raw);
  }

  Future<bool> hasActivityPermission() async {
    final result = await _channel.invokeMethod<bool>('hasActivityPermission');
    return result ?? false;
  }

  Future<bool> requestActivityPermission() async {
    final result =
        await _channel.invokeMethod<bool>('requestActivityPermission');
    return result ?? false;
  }

  Future<({int steps, bool hasSensor, bool hasPermission})>
      getTodaySensorSteps() async {
    final raw =
        await _channel.invokeMethod<Map<Object?, Object?>>('getTodaySensorSteps');
    if (raw == null) {
      return (steps: 0, hasSensor: false, hasPermission: false);
    }
    return (
      steps: ((raw['steps'] as num?) ?? 0).toInt(),
      hasSensor: (raw['hasSensor'] as bool?) ?? false,
      hasPermission: (raw['hasPermission'] as bool?) ?? false,
    );
  }
}

final blockerBridgeProvider = Provider<BlockerBridge>((ref) {
  return const BlockerBridge();
});
