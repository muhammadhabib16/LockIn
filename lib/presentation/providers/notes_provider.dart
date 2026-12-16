import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lockinapp/core/database/database_helper.dart';
import 'package:lockinapp/core/services/notification_service.dart';
import 'package:lockinapp/data/models/category_model.dart';
import 'package:lockinapp/data/models/note_model.dart';
import 'package:lockinapp/data/repositories/notes_repository.dart';
import 'package:lockinapp/presentation/providers/streak_provider.dart';

final databaseHelperProvider = Provider<DatabaseHelper>((ref) {
  return DatabaseHelper.instance;
});

final notesRepositoryProvider = Provider<NotesRepository>((ref) {
  return NotesRepository(ref.read(databaseHelperProvider));
});

class NotesState {
  const NotesState({
    required this.categories,
    required this.notes,
    this.selectedCategoryId,
    this.showCompleted = true,
  });

  final List<CategoryModel> categories;
  final List<NoteModel> notes;
  final int? selectedCategoryId;
  final bool showCompleted;

  List<NoteModel> get visibleNotes {
    return notes.where((note) {
      final matchesCategory =
          selectedCategoryId == null || note.categoryId == selectedCategoryId;
      final matchesCompletion =
          note.isNote || showCompleted || !note.isCompleted;
      return matchesCategory && matchesCompletion;
    }).toList(growable: false);
  }

  List<NoteModel> get visibleTasks =>
      visibleNotes.where((n) => n.isTask).toList(growable: false);

  List<NoteModel> get visibleFreeformNotes =>
      visibleNotes.where((n) => n.isNote).toList(growable: false);

  int get activeCount =>
      notes.where((n) => n.isTask && !n.isCompleted).length;

  int get completedCount =>
      notes.where((n) => n.isTask && n.isCompleted).length;

  int get freeformNotesCount => notes.where((n) => n.isNote).length;

  int get pinnedActiveCount => notes
      .where((n) => n.isTask && !n.isCompleted && n.isPinnedToPopup)
      .length;

  CategoryModel? categoryById(int id) {
    for (final cat in categories) {
      if (cat.id == id) return cat;
    }
    return null;
  }

  NotesState copyWith({
    List<CategoryModel>? categories,
    List<NoteModel>? notes,
    int? selectedCategoryId,
    bool clearSelectedCategory = false,
    bool? showCompleted,
  }) {
    return NotesState(
      categories: categories ?? this.categories,
      notes: notes ?? this.notes,
      selectedCategoryId: clearSelectedCategory
          ? null
          : (selectedCategoryId ?? this.selectedCategoryId),
      showCompleted: showCompleted ?? this.showCompleted,
    );
  }
}

class NotesNotifier extends AsyncNotifier<NotesState> {
  @override
  Future<NotesState> build() async {
    return _loadAll();
  }

  Future<NotesState> _loadAll({
    int? selectedCategoryId,
    bool showCompleted = true,
  }) async {
    final repo = ref.read(notesRepositoryProvider);
    final categories = await repo.getCategories();
    final notes = await repo.getNotes();

    final validSelectedCategory = selectedCategoryId != null &&
            categories.any((c) => c.id == selectedCategoryId)
        ? selectedCategoryId
        : null;

    return NotesState(
      categories: categories,
      notes: notes,
      selectedCategoryId: validSelectedCategory,
      showCompleted: showCompleted,
    );
  }

  Future<void> refresh() async {
    final current = state.value;
    state = await AsyncValue.guard(
      () => _loadAll(
        selectedCategoryId: current?.selectedCategoryId,
        showCompleted: current?.showCompleted ?? true,
      ),
    );
  }

  void selectCategory(int? categoryId) {
    final current = state.value;
    if (current == null) return;
    state = AsyncData(
      current.copyWith(
        selectedCategoryId: categoryId,
        clearSelectedCategory: categoryId == null,
      ),
    );
  }

  void toggleShowCompleted() {
    final current = state.value;
    if (current == null) return;
    state = AsyncData(
      current.copyWith(showCompleted: !current.showCompleted),
    );
  }

  Future<void> addCategory({
    required String name,
    required String colorHex,
  }) async {
    if (name.trim().isEmpty) return;
    final repo = ref.read(notesRepositoryProvider);
    await repo.addCategory(name: name, colorHex: colorHex);
    await refresh();
  }

  Future<void> updateCategory({
    required int id,
    required String name,
    required String colorHex,
  }) async {
    if (name.trim().isEmpty) return;
    final repo = ref.read(notesRepositoryProvider);
    await repo.updateCategory(id: id, name: name, colorHex: colorHex);
    await refresh();
  }

