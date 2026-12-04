import 'package:lockinapp/core/database/database_helper.dart';
import 'package:lockinapp/data/models/daily_stat_model.dart';
import 'package:lockinapp/data/models/focus_session_model.dart';

class StreakRepository {
  StreakRepository(this._dbHelper);

  final DatabaseHelper _dbHelper;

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

    if (existing.isEmpty) {
      await db.insert('daily_stats', {
        'date_key': dateKey,
        'total_focus_minutes': durationMinutes,
        'completed_pomodoros': 1,
        'completed_tasks': 0,
        'is_streak_met': 1,
      });
      return;
    }

    final row = existing.first;
    final currentMinutes = (row['total_focus_minutes'] as int?) ?? 0;
    final currentPomodoros = (row['completed_pomodoros'] as int?) ?? 0;

    await db.update(
      'daily_stats',
      {
        'total_focus_minutes': currentMinutes + durationMinutes,
        'completed_pomodoros': currentPomodoros + 1,
        'is_streak_met': 1,
      },
      where: 'date_key = ?',
      whereArgs: [dateKey],
    );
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

    return StreakSummary(
      currentStreak: currentStreak,
      longestStreak: longestStreak,
      todayStat: todayStat,
      last7Days: last7Days,
    );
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
