import 'package:flutter_test/flutter_test.dart';
import 'package:lockinapp/data/models/note_model.dart';

void main() {
  group('NoteEntryType', () {
    test('fromDb and dbValue handle valid and fallback inputs', () {
      expect(NoteEntryType.fromDb('note'), NoteEntryType.note);
      expect(NoteEntryType.fromDb('task'), NoteEntryType.task);
      expect(NoteEntryType.fromDb(null), NoteEntryType.task);
      expect(NoteEntryType.fromDb('unknown'), NoteEntryType.task);
      expect(NoteEntryType.note.dbValue, 'note');
      expect(NoteEntryType.task.dbValue, 'task');
    });
  });

  group('SubtaskModel', () {
    test('fromMap and copyWith preserve and update fields', () {
      final sub = SubtaskModel.fromMap({
        'id': 10,
        'note_id': 2,
        'title': 'Setup DB',
        'is_completed': 1,
        'sort_order': 3,
        'created_at': 123456,
      });
      expect(sub.id, 10);
      expect(sub.noteId, 2);
      expect(sub.title, 'Setup DB');
      expect(sub.isCompleted, isTrue);
      expect(sub.sortOrder, 3);
      expect(sub.createdAt, 123456);

      final updated = sub.copyWith(title: 'Setup SQLite', isCompleted: false);
      expect(updated.title, 'Setup SQLite');
      expect(updated.isCompleted, isFalse);
      expect(updated.id, 10);
    });
  });

  group('NoteModel', () {
    SubtaskModel sub(int id, bool done) => SubtaskModel(
          id: id,
          noteId: 1,
          title: 'Sub $id',
          isCompleted: done,
          createdAt: 0,
        );

    test('distinguishes tasks and freeform notes', () {
      const task = NoteModel(
        id: 1,
        categoryId: 1,
        entryType: NoteEntryType.task,
        title: 'Task',
        content: '',
        isCompleted: false,
        isPinnedToPopup: false,
        createdAt: 0,
      );
      const note = NoteModel(
        id: 2,
        categoryId: 1,
        entryType: NoteEntryType.note,
        title: 'Note',
        content: 'Body',
        isCompleted: false,
        isPinnedToPopup: false,
        createdAt: 0,
      );

      expect(task.isTask, isTrue);
      expect(task.isNote, isFalse);
      expect(note.isTask, isFalse);
      expect(note.isNote, isTrue);
    });

    test('computes subtask counts and partial state accurately', () {
      final zeroDone = NoteModel(
        id: 1,
        categoryId: 1,
        title: 'T',
        content: '',
        isCompleted: false,
        isPinnedToPopup: false,
        createdAt: 0,
        subtasks: [sub(1, false), sub(2, false), sub(3, false)],
      );
      final oneDone = zeroDone.copyWith(
        subtasks: [sub(1, true), sub(2, false), sub(3, false)],
      );
      final allDone = zeroDone.copyWith(
        subtasks: [sub(1, true), sub(2, true), sub(3, true)],
      );
      final parentCompleted = oneDone.copyWith(isCompleted: true);

      expect(zeroDone.completedSubtasksCount, 0);
      expect(zeroDone.hasPartialSubtasks, isFalse);

      expect(oneDone.completedSubtasksCount, 1);
      expect(oneDone.hasPartialSubtasks, isTrue);

      expect(allDone.completedSubtasksCount, 3);
      expect(allDone.hasPartialSubtasks, isFalse);

      expect(parentCompleted.hasPartialSubtasks, isFalse);
    });

    test('deadline, overdue, and reminder helpers apply to tasks only', () {
      final pastDue = DateTime.now().subtract(const Duration(hours: 2));
      final task = NoteModel(
        id: 1,
        categoryId: 1,
        entryType: NoteEntryType.task,
        title: 'Submit',
        content: '',
        isCompleted: false,
        isPinnedToPopup: false,
        dueAt: pastDue.millisecondsSinceEpoch,
        reminderOffsetMinutes: 15,
        createdAt: 0,
      );
      final freeNote = NoteModel(
        id: 2,
        categoryId: 1,
        entryType: NoteEntryType.note,
        title: 'Idea',
        content: '',
        isCompleted: false,
        isPinnedToPopup: false,
        dueAt: pastDue.millisecondsSinceEpoch,
        reminderOffsetMinutes: 15,
        createdAt: 0,
      );

      expect(task.isOverdue, isTrue);
      expect(task.formattedDue, startsWith('Overdue •'));
      expect(task.reminderLabel, '15m before');
      expect(NoteModel.formatReminderOffset(0), 'At time');
      expect(NoteModel.formatReminderOffset(60), '1h before');
      expect(NoteModel.formatReminderOffset(1440), '1 day before');
      expect(NoteModel.formatReminderOffset(null), isNull);

      expect(freeNote.isOverdue, isFalse);
      expect(freeNote.formattedDue, isNull);
      expect(freeNote.reminderLabel, isNull);
    });

    test('3-day auto-expiry applies only to completed tasks', () {
      final completed12hAgo = DateTime.now().subtract(const Duration(hours: 12));
      final completedTask = NoteModel(
        id: 1,
        categoryId: 1,
        entryType: NoteEntryType.task,
        title: 'Done',
        content: '',
        isCompleted: true,
        isPinnedToPopup: false,
        completedAt: completed12hAgo.millisecondsSinceEpoch,
        createdAt: 0,
      );
      final activeTask = completedTask.copyWith(isCompleted: false);
      final freeNote = completedTask.copyWith(entryType: NoteEntryType.note);

      expect(completedTask.remainingBeforeExpiry, isNotNull);
      expect(completedTask.expiryLabel, 'Expires in 3d');

      final completed66hAgo = completedTask.copyWith(
        completedAt: DateTime.now()
            .subtract(const Duration(hours: 66))
            .millisecondsSinceEpoch,
      );
      expect(completed66hAgo.expiryLabel, startsWith('Expires in '));

      expect(activeTask.remainingBeforeExpiry, isNull);
      expect(activeTask.expiryLabel, isNull);
      expect(freeNote.remainingBeforeExpiry, isNull);
      expect(freeNote.expiryLabel, isNull);
    });

    test('formattedTimestamp formats today, yesterday, same year, and other year', () {
      final now = DateTime.now();
      final todayTime = DateTime(now.year, now.month, now.day, 9, 4);
      final yesterdayTime = DateTime(now.year, now.month, now.day - 1, 18, 30);
      final otherYear = DateTime(now.year - 1, 3, 12, 10, 0);

      NoteModel makeWithCreated(DateTime dt) => NoteModel(
            id: 1,
            categoryId: 1,
            entryType: NoteEntryType.note,
            title: 'Note',
            content: '',
            isCompleted: false,
            isPinnedToPopup: false,
            createdAt: dt.millisecondsSinceEpoch,
          );

      expect(makeWithCreated(todayTime).formattedTimestamp, 'Today, 09:04');
      expect(
        makeWithCreated(yesterdayTime).formattedTimestamp,
        'Yesterday, 18:30',
      );
      expect(
        makeWithCreated(otherYear).formattedTimestamp,
        'Mar 12, ${now.year - 1}',
      );

      final sameYearOtherMonth = now.month == 1
          ? DateTime(now.year, 2, 14, 10, 0)
          : DateTime(now.year, 1, 14, 10, 0);
      final diffDays = DateTime(now.year, now.month, now.day)
          .difference(
            DateTime(
              sameYearOtherMonth.year,
              sameYearOtherMonth.month,
              sameYearOtherMonth.day,
            ),
          )
          .inDays;
      if (diffDays.abs() >= 2) {
        final expectedMonth = now.month == 1 ? 'Feb' : 'Jan';
        expect(
          makeWithCreated(sameYearOtherMonth).formattedTimestamp,
          '$expectedMonth 14',
        );
      }
    });
  });
}
