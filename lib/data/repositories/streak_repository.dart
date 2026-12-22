import 'dart:convert';

import 'package:lockinapp/core/database/database_helper.dart';
import 'package:lockinapp/core/native/blocker_bridge.dart';
import 'package:lockinapp/data/models/daily_stat_model.dart';
import 'package:lockinapp/data/models/focus_session_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

class StreakRepository {
  StreakRepository(this._dbHelper);

  static const String goalsPrefsKey = 'streak_goals_config_json';
  static const String widgetStreakKey = 'widget_current_streak';
  static const String widgetTodayFocusKey = 'widget_today_focus_minutes';
  static const String widgetTodayStreakMetKey = 'widget_today_streak_met';
  static const String widgetTodayDateKey = 'widget_today_date_key';

  final DatabaseHelper _dbHelper;

  Future<StreakGoalsConfig> loadGoalsConfig() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(goalsPrefsKey);
    if (raw == null || raw.isEmpty) return const StreakGoalsConfig();
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return StreakGoalsConfig.fromJson(decoded);
      }
    } catch (_) {}
    return const StreakGoalsConfig();
  }

  Future<void> saveGoalsConfig(StreakGoalsConfig config) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(goalsPrefsKey, jsonEncode(config.toJson()));
    await _recalculateTodayStreakStatus(config: config);
    await getStreakSummary();
    await const BlockerBridge().refreshHomeWidgets();
  }

  Future<void> updateTodayWellnessMetrics({
    int? socialMediaMinutes,
    int? dailySteps,
  }) async {
    final db = await _dbHelper.database;
    final dateKey = formatDateKey(DateTime.now());
    final existing = await db.query(
      'daily_stats',
      where: 'date_key = ?',
      whereArgs: [dateKey],
      limit: 1,
    );
    final config = await loadGoalsConfig();

    if (existing.isEmpty) {
      final stat = DailyStatModel(
        dateKey: dateKey,
        totalFocusMinutes: 0,
        completedPomodoros: 0,
        completedTasks: 0,
        totalSocialMediaMinutes: socialMediaMinutes ?? 0,
        dailySteps: dailySteps ?? 0,
        isStreakMet: false,
      );
      await db.insert('daily_stats', {
        'date_key': dateKey,
        'total_focus_minutes': 0,
        'completed_pomodoros': 0,
        'completed_tasks': 0,
        'total_social_media_minutes': stat.totalSocialMediaMinutes,
        'daily_steps': stat.dailySteps,
        'is_streak_met': config.isStreakMetFor(stat) ? 1 : 0,
      });
      await getStreakSummary();
      await const BlockerBridge().refreshHomeWidgets();
      return;
    }

    final current = DailyStatModel.fromMap(existing.first);
    final updated = DailyStatModel(
      dateKey: dateKey,
      totalFocusMinutes: current.totalFocusMinutes,
      completedPomodoros: current.completedPomodoros,
      completedTasks: current.completedTasks,
      totalSocialMediaMinutes:
          socialMediaMinutes ?? current.totalSocialMediaMinutes,
      dailySteps: dailySteps ?? current.dailySteps,
      isStreakMet: current.isStreakMet,
    );
    await db.update(
      'daily_stats',
      {
        'total_social_media_minutes': updated.totalSocialMediaMinutes,
        'daily_steps': updated.dailySteps,
        'is_streak_met': config.isStreakMetFor(updated) ? 1 : 0,
      },
      where: 'date_key = ?',
      whereArgs: [dateKey],
    );
    await getStreakSummary();
    await const BlockerBridge().refreshHomeWidgets();
  }

  Future<void> _recalculateTodayStreakStatus({
    StreakGoalsConfig? config,
  }) async {
    final db = await _dbHelper.database;
    final dateKey = formatDateKey(DateTime.now());
    final existing = await db.query(
      'daily_stats',
      where: 'date_key = ?',
      whereArgs: [dateKey],
      limit: 1,
    );
    if (existing.isEmpty) return;
    final cfg = config ?? await loadGoalsConfig();
    final stat = DailyStatModel.fromMap(existing.first);
    await db.update(
      'daily_stats',
      {'is_streak_met': cfg.isStreakMetFor(stat) ? 1 : 0},
      where: 'date_key = ?',
      whereArgs: [dateKey],
    );
  }

  Future<void> recordCompletedFocusSession({
    required int durationMinutes,
    String label = '',
    DateTime? completedAt,
  }) async {
    final db = await _dbHelper.database;
    final timestamp = completedAt ?? DateTime.now();
    final dateKey = formatDateKey(timestamp);

    await db.insert('focus_sessions', {
      'duration_minutes': durationMinutes,
      'label': label.trim(),
      'completed_at': timestamp.millisecondsSinceEpoch,
    });

    final existing = await db.query(
      'daily_stats',
      where: 'date_key = ?',
      whereArgs: [dateKey],
      limit: 1,
    );

    final config = await loadGoalsConfig();
    if (existing.isEmpty) {
      final stat = DailyStatModel(
        dateKey: dateKey,
        totalFocusMinutes: durationMinutes,
        completedPomodoros: 1,
        completedTasks: 0,
        isStreakMet: false,
      );
      await db.insert('daily_stats', {
        'date_key': dateKey,
        'total_focus_minutes': durationMinutes,
        'completed_pomodoros': 1,
        'completed_tasks': 0,
        'total_social_media_minutes': 0,
        'daily_steps': 0,
        'is_streak_met': config.isStreakMetFor(stat) ? 1 : 0,
      });
      await getStreakSummary();
      await const BlockerBridge().refreshHomeWidgets();
      return;
    }

    final current = DailyStatModel.fromMap(existing.first);
    final updated = DailyStatModel(
      dateKey: dateKey,
      totalFocusMinutes: current.totalFocusMinutes + durationMinutes,
      completedPomodoros: current.completedPomodoros + 1,
      completedTasks: current.completedTasks,
      totalSocialMediaMinutes: current.totalSocialMediaMinutes,
      dailySteps: current.dailySteps,
      isStreakMet: current.isStreakMet,
    );

    await db.update(
      'daily_stats',
      {
        'total_focus_minutes': updated.totalFocusMinutes,
        'completed_pomodoros': updated.completedPomodoros,
        'is_streak_met': config.isStreakMetFor(updated) ? 1 : 0,
      },
      where: 'date_key = ?',
      whereArgs: [dateKey],
    );
    await getStreakSummary();
    await const BlockerBridge().refreshHomeWidgets();
  }

  Future<List<FocusSessionModel>> getRecentFocusSessions({
    int limit = 20,
  }) async {
    final db = await _dbHelper.database;
    final rows = await db.query(
      'focus_sessions',
      orderBy: 'completed_at DESC',
      limit: limit,
    );
    return rows.map(FocusSessionModel.fromMap).toList(growable: false);
  }

  Future<StreakSummary> getStreakSummary() async {
    final db = await _dbHelper.database;
    final rows = await db.query(
      'daily_stats',
      orderBy: 'date_key ASC',
    );

    final statsByDate = <String, DailyStatModel>{};
    for (final row in rows) {
      final stat = DailyStatModel.fromMap(row);
      statsByDate[stat.dateKey] = stat;
    }

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final todayKey = formatDateKey(today);
    final todayStat = statsByDate[todayKey] ?? DailyStatModel.empty(todayKey);

    // Hitung 7 hari terakhir (dari 6 hari lalu sampai hari ini)
    final last7Days = List<DailyStatModel>.generate(7, (index) {
      final day = today.subtract(Duration(days: 6 - index));
      final key = formatDateKey(day);
      return statsByDate[key] ?? DailyStatModel.empty(key);
    });

    // Hitung current streak mundur per hari kalender
    // Jika hari ini belum selesai, mulai cek dari kemarin agar streak belum hilang di pagi hari
    var currentStreak = 0;
    var cursor = todayStat.isStreakMet
        ? today
        : today.subtract(const Duration(days: 1));
    while (true) {
      final key = formatDateKey(cursor);
      final stat = statsByDate[key];
      if (stat != null && stat.isStreakMet) {
        currentStreak++;
        cursor = cursor.subtract(const Duration(days: 1));
      } else {
        break;
      }
    }

    // Hitung longest streak dari seluruh riwayat
    var longestStreak = 0;
    var running = 0;
    DateTime? prevDate;

    for (final stat in statsByDate.values) {
      if (!stat.isStreakMet) continue;
      final parsed = _parseDateKey(stat.dateKey);
      if (parsed == null) continue;

      if (prevDate != null && parsed.difference(prevDate).inDays == 1) {
        running++;
      } else {
        running = 1;
      }
      if (running > longestStreak) {
        longestStreak = running;
      }
      prevDate = parsed;
    }

    final summary = StreakSummary(
      currentStreak: currentStreak,
      longestStreak: longestStreak,
      todayStat: todayStat,
      last7Days: last7Days,
    );
    await syncWidgetSnapshot(summary);
    return summary;
  }

  Future<void> syncWidgetSnapshot(StreakSummary summary) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(widgetStreakKey, summary.currentStreak);
    await prefs.setInt(widgetTodayFocusKey, summary.todayStat.totalFocusMinutes);
    await prefs.setBool(widgetTodayStreakMetKey, summary.todayStat.isStreakMet);
    await prefs.setString(widgetTodayDateKey, summary.todayStat.dateKey);
  }

  static String formatDateKey(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  static DateTime? _parseDateKey(String dateKey) {
    final parts = dateKey.split('-');
    if (parts.length != 3) return null;
    final y = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    final d = int.tryParse(parts[2]);
    if (y == null || m == null || d == null) return null;
    return DateTime(y, m, d);
  }
}
