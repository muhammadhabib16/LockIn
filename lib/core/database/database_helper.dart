import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

class DatabaseHelper {
  DatabaseHelper._();

  static final DatabaseHelper instance = DatabaseHelper._();

  static const String _dbName = 'lockin_productivity.db';
  static const int _dbVersion = 6;

  Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbDir = await getDatabasesPath();
    final dbPath = p.join(dbDir, _dbName);

    return openDatabase(
      dbPath,
      version: _dbVersion,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute('ALTER TABLE notes ADD COLUMN due_at INTEGER');
        }
        if (oldVersion < 3) {
          await db.execute('ALTER TABLE notes ADD COLUMN completed_at INTEGER');
          await db.update(
            'notes',
            {'completed_at': DateTime.now().millisecondsSinceEpoch},
            where: 'is_completed = 1 AND completed_at IS NULL',
          );
        }
        if (oldVersion < 4) {
          await db.execute(
            'ALTER TABLE notes ADD COLUMN reminder_offset_minutes INTEGER',
          );
        }
        if (oldVersion < 5) {
          await db.execute(
            'ALTER TABLE daily_stats ADD COLUMN total_social_media_minutes INTEGER DEFAULT 0',
          );
          await db.execute(
            'ALTER TABLE daily_stats ADD COLUMN daily_steps INTEGER DEFAULT 0',
          );
        }
        if (oldVersion < 6) {
          await db.execute(
            "ALTER TABLE notes ADD COLUMN entry_type TEXT NOT NULL DEFAULT 'task'",
          );
          await db.execute('''
            CREATE TABLE IF NOT EXISTS task_subtasks (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              note_id INTEGER NOT NULL,
              title TEXT NOT NULL,
              is_completed INTEGER DEFAULT 0,
              sort_order INTEGER DEFAULT 0,
              created_at INTEGER NOT NULL,
              FOREIGN KEY (note_id) REFERENCES notes (id) ON DELETE CASCADE
            )
          ''');
        }
      },
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE categories (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            color_hex TEXT
          )
        ''');

        await db.execute('''
          CREATE TABLE notes (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            category_id INTEGER NOT NULL,
            entry_type TEXT NOT NULL DEFAULT 'task',
            title TEXT NOT NULL,
            content TEXT,
            is_completed INTEGER DEFAULT 0,
            is_pinned_to_popup INTEGER DEFAULT 0,
            due_at INTEGER,
            reminder_offset_minutes INTEGER,
            completed_at INTEGER,
            created_at INTEGER NOT NULL,
            FOREIGN KEY (category_id) REFERENCES categories (id) ON DELETE CASCADE
          )
        ''');

        await db.execute('''
          CREATE TABLE task_subtasks (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            note_id INTEGER NOT NULL,
            title TEXT NOT NULL,
            is_completed INTEGER DEFAULT 0,
            sort_order INTEGER DEFAULT 0,
            created_at INTEGER NOT NULL,
            FOREIGN KEY (note_id) REFERENCES notes (id) ON DELETE CASCADE
          )
        ''');

        await db.execute('''
          CREATE TABLE focus_sessions (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            duration_minutes INTEGER NOT NULL,
            label TEXT,
            completed_at INTEGER NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE daily_stats (
            date_key TEXT PRIMARY KEY,
            total_focus_minutes INTEGER DEFAULT 0,
            completed_pomodoros INTEGER DEFAULT 0,
            completed_tasks INTEGER DEFAULT 0,
            total_social_media_minutes INTEGER DEFAULT 0,
            daily_steps INTEGER DEFAULT 0,
            is_streak_met INTEGER DEFAULT 0
          )
        ''');

        // Seed kategori bawaan
        final defaultCategories = [
          {'name': 'Tugas', 'color_hex': '#6C8CFF'},
          {'name': 'Belanja', 'color_hex': '#34D399'},
          {'name': 'Ide Proyek', 'color_hex': '#FBBF24'},
          {'name': 'Penting', 'color_hex': '#F87171'},
        ];
        for (final cat in defaultCategories) {
          await db.insert('categories', cat);
        }
      },
    );
  }
}
