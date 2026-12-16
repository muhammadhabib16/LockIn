import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lockinapp/core/native/blocker_bridge.dart';
import 'package:lockinapp/core/services/notification_service.dart';
import 'package:lockinapp/presentation/providers/permission_provider.dart';
import 'package:lockinapp/presentation/providers/streak_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum PomodoroPhase {
  focus('focus', 'Fokus'),
  shortBreak('shortBreak', 'Istirahat Pendek'),
  longBreak('longBreak', 'Istirahat Panjang');

  const PomodoroPhase(this.storageValue, this.label);
  final String storageValue;
  final String label;

  static PomodoroPhase fromStorage(String? value) {
    return PomodoroPhase.values.firstWhere(
      (phase) => phase.storageValue == value,
      orElse: () => PomodoroPhase.focus,
    );
  }
}

class PomodoroState {
  const PomodoroState({
    this.phase = PomodoroPhase.focus,
    this.isRunning = false,
    this.endTimeMs = 0,
    this.remainingSeconds = 25 * 60,
    this.focusMinutes = 25,
    this.shortBreakMinutes = 5,
    this.longBreakMinutes = 15,
    this.completedCycles = 0,
    this.sessionLabel = '',
    this.ambience = 'mute',
  });

  final PomodoroPhase phase;
  final bool isRunning;
  final int endTimeMs;
  final int remainingSeconds;
  final int focusMinutes;
  final int shortBreakMinutes;
  final int longBreakMinutes;
  final int completedCycles;
  final String sessionLabel;
  final String ambience;

  int get totalPhaseSeconds {
    return switch (phase) {
      PomodoroPhase.focus => focusMinutes * 60,
      PomodoroPhase.shortBreak => shortBreakMinutes * 60,
      PomodoroPhase.longBreak => longBreakMinutes * 60,
    };
  }

  double get progress {
    final total = totalPhaseSeconds;
    if (total <= 0) return 0;
    return ((total - remainingSeconds) / total).clamp(0.0, 1.0);
  }

