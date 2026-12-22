import 'dart:convert';

import 'package:lockinapp/core/database/database_helper.dart';
import 'package:lockinapp/core/native/blocker_bridge.dart';
import 'package:lockinapp/data/models/category_model.dart';
import 'package:lockinapp/data/models/daily_stat_model.dart';
import 'package:lockinapp/data/models/note_model.dart';
import 'package:lockinapp/data/repositories/streak_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

class NotesRepository {
  NotesRepository(this._dbHelper);

  static const String pinnedTasksPrefsKey = 'pinned_tasks_json';

  final DatabaseHelper _dbHelper;

  Future<List<CategoryModel>> getCategories() async {
    final db = await _dbHelper.database;
    final rows = await db.query('categories', orderBy: 'id ASC');
    return rows.map(CategoryModel.fromMap).toList(growable: false);
  }

  Future<int> addCategory({
    required String name,
    required String colorHex,
  }) async {
    final db = await _dbHelper.database;
    return db.insert('categories', {
      'name': name.trim(),
      'color_hex': colorHex,
    });
  }

  Future<void> updateCategory({
    required int id,
    required String name,
    required String colorHex,
  }) async {
    final db = await _dbHelper.database;
    await db.update(
      'categories',
      {
        'name': name.trim(),
        'color_hex': colorHex,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> deleteCategory(int categoryId) async {
    final db = await _dbHelper.database;
    await db.delete('categories', where: 'id = ?', whereArgs: [categoryId]);
    await syncPinnedTasksToPrefs();
  }

  Future<int> purgeExpiredCompletedNotes() async {
    final db = await _dbHelper.database;
    final cutoffMs = DateTime.now()
        .subtract(NoteModel.completedRetentionDuration)
        .millisecondsSinceEpoch;
    final deleted = await db.delete(
      'notes',
      where:
          "entry_type = 'task' AND is_completed = 1 AND completed_at IS NOT NULL AND completed_at <= ?",
      whereArgs: [cutoffMs],
    );
    if (deleted > 0) {
      await syncPinnedTasksToPrefs();
    }
    return deleted;
  }

  Future<List<NoteModel>> getNotes({int? categoryId}) async {
    await purgeExpiredCompletedNotes();
    final db = await _dbHelper.database;
    final rows = await db.query(
      'notes',
      where: categoryId != null ? 'category_id = ?' : null,
      whereArgs: categoryId != null ? [categoryId] : null,
      orderBy:
          'is_completed ASC, is_pinned_to_popup DESC, CASE WHEN due_at IS NULL THEN 1 ELSE 0 END ASC, due_at ASC, completed_at DESC, created_at DESC',
    );

    final subtaskRows = await db.query(
      'task_subtasks',
      orderBy: 'sort_order ASC, id ASC',
    );
    final subtasksByNoteId = <int, List<SubtaskModel>>{};
    for (final sRow in subtaskRows) {
      final subtask = SubtaskModel.fromMap(sRow);
      (subtasksByNoteId[subtask.noteId] ??= <SubtaskModel>[]).add(subtask);
    }

    return rows.map((row) {
      final id = row['id'] as int;
      return NoteModel.fromMap(
        row,
        subtasks: subtasksByNoteId[id] ?? const [],
      );
    }).toList(growable: false);
  }

  Future<int> addNote({
    required int categoryId,
    required String title,
    NoteEntryType entryType = NoteEntryType.task,
    String content = '',
    bool isPinnedToPopup = false,
    int? dueAt,
    int? reminderOffsetMinutes,
    List<String> initialSubtasks = const [],
  }) async {
    final db = await _dbHelper.database;
    final isTask = entryType == NoteEntryType.task;
    final nowMs = DateTime.now().millisecondsSinceEpoch;

    final id = await db.insert('notes', {
      'category_id': categoryId,
      'entry_type': entryType.dbValue,
      'title': title.trim(),
      'content': content.trim(),
      'is_completed': 0,
      'is_pinned_to_popup': isPinnedToPopup ? 1 : 0,
      'due_at': isTask ? dueAt : null,
      'reminder_offset_minutes':
          (isTask && dueAt != null) ? reminderOffsetMinutes : null,
      'created_at': nowMs,
    });

    if (isTask && initialSubtasks.isNotEmpty) {
      var order = 0;
      for (final raw in initialSubtasks) {
        final clean = raw.trim();
        if (clean.isEmpty) continue;
        await db.insert('task_subtasks', {
          'note_id': id,
          'title': clean,
          'is_completed': 0,
          'sort_order': order++,
          'created_at': nowMs,
        });
      }
    }

    await syncPinnedTasksToPrefs();
    return id;
  }

  Future<void> updateNote({
    required int id,
    required int categoryId,
    required String title,
    required String content,
    required bool isPinnedToPopup,
    NoteEntryType entryType = NoteEntryType.task,
    int? dueAt,
    int? reminderOffsetMinutes,
  }) async {
    final db = await _dbHelper.database;
    final isTask = entryType == NoteEntryType.task;
    final payload = <String, Object?>{
      'category_id': categoryId,
      'entry_type': entryType.dbValue,
      'title': title.trim(),
      'content': content.trim(),
      'is_pinned_to_popup': isPinnedToPopup ? 1 : 0,
      'due_at': isTask ? dueAt : null,
      'reminder_offset_minutes':
          (isTask && dueAt != null) ? reminderOffsetMinutes : null,
    };
    if (!isTask) {
      payload['is_completed'] = 0;
      payload['completed_at'] = null;
    }

    await db.update(
      'notes',
      payload,
      where: 'id = ?',
      whereArgs: [id],
    );
    if (!isTask) {
      await db.delete('task_subtasks', where: 'note_id = ?', whereArgs: [id]);
    }
    await syncPinnedTasksToPrefs();
  }

  Future<void> deleteNote(int id) async {
    final db = await _dbHelper.database;
    await db.delete('notes', where: 'id = ?', whereArgs: [id]);
    await syncPinnedTasksToPrefs();
  }

  Future<void> clearCompletedNotes({int? categoryId}) async {
    final db = await _dbHelper.database;
    if (categoryId != null) {
      await db.delete(
        'notes',
        where: "entry_type = 'task' AND is_completed = 1 AND category_id = ?",
        whereArgs: [categoryId],
      );
    } else {
      await db.delete(
        'notes',
        where: "entry_type = 'task' AND is_completed = 1",
      );
    }
    await syncPinnedTasksToPrefs();
  }

  Future<void> setNoteCompleted({
    required int id,
    required bool isCompleted,
    bool cascadeSubtasks = true,
  }) async {
    final db = await _dbHelper.database;
    await db.update(
      'notes',
      {
        'is_completed': isCompleted ? 1 : 0,
        'completed_at':
            isCompleted ? DateTime.now().millisecondsSinceEpoch : null,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
    if (cascadeSubtasks && isCompleted) {
      await db.update(
        'task_subtasks',
        {'is_completed': 1},
        where: 'note_id = ?',
        whereArgs: [id],
      );
    }
    await _recordTaskCompletionDelta(isCompleted ? 1 : -1);
    await syncPinnedTasksToPrefs();
  }

  Future<void> setNotePinned({
    required int id,
    required bool isPinnedToPopup,
  }) async {
    final db = await _dbHelper.database;
    await db.update(
      'notes',
      {'is_pinned_to_popup': isPinnedToPopup ? 1 : 0},
      where: 'id = ?',
      whereArgs: [id],
    );
    await syncPinnedTasksToPrefs();
  }

  Future<int> addSubtask({
    required int noteId,
    required String title,
  }) async {
    final clean = title.trim();
    if (clean.isEmpty) return 0;
    final db = await _dbHelper.database;

    final maxRows = await db.rawQuery(
      'SELECT COALESCE(MAX(sort_order), -1) + 1 AS next_order FROM task_subtasks WHERE note_id = ?',
      [noteId],
    );
    final nextOrder = (maxRows.first['next_order'] as int?) ?? 0;

    final id = await db.insert('task_subtasks', {
      'note_id': noteId,
      'title': clean,
      'is_completed': 0,
      'sort_order': nextOrder,
      'created_at': DateTime.now().millisecondsSinceEpoch,
    });

    // Jika tugas induk sebelumnya selesai, subtask aktif baru mengembalikannya ke aktif
    final parentRows = await db.query(
      'notes',
      columns: ['is_completed'],
      where: 'id = ?',
      whereArgs: [noteId],
      limit: 1,
    );
    if (parentRows.isNotEmpty &&
        ((parentRows.first['is_completed'] as int?) ?? 0) == 1) {
      await setNoteCompleted(
        id: noteId,
        isCompleted: false,
        cascadeSubtasks: false,
      );
    } else {
      await syncPinnedTasksToPrefs();
    }
    return id;
  }

  Future<void> updateSubtaskTitle({
    required int subtaskId,
    required String title,
  }) async {
    final clean = title.trim();
    if (clean.isEmpty) return;
    final db = await _dbHelper.database;
    await db.update(
      'task_subtasks',
      {'title': clean},
      where: 'id = ?',
      whereArgs: [subtaskId],
    );
  }

  /// Mengembalikan `true` jika tugas induk otomatis menjadi selesai,
  /// `false` jika tugas induk otomatis kembali aktif, atau `null` jika tetap.
  Future<bool?> toggleSubtaskCompleted({
    required int noteId,
    required int subtaskId,
    required bool isCompleted,
  }) async {
    final db = await _dbHelper.database;
    await db.update(
      'task_subtasks',
      {'is_completed': isCompleted ? 1 : 0},
      where: 'id = ?',
      whereArgs: [subtaskId],
    );

    final subRows = await db.query(
      'task_subtasks',
      columns: ['is_completed'],
      where: 'note_id = ?',
      whereArgs: [noteId],
    );
    final parentRows = await db.query(
      'notes',
      columns: ['is_completed'],
      where: 'id = ?',
      whereArgs: [noteId],
      limit: 1,
    );

    if (subRows.isEmpty || parentRows.isEmpty) {
      await syncPinnedTasksToPrefs();
      return null;
    }

    final allDone =
        subRows.every((r) => ((r['is_completed'] as int?) ?? 0) == 1);
    final parentDone =
        ((parentRows.first['is_completed'] as int?) ?? 0) == 1;

    if (allDone && !parentDone) {
      await setNoteCompleted(
        id: noteId,
        isCompleted: true,
        cascadeSubtasks: false,
      );
      return true;
    }
    if (!allDone && parentDone) {
      await setNoteCompleted(
        id: noteId,
        isCompleted: false,
        cascadeSubtasks: false,
      );
      return false;
    }

    await syncPinnedTasksToPrefs();
    return null;
  }

  Future<void> deleteSubtask({
    required int noteId,
    required int subtaskId,
  }) async {
    final db = await _dbHelper.database;
    await db.delete(
      'task_subtasks',
      where: 'id = ? AND note_id = ?',
      whereArgs: [subtaskId, noteId],
    );
    await syncPinnedTasksToPrefs();
  }

  /// Menyinkronkan maksimal 3 tugas aktif (`entry_type = 'task'`) yang di-pin ke SharedPreferences
  /// agar OverlayManager.kt dapat langsung membacanya tanpa membuka SQLite.
  Future<void> syncPinnedTasksToPrefs() async {
    final db = await _dbHelper.database;
    final rows = await db.query(
      'notes',
      columns: ['id', 'title', 'due_at'],
      where:
          "entry_type = 'task' AND is_pinned_to_popup = 1 AND is_completed = 0",
      orderBy:
          'CASE WHEN due_at IS NULL THEN 1 ELSE 0 END ASC, due_at ASC, created_at DESC',
      limit: 3,
    );

    final titles = <String>[];
    for (final row in rows) {
      final id = row['id'] as int?;
      final title = (row['title'] as String?) ?? '';
      if (title.isEmpty) continue;

      var progressSuffix = '';
      if (id != null) {
        final subRows = await db.query(
          'task_subtasks',
          columns: ['is_completed'],
          where: 'note_id = ?',
          whereArgs: [id],
        );
        if (subRows.isNotEmpty) {
          final done = subRows
              .where((r) => ((r['is_completed'] as int?) ?? 0) == 1)
              .length;
          progressSuffix = ' [$done/${subRows.length}]';
        }
      }

      final dueAt = row['due_at'] as int?;
      if (dueAt == null) {
        titles.add('$title$progressSuffix');
      } else {
        final dueLabel = NoteModel.formatDeadline(
          DateTime.fromMillisecondsSinceEpoch(dueAt),
        );
        titles.add(
          dueLabel != null
              ? '$title$progressSuffix ($dueLabel)'
              : '$title$progressSuffix',
        );
      }
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(pinnedTasksPrefsKey, jsonEncode(titles));
    await const BlockerBridge().refreshHomeWidgets();
  }

  Future<void> _recordTaskCompletionDelta(int delta) async {
    final db = await _dbHelper.database;
    final dateKey = _todayDateKey();
    final existing = await db.query(
      'daily_stats',
      where: 'date_key = ?',
      whereArgs: [dateKey],
      limit: 1,
    );

    final streakRepo = StreakRepository(_dbHelper);
    final goalsConfig = await streakRepo.loadGoalsConfig();

    if (existing.isEmpty) {
      final completedTasks = delta > 0 ? delta : 0;
      final stat = DailyStatModel(
        dateKey: dateKey,
        totalFocusMinutes: 0,
        completedPomodoros: 0,
        completedTasks: completedTasks,
        isStreakMet: false,
      );
      await db.insert('daily_stats', {
        'date_key': dateKey,
        'total_focus_minutes': 0,
        'completed_pomodoros': 0,
        'completed_tasks': completedTasks,
        'total_social_media_minutes': 0,
        'daily_steps': 0,
        'is_streak_met': goalsConfig.isStreakMetFor(stat) ? 1 : 0,
      });
      return;
    }

    final current = DailyStatModel.fromMap(existing.first);
    final nextTasks = (current.completedTasks + delta).clamp(0, 999999);
    final updated = DailyStatModel(
      dateKey: dateKey,
      totalFocusMinutes: current.totalFocusMinutes,
      completedPomodoros: current.completedPomodoros,
      completedTasks: nextTasks,
      totalSocialMediaMinutes: current.totalSocialMediaMinutes,
      dailySteps: current.dailySteps,
      isStreakMet: current.isStreakMet,
    );

    await db.update(
      'daily_stats',
      {
        'completed_tasks': nextTasks,
        'is_streak_met': goalsConfig.isStreakMetFor(updated) ? 1 : 0,
      },
      where: 'date_key = ?',
      whereArgs: [dateKey],
    );
  }

  String _todayDateKey() {
    final now = DateTime.now();
    final y = now.year.toString().padLeft(4, '0');
    final m = now.month.toString().padLeft(2, '0');
    final d = now.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }
}