  Future<void> deleteCategory(int categoryId) async {
    final repo = ref.read(notesRepositoryProvider);
    await repo.deleteCategory(categoryId);
    await refresh();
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
    if (title.trim().isEmpty) return 0;
    final repo = ref.read(notesRepositoryProvider);
    final id = await repo.addNote(
      categoryId: categoryId,
      entryType: entryType,
      title: title,
      content: content,
      isPinnedToPopup: isPinnedToPopup,
      dueAt: dueAt,
      reminderOffsetMinutes: reminderOffsetMinutes,
      initialSubtasks: initialSubtasks,
    );
    if (entryType == NoteEntryType.task &&
        dueAt != null &&
        reminderOffsetMinutes != null) {
      await ref.read(notificationServiceProvider).scheduleTaskReminder(
            noteId: id,
            title: title.trim(),
            dueAt: DateTime.fromMillisecondsSinceEpoch(dueAt),
            offsetMinutes: reminderOffsetMinutes,
          );
    }
    await refresh();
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
    if (title.trim().isEmpty) return;
    final repo = ref.read(notesRepositoryProvider);
    await repo.updateNote(
      id: id,
      categoryId: categoryId,
      entryType: entryType,
      title: title,
      content: content,
      isPinnedToPopup: isPinnedToPopup,
      dueAt: dueAt,
      reminderOffsetMinutes: reminderOffsetMinutes,
    );
    final notifications = ref.read(notificationServiceProvider);
    if (entryType == NoteEntryType.task &&
        dueAt != null &&
        reminderOffsetMinutes != null) {
      await notifications.scheduleTaskReminder(
        noteId: id,
        title: title.trim(),
        dueAt: DateTime.fromMillisecondsSinceEpoch(dueAt),
        offsetMinutes: reminderOffsetMinutes,
      );
    } else {
      await notifications.cancelTaskReminder(id);
    }
    await refresh();
  }

  Future<void> deleteNote(int id) async {
    final repo = ref.read(notesRepositoryProvider);
    await repo.deleteNote(id);
    await ref.read(notificationServiceProvider).cancelTaskReminder(id);
    await refresh();
  }

  Future<void> clearCompletedNotes({int? categoryId}) async {
    final repo = ref.read(notesRepositoryProvider);
    await repo.clearCompletedNotes(categoryId: categoryId);
    await refresh();
  }

  Future<void> toggleNoteCompleted(NoteModel note) async {
    if (!note.isTask) return;
    final repo = ref.read(notesRepositoryProvider);
    final nextCompleted = !note.isCompleted;
    await repo.setNoteCompleted(
      id: note.id,
      isCompleted: nextCompleted,
    );
    final notifications = ref.read(notificationServiceProvider);
    if (nextCompleted) {
      await notifications.cancelTaskReminder(note.id);
    } else if (note.dueAt != null && note.reminderOffsetMinutes != null) {
      await notifications.scheduleTaskReminder(
        noteId: note.id,
        title: note.title,
        dueAt: DateTime.fromMillisecondsSinceEpoch(note.dueAt!),
        offsetMinutes: note.reminderOffsetMinutes!,
      );
    }
    await refresh();
    ref.invalidate(streakProvider);
  }

  Future<void> toggleNotePinned(NoteModel note) async {
    final repo = ref.read(notesRepositoryProvider);
    await repo.setNotePinned(
      id: note.id,
      isPinnedToPopup: !note.isPinnedToPopup,
    );
    await refresh();
  }

  Future<void> addSubtask({
    required int noteId,
    required String title,
  }) async {
    if (title.trim().isEmpty) return;
    final repo = ref.read(notesRepositoryProvider);
    await repo.addSubtask(noteId: noteId, title: title);
    await refresh();
    ref.invalidate(streakProvider);
  }

  Future<void> updateSubtaskTitle({
    required int subtaskId,
    required String title,
  }) async {
    if (title.trim().isEmpty) return;
    final repo = ref.read(notesRepositoryProvider);
    await repo.updateSubtaskTitle(subtaskId: subtaskId, title: title);
    await refresh();
  }

  Future<void> toggleSubtaskCompleted({
    required NoteModel parentTask,
    required SubtaskModel subtask,
  }) async {
    final repo = ref.read(notesRepositoryProvider);
    final parentTransition = await repo.toggleSubtaskCompleted(
      noteId: parentTask.id,
      subtaskId: subtask.id,
      isCompleted: !subtask.isCompleted,
    );
    if (parentTransition != null) {
      final notifications = ref.read(notificationServiceProvider);
      if (parentTransition) {
        await notifications.cancelTaskReminder(parentTask.id);
      } else if (parentTask.dueAt != null &&
          parentTask.reminderOffsetMinutes != null) {
        await notifications.scheduleTaskReminder(
          noteId: parentTask.id,
          title: parentTask.title,
          dueAt: DateTime.fromMillisecondsSinceEpoch(parentTask.dueAt!),
          offsetMinutes: parentTask.reminderOffsetMinutes!,
        );
      }
      ref.invalidate(streakProvider);
    }
    await refresh();
  }

  Future<void> deleteSubtask({
    required int noteId,
    required int subtaskId,
  }) async {
    final repo = ref.read(notesRepositoryProvider);
    await repo.deleteSubtask(noteId: noteId, subtaskId: subtaskId);
    await refresh();
  }
}

final notesProvider = AsyncNotifierProvider<NotesNotifier, NotesState>(
  NotesNotifier.new,
);