  String get formattedRemaining {
    final safe = remainingSeconds.clamp(0, 999999);
    final mins = (safe ~/ 60).toString().padLeft(2, '0');
    final secs = (safe % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  bool get isStrictBlockActive => isRunning && phase == PomodoroPhase.focus;

  PomodoroState copyWith({
    PomodoroPhase? phase,
    bool? isRunning,
    int? endTimeMs,
    int? remainingSeconds,
    int? focusMinutes,
    int? shortBreakMinutes,
    int? longBreakMinutes,
    int? completedCycles,
    String? sessionLabel,
    String? ambience,
  }) {
    return PomodoroState(
      phase: phase ?? this.phase,
      isRunning: isRunning ?? this.isRunning,
      endTimeMs: endTimeMs ?? this.endTimeMs,
      remainingSeconds: remainingSeconds ?? this.remainingSeconds,
      focusMinutes: focusMinutes ?? this.focusMinutes,
      shortBreakMinutes: shortBreakMinutes ?? this.shortBreakMinutes,
      longBreakMinutes: longBreakMinutes ?? this.longBreakMinutes,
      completedCycles: completedCycles ?? this.completedCycles,
      sessionLabel: sessionLabel ?? this.sessionLabel,
      ambience: ambience ?? this.ambience,
    );
  }
}

class PomodoroNotifier extends Notifier<PomodoroState> {
  static const String _keyFocusUntil = 'pomodoro_focus_until';
  static const String _keyEndAt = 'pomodoro_end_at';
  static const String _keyPhase = 'pomodoro_phase';
  static const String _keyCycles = 'pomodoro_cycles';
  static const String _keyFocusMin = 'pomodoro_focus_min';
  static const String _keyShortBreakMin = 'pomodoro_short_break_min';
  static const String _keyLongBreakMin = 'pomodoro_long_break_min';
  static const String _keyLabel = 'pomodoro_session_label';

  Timer? _ticker;
  bool _handlingCompletion = false;

  @override
  PomodoroState build() {
    ref.onDispose(() {
      _ticker?.cancel();
      _ticker = null;
    });
    _restoreState();
    return const PomodoroState();
  }

  Future<void> _restoreState() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();

    final focusMin = (prefs.getInt(_keyFocusMin) ?? 25).clamp(1, 180);
    final shortMin = (prefs.getInt(_keyShortBreakMin) ?? 5).clamp(1, 60);
    final longMin = (prefs.getInt(_keyLongBreakMin) ?? 15).clamp(1, 90);
    final cycles = prefs.getInt(_keyCycles) ?? 0;
    final phase = PomodoroPhase.fromStorage(prefs.getString(_keyPhase));
    final endAt = prefs.getInt(_keyEndAt) ?? 0;
    final label = prefs.getString(_keyLabel) ?? '';

    final baseState = PomodoroState(
      phase: phase,
      focusMinutes: focusMin,
      shortBreakMinutes: shortMin,
      longBreakMinutes: longMin,
      completedCycles: cycles,
      sessionLabel: label,
      remainingSeconds: _durationForPhase(phase, focusMin, shortMin, longMin),
    );

    if (endAt > 0) {
      final nowMs = DateTime.now().millisecondsSinceEpoch;
      final remainingSec = ((endAt - nowMs) / 1000).ceil();
      if (remainingSec > 0) {
        state = baseState.copyWith(
          isRunning: true,
          endTimeMs: endAt,
          remainingSeconds: remainingSec,
        );
        _startTicker();
        return;
      } else {
        // Sesi berakhir saat aplikasi ditutup
        state = baseState.copyWith(
          isRunning: false,
          endTimeMs: 0,
          remainingSeconds: 0,
        );
        await _completeCurrentPhase(
          completedAt: DateTime.fromMillisecondsSinceEpoch(endAt),
          showNotification: false,
        );
        return;
      }
    }

    state = baseState;
  }

  void setSessionLabel(String label) {
    state = state.copyWith(sessionLabel: label);
    SharedPreferences.getInstance()
        .then((prefs) => prefs.setString(_keyLabel, label.trim()));
  }

  void setAmbience(String ambience) {
    state = state.copyWith(ambience: ambience);
  }

  Future<void> adjustMinutes(int deltaMinutes) async {
    final deltaSec = deltaMinutes * 60;
    final nextSec = (state.remainingSeconds + deltaSec).clamp(60, 180 * 60);
    if (state.isRunning && state.endTimeMs > 0) {
      final newEndMs = DateTime.now().millisecondsSinceEpoch + nextSec * 1000;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_keyEndAt, newEndMs);
      if (state.phase == PomodoroPhase.focus) {
        await prefs.setInt(_keyFocusUntil, newEndMs);
      }
      final canExact =
          await ref.read(blockerBridgeProvider).hasExactAlarmPermission();
      final (notifTitle, notifBody) = _completionCopy(state.phase);
      await ref.read(notificationServiceProvider).schedulePomodoroEnd(
            endAt: DateTime.fromMillisecondsSinceEpoch(newEndMs),
            title: notifTitle,
            body: notifBody,
            allowExact: canExact,
          );
      state = state.copyWith(
        endTimeMs: newEndMs,
        remainingSeconds: nextSec,
      );
    } else {
      if (state.phase == PomodoroPhase.focus && !state.isRunning) {
        final nextFocusMin = (nextSec / 60).round().clamp(1, 180);
        await updateDurations(
          focusMinutes: nextFocusMin,
          shortBreakMinutes: state.shortBreakMinutes,
          longBreakMinutes: state.longBreakMinutes,
        );
      } else {
        state = state.copyWith(remainingSeconds: nextSec);
      }
    }
  }

