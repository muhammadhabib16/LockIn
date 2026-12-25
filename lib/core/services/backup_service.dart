import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lockinapp/core/database/database_helper.dart';
import 'package:lockinapp/data/repositories/notes_repository.dart';
import 'package:lockinapp/data/repositories/streak_repository.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class BackupSummary {
  const BackupSummary({
    required this.notesCount,
    required this.sessionsCount,
    required this.currentStreak,
    required this.blockerRulesCount,
    required this.lastBackupAtMs,
    required this.savedFiles,
  });

  final int notesCount;
  final int sessionsCount;
  final int currentStreak;
  final int blockerRulesCount;
  final int? lastBackupAtMs;
  final List<File> savedFiles;
}

class BackupService {
  BackupService(this._dbHelper);

  static const String _lastBackupKey = 'last_backup_at_ms';
  static const List<String> _prefKeysToBackup = [
    'is_blocker_active',
    'blocked_packages_json',
    'usage_limit_minutes',
    'usage_limit_mode',
    'cooldown_duration_minutes',
    'sync_block_across_apps',
    'custom_popup_title',
    'custom_popup_message',
    'show_pinned_tasks_on_popup',
    'schedules_json',
    'lockin_reminders_settings_json',
    'pomodoro_keep_screen_on',
    'streak_goals_config_json',
    'app_theme_mode',
    'app_theme_style',
    'app_accent_preset',
  ];

  final DatabaseHelper _dbHelper;

  Future<Directory> _backupsDir() async {
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(docs.path, 'backups'));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  Future<BackupSummary> getSummary() async {
    final db = await _dbHelper.database;
    final notesRows = await db.rawQuery('SELECT COUNT(*) as c FROM notes');
    final sessionsRows =
        await db.rawQuery('SELECT COUNT(*) as c FROM focus_sessions');
    final notesCount = (notesRows.first['c'] as int?) ?? 0;
    final sessionsCount = (sessionsRows.first['c'] as int?) ?? 0;

    final streakSummary = await StreakRepository(_dbHelper).getStreakSummary();
    final prefs = await SharedPreferences.getInstance();

    var rulesCount = 0;
    final blockedRaw = prefs.getString('blocked_packages_json');
    if (blockedRaw != null && blockedRaw.isNotEmpty) {
      try {
        final list = jsonDecode(blockedRaw);
        if (list is List) rulesCount += list.length;
      } catch (_) {}
    }
    final schedRaw = prefs.getString('schedules_json');
    if (schedRaw != null && schedRaw.isNotEmpty) {
      try {
        final list = jsonDecode(schedRaw);
        if (list is List) rulesCount += list.length;
      } catch (_) {}
    }

    final dir = await _backupsDir();
    final files = dir
        .listSync()
        .whereType<File>()
        .where((f) => f.path.endsWith('.json'))
        .toList()
      ..sort((a, b) => b.path.compareTo(a.path));

    return BackupSummary(
      notesCount: notesCount,
      sessionsCount: sessionsCount,
      currentStreak: streakSummary.currentStreak,
      blockerRulesCount: rulesCount,
      lastBackupAtMs: prefs.getInt(_lastBackupKey),
      savedFiles: files,
    );
  }

  Future<({File file, String jsonContent})> exportBackup() async {
    final db = await _dbHelper.database;
    final categories = await db.query('categories');
    final notes = await db.query('notes');
    final taskSubtasks = await db.query('task_subtasks');
    final focusSessions = await db.query('focus_sessions');
    final dailyStats = await db.query('daily_stats');

    final prefs = await SharedPreferences.getInstance();
    final prefMap = <String, Object?>{};
    for (final key in _prefKeysToBackup) {
      final val = prefs.get(key);
      if (val != null) prefMap[key] = val;
    }

    final now = DateTime.now();
    final payload = <String, Object?>{
      'lockin_backup_version': 1,
      'exported_at_ms': now.millisecondsSinceEpoch,
      'tables': {
        'categories': categories,
        'notes': notes,
        'task_subtasks': taskSubtasks,
        'focus_sessions': focusSessions,
        'daily_stats': dailyStats,
      },
      'prefs': prefMap,
    };

    final jsonStr = const JsonEncoder.withIndent('  ').convert(payload);
    final stamp =
        '${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}_${now.hour.toString().padLeft(2, '0')}${now.minute.toString().padLeft(2, '0')}${now.second.toString().padLeft(2, '0')}';
    final fileName = 'lockin_backup_$stamp.json';

    final dir = await _backupsDir();
    final file = File(p.join(dir.path, fileName));
    await file.writeAsString(jsonStr);

    // Opsional: simpan salinan ke folder Download jika sistem mengizinkan
    try {
      final dlDir = Directory('/storage/emulated/0/Download');
      if (await dlDir.exists()) {
        await File(p.join(dlDir.path, fileName)).writeAsString(jsonStr);
      }
    } catch (_) {}

    await prefs.setInt(_lastBackupKey, now.millisecondsSinceEpoch);
    return (file: file, jsonContent: jsonStr);
  }

  Future<void> restoreFromJson(String jsonStr) async {
    final decoded = jsonDecode(jsonStr);
    if (decoded is! Map<String, dynamic> ||
        decoded['lockin_backup_version'] == null ||
        decoded['tables'] is! Map<String, dynamic>) {
      throw const FormatException('Invalid LockIn backup file format.');
    }

    final tables = decoded['tables'] as Map<String, dynamic>;
    final db = await _dbHelper.database;

    await db.transaction((txn) async {
      await txn.delete('task_subtasks');
      await txn.delete('notes');
      await txn.delete('categories');
      await txn.delete('focus_sessions');
      await txn.delete('daily_stats');

      for (final row in (tables['categories'] as List? ?? const [])) {
        if (row is Map<String, dynamic>) {
          await txn.insert('categories', row);
        }
      }
      for (final row in (tables['notes'] as List? ?? const [])) {
        if (row is Map<String, dynamic>) {
          await txn.insert('notes', row);
        }
      }
      for (final row in (tables['task_subtasks'] as List? ?? const [])) {
        if (row is Map<String, dynamic>) {
          await txn.insert('task_subtasks', row);
        }
      }
      for (final row in (tables['focus_sessions'] as List? ?? const [])) {
        if (row is Map<String, dynamic>) {
          await txn.insert('focus_sessions', row);
        }
      }
      for (final row in (tables['daily_stats'] as List? ?? const [])) {
        if (row is Map<String, dynamic>) {
          await txn.insert('daily_stats', row);
        }
      }
    });

    final prefs = await SharedPreferences.getInstance();
    final prefMap = decoded['prefs'];
    if (prefMap is Map<String, dynamic>) {
      for (final entry in prefMap.entries) {
        final v = entry.value;
        if (v is bool) {
          await prefs.setBool(entry.key, v);
        } else if (v is int) {
          await prefs.setInt(entry.key, v);
        } else if (v is double) {
          await prefs.setDouble(entry.key, v);
        } else if (v is String) {
          await prefs.setString(entry.key, v);
        }
      }
    }

    await NotesRepository(_dbHelper).syncPinnedTasksToPrefs();
  }
}

final backupServiceProvider = Provider<BackupService>((ref) {
  return BackupService(DatabaseHelper.instance);
});
