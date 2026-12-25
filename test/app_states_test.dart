import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lockinapp/data/models/category_model.dart';
import 'package:lockinapp/data/models/note_model.dart';
import 'package:lockinapp/presentation/providers/notes_provider.dart';
import 'package:lockinapp/presentation/providers/pomodoro_provider.dart';

void main() {
  group('PomodoroPhase & PomodoroState', () {
    test('fromStorage resolves valid values and falls back to focus', () {
      expect(PomodoroPhase.fromStorage('focus'), PomodoroPhase.focus);
      expect(PomodoroPhase.fromStorage('shortBreak'), PomodoroPhase.shortBreak);
      expect(PomodoroPhase.fromStorage('longBreak'), PomodoroPhase.longBreak);
      expect(PomodoroPhase.fromStorage('invalid'), PomodoroPhase.focus);
      expect(PomodoroPhase.fromStorage(null), PomodoroPhase.focus);
    });

    test('computes totalPhaseSeconds, progress, formattedRemaining, and strict block', () {
      const focusState = PomodoroState(
        phase: PomodoroPhase.focus,
        isRunning: true,
        focusMinutes: 30,
        shortBreakMinutes: 5,
        longBreakMinutes: 15,
        remainingSeconds: 15 * 60,
      );
      expect(focusState.totalPhaseSeconds, 1800);
      expect(focusState.progress, closeTo(0.5, 0.0001));
      expect(focusState.formattedRemaining, '15:00');
      expect(focusState.isStrictBlockActive, isTrue);

      const breakState = PomodoroState(
        phase: PomodoroPhase.shortBreak,
        isRunning: false,
        shortBreakMinutes: 5,
        remainingSeconds: 65,
      );
      expect(breakState.totalPhaseSeconds, 300);
      expect(breakState.formattedRemaining, '01:05');
      expect(breakState.isStrictBlockActive, isFalse);

      const longBreak = PomodoroState(
        phase: PomodoroPhase.longBreak,
        longBreakMinutes: 20,
        remainingSeconds: 20 * 60,
      );
      expect(longBreak.totalPhaseSeconds, 1200);
      expect(longBreak.progress, 0.0);

      const clampedState = PomodoroState(
        phase: PomodoroPhase.focus,
        focusMinutes: 1,
        remainingSeconds: -10,
      );
      expect(clampedState.progress, 1.0);
      expect(clampedState.formattedRemaining, '00:00');
      expect(clampedState.ambienceVolume, 0.65);
      expect(clampedState.copyWith(ambienceVolume: 0.4).ambienceVolume, 0.4);
      expect(clampedState.keepScreenOn, isTrue);
      expect(clampedState.copyWith(keepScreenOn: false).keepScreenOn, isFalse);
    });
  });

  group('NotesState', () {
    const catWork = CategoryModel(id: 1, name: 'Tugas', colorHex: '#5C749E');
    const catIdea = CategoryModel(id: 2, name: 'Ide', colorHex: '#C49668');

    const activePinnedTask = NoteModel(
      id: 1,
      categoryId: 1,
      entryType: NoteEntryType.task,
      title: 'Active Pinned',
      content: '',
      isCompleted: false,
      isPinnedToPopup: true,
      createdAt: 1,
    );
    const completedPinnedTask = NoteModel(
      id: 2,
      categoryId: 1,
      entryType: NoteEntryType.task,
      title: 'Completed Pinned',
      content: '',
      isCompleted: true,
      isPinnedToPopup: true,
      createdAt: 2,
    );
    const pinnedNote = NoteModel(
      id: 3,
      categoryId: 2,
      entryType: NoteEntryType.note,
      title: 'Pinned Free Note',
      content: 'Idea',
      isCompleted: false,
      isPinnedToPopup: true,
      createdAt: 3,
    );

    const state = NotesState(
      categories: [catWork, catIdea],
      notes: [activePinnedTask, completedPinnedTask, pinnedNote],
    );

    test('separates tasks and freeform notes accurately', () {
      expect(state.visibleTasks.map((n) => n.id), [1, 2]);
      expect(state.visibleFreeformNotes.map((n) => n.id), [3]);
      expect(state.activeCount, 1);
      expect(state.completedCount, 1);
      expect(state.freeformNotesCount, 1);
      expect(state.pinnedActiveCount, 1);
      expect(state.categoryById(2)?.name, 'Ide');
      expect(state.categoryById(99), isNull);
    });

    test('hiding completed tasks keeps freeform notes visible', () {
      final filtered = state.copyWith(showCompleted: false);
      expect(filtered.visibleTasks.map((n) => n.id), [1]);
      expect(filtered.visibleFreeformNotes.map((n) => n.id), [3]);
    });

    test('category filter applies to both tasks and notes', () {
      final workOnly = state.copyWith(selectedCategoryId: 1);
      expect(workOnly.visibleTasks.map((n) => n.id), [1, 2]);
      expect(workOnly.visibleFreeformNotes, isEmpty);

      final ideaOnly = state.copyWith(selectedCategoryId: 2);
      expect(ideaOnly.visibleTasks, isEmpty);
      expect(ideaOnly.visibleFreeformNotes.map((n) => n.id), [3]);
    });
  });

  group('CategoryModel', () {
    test('parses 6-digit, 8-digit, and invalid hex colors', () {
      const sixDigit = CategoryModel(id: 1, name: 'A', colorHex: '#5A9987');
      const eightDigit = CategoryModel(id: 2, name: 'B', colorHex: '#80FF0000');
      const invalid = CategoryModel(id: 3, name: 'C', colorHex: 'nope');

      expect(sixDigit.color, const Color(0xFF5A9987));
      expect(eightDigit.color, const Color(0x80FF0000));
      expect(invalid.color, const Color(0xFF6C8CFF));
    });
  });
}