  Future<void> selectPhase(PomodoroPhase phase) async {
    if (state.isRunning) {
      await pause();
    }
    final duration = _durationForPhase(
      phase,
      state.focusMinutes,
      state.shortBreakMinutes,
      state.longBreakMinutes,
    );
    state = state.copyWith(
      phase: phase,
      isRunning: false,
      endTimeMs: 0,
      remainingSeconds: duration,
    );
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyPhase, phase.storageValue);
    await prefs.setInt(_keyEndAt, 0);
    await prefs.setInt(_keyFocusUntil, 0);
  }

  Future<void> updateDurations({
    required int focusMinutes,
    required int shortBreakMinutes,
    required int longBreakMinutes,
  }) async {
    final safeFocus = focusMinutes.clamp(1, 180);
    final safeShort = shortBreakMinutes.clamp(1, 60);
    final safeLong = longBreakMinutes.clamp(1, 90);

    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_keyFocusMin, safeFocus);
    await prefs.setInt(_keyShortBreakMin, safeShort);
    await prefs.setInt(_keyLongBreakMin, safeLong);

    final nextRemaining = state.isRunning
        ? state.remainingSeconds
        : _durationForPhase(state.phase, safeFocus, safeShort, safeLong);

    state = state.copyWith(
      focusMinutes: safeFocus,
      shortBreakMinutes: safeShort,
      longBreakMinutes: safeLong,
      remainingSeconds: nextRemaining,
    );
  }

  Future<void> start() async {
    if (state.isRunning) return;

    final notif = ref.read(notificationServiceProvider);
    await notif.requestPermissionIfNeeded();

    final remaining = state.remainingSeconds > 0
        ? state.remainingSeconds
        : state.totalPhaseSeconds;
    final endAtMs = DateTime.now().millisecondsSinceEpoch + (remaining * 1000);

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyPhase, state.phase.storageValue);
    await prefs.setInt(_keyEndAt, endAtMs);
    await prefs.setInt(
      _keyFocusUntil,
      state.phase == PomodoroPhase.focus ? endAtMs : 0,
    );
    await ref.read(blockerBridgeProvider).syncBlockerService();

    final canExact =
        await ref.read(blockerBridgeProvider).hasExactAlarmPermission();
    ref.invalidate(permissionControllerProvider);
    final (notifTitle, notifBody) = _completionCopy(state.phase);
    await notif.schedulePomodoroEnd(
      endAt: DateTime.fromMillisecondsSinceEpoch(endAtMs),
      title: notifTitle,
      body: notifBody,
      allowExact: canExact,
    );

    state = state.copyWith(
      isRunning: true,
      endTimeMs: endAtMs,
      remainingSeconds: remaining,
    );
    _startTicker();
  }

  Future<void> pause() async {
    _ticker?.cancel();
    _ticker = null;

    var remaining = state.remainingSeconds;
    if (state.isRunning && state.endTimeMs > 0) {
      final diffSec =
          ((state.endTimeMs - DateTime.now().millisecondsSinceEpoch) / 1000)
              .ceil();
      remaining = diffSec.clamp(0, state.totalPhaseSeconds);
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_keyEndAt, 0);
    await prefs.setInt(_keyFocusUntil, 0);
    await ref.read(blockerBridgeProvider).syncBlockerService();
    await ref.read(notificationServiceProvider).cancelPomodoroEnd();

    state = state.copyWith(
      isRunning: false,
      endTimeMs: 0,
      remainingSeconds: remaining,
    );
  }

  Future<void> reset() async {
    await pause();
    state = state.copyWith(
      remainingSeconds: state.totalPhaseSeconds,
    );
  }

  Future<void> skipPhase() async {
    await pause();
    final nextPhase = state.phase == PomodoroPhase.focus
        ? PomodoroPhase.shortBreak
        : PomodoroPhase.focus;
    await selectPhase(nextPhase);
  }

  /// Menjadwalkan ulang alarm sesi aktif (misal tepat setelah user mengaktifkan izin Exact Alarm).
  Future<void> refreshAlarmScheduleIfRunning() async {
    if (!state.isRunning || state.endTimeMs <= DateTime.now().millisecondsSinceEpoch) {
      return;
    }
    final canExact =
        await ref.read(blockerBridgeProvider).hasExactAlarmPermission();
    final (notifTitle, notifBody) = _completionCopy(state.phase);
    await ref.read(notificationServiceProvider).schedulePomodoroEnd(
          endAt: DateTime.fromMillisecondsSinceEpoch(state.endTimeMs),
          title: notifTitle,
          body: notifBody,
          allowExact: canExact,
        );
  }

  Future<void> syncFromClock() async {
    if (!state.isRunning || state.endTimeMs <= 0) return;

    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final remainingSec = ((state.endTimeMs - nowMs) / 1000).ceil();

    if (remainingSec <= 0) {
      await _completeCurrentPhase(
        completedAt: DateTime.fromMillisecondsSinceEpoch(state.endTimeMs),
        showNotification: false,
      );
    } else if (remainingSec != state.remainingSeconds) {
      state = state.copyWith(remainingSeconds: remainingSec);
    }
  }

  void _startTicker() {
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      syncFromClock();
    });
  }

  Future<void> _completeCurrentPhase({
    required DateTime completedAt,
    required bool showNotification,
  }) async {
    if (_handlingCompletion) return;
    _handlingCompletion = true;

    try {
      _ticker?.cancel();
      _ticker = null;

      final finishedPhase = state.phase;
      var nextCycles = state.completedCycles;
      late final PomodoroPhase nextPhase;

      if (finishedPhase == PomodoroPhase.focus) {
        nextCycles++;
        await ref.read(streakRepositoryProvider).recordCompletedFocusSession(
              durationMinutes: state.focusMinutes,
              label: state.sessionLabel,
              completedAt: completedAt,
            );
        ref.invalidate(streakProvider);
        ref.invalidate(recentFocusSessionsProvider);

        nextPhase = (nextCycles % 4 == 0)
            ? PomodoroPhase.longBreak
            : PomodoroPhase.shortBreak;
      } else {
        nextPhase = PomodoroPhase.focus;
      }

      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_keyEndAt, 0);
      await prefs.setInt(_keyFocusUntil, 0);
      await prefs.setInt(_keyCycles, nextCycles);
      await prefs.setString(_keyPhase, nextPhase.storageValue);
      await ref.read(blockerBridgeProvider).syncBlockerService();

      if (showNotification) {
        final (title, body) = _completionCopy(finishedPhase);
        await ref.read(notificationServiceProvider).showImmediate(
              title: title,
              body: body,
            );
      }

      state = state.copyWith(
        phase: nextPhase,
        isRunning: false,
        endTimeMs: 0,
        completedCycles: nextCycles,
        remainingSeconds: _durationForPhase(
          nextPhase,
          state.focusMinutes,
          state.shortBreakMinutes,
          state.longBreakMinutes,
        ),
      );
    } finally {
      _handlingCompletion = false;
    }
  }

  static int _durationForPhase(
    PomodoroPhase phase,
    int focusMin,
    int shortMin,
    int longMin,
  ) {
    return switch (phase) {
      PomodoroPhase.focus => focusMin * 60,
      PomodoroPhase.shortBreak => shortMin * 60,
      PomodoroPhase.longBreak => longMin * 60,
    };
  }

  static (String, String) _completionCopy(PomodoroPhase phase) {
    return switch (phase) {
      PomodoroPhase.focus => (
          'Sesi Fokus Selesai!',
          'Kerja bagus! Waktunya istirahat sejenak.'
        ),
      PomodoroPhase.shortBreak => (
          'Istirahat Pendek Selesai',
          'Siap kembali ke sesi fokus berikutnya?'
        ),
      PomodoroPhase.longBreak => (
          'Istirahat Panjang Selesai',
          'Energi terisi! Mari mulai siklus fokus baru.'
        ),
    };
  }
}

final pomodoroProvider = NotifierProvider<PomodoroNotifier, PomodoroState>(
  PomodoroNotifier.new,
);
