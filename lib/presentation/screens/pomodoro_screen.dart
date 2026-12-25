import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lockinapp/core/theme/app_theme.dart';
import 'package:lockinapp/presentation/providers/blocker_provider.dart';
import 'package:lockinapp/presentation/providers/permission_provider.dart';
import 'package:lockinapp/presentation/providers/pomodoro_provider.dart';
import 'package:lockinapp/presentation/providers/streak_provider.dart';
import 'package:lockinapp/presentation/providers/theme_provider.dart';
import 'package:lockinapp/presentation/widgets/circular_timer.dart';
import 'package:lockinapp/presentation/widgets/eva_hud.dart';

class PomodoroScreen extends ConsumerStatefulWidget {
  const PomodoroScreen({super.key});

  @override
  ConsumerState<PomodoroScreen> createState() => _PomodoroScreenState();
}

class _PomodoroScreenState extends ConsumerState<PomodoroScreen>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // Perbarui status izin & upgrade jadwal alarm timer aktif begitu user kembali dari Settings
      ref.read(permissionControllerProvider.notifier).refresh();
      ref.read(pomodoroProvider.notifier).refreshAlarmScheduleIfRunning();
      ref.read(pomodoroProvider.notifier).refreshKeepAwake();
    }
  }

  Future<void> _handleStartPressed({
    required BuildContext context,
    required RhythmPalette p,
    required PomodoroNotifier notifier,
    required PermissionStatusState? perms,
  }) async {
    final permController = ref.read(permissionControllerProvider.notifier);

    if (perms != null && !perms.hasNotification) {
      await permController.requestTimerNotificationPermission();
    }

    final refreshedPerms = ref.read(permissionControllerProvider).value ?? perms;
    final hasExact = refreshedPerms?.hasExactAlarm ?? true;

    if (!hasExact && context.mounted) {
      final choice = await _showAlarmPermissionPrompt(context, p);
      if (choice == null) return;
      await notifier.start();
      if (choice == true) {
        await permController.requestExactAlarm();
      }
      return;
    }

    await notifier.start();
  }

  Future<bool?> _showAlarmPermissionPrompt(
    BuildContext context,
    RhythmPalette p,
  ) {
    return showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: p.surfaceContainer,
        shape: RoundedRectangleBorder(
          borderRadius: p.borderRadius(20),
          side: p.isAnime
              ? const BorderSide(color: RhythmPalette.evaOrange, width: 1.5)
              : BorderSide.none,
        ),
        title: Row(
          children: [
            Icon(
              Icons.alarm_rounded,
              size: 22,
              color:
                  p.isAnime ? RhythmPalette.evaOrange : RhythmPalette.periwinkle,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                p.isAnime
                    ? 'ALARM PERMISSION // 警報権限'
                    : 'Aktifkan Izin Alarm Timer?',
                style: TextStyle(
                  fontFamily: p.isAnime ? 'monospace' : null,
                  fontSize: p.isAnime ? 14 : 17,
                  fontWeight: FontWeight.w700,
                  color: p.onCanvas,
                ),
              ),
            ),
          ],
        ),
        content: Text(
          'Agar alarm Pomodoro berbunyi tepat waktu meskipun layar terkunci atau aplikasi berada di latar belakang, aktifkan izin "Alarms & Reminders" untuk LockIn.',
          style: TextStyle(
            fontSize: 13.5,
            height: 1.4,
            color: p.textMuted,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(false),
            child: Text(
              'Mulai Saja',
              style: TextStyle(color: p.textMuted),
            ),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor:
                  p.isAnime ? RhythmPalette.evaOrange : RhythmPalette.periwinkle,
              foregroundColor: p.isAnime
                  ? RhythmPalette.onEvaOrange
                  : RhythmPalette.onPeriwinkle,
              shape: RoundedRectangleBorder(
                borderRadius: p.borderRadius(999),
              ),
            ),
            onPressed: () => Navigator.of(dialogCtx).pop(true),
            child: const Text('Izinkan & Mulai'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final themeState = ref.watch(themeProvider);
    final p = context.rhythm(style: themeState.style, accent: themeState.accent);

    final pomodoro = ref.watch(pomodoroProvider);
    final notifier = ref.read(pomodoroProvider.notifier);
    final streakSummary = ref.watch(streakProvider).value;
    final perms = ref.watch(permissionControllerProvider).value;
    final permController = ref.read(permissionControllerProvider.notifier);
    final blockerConfig = ref.watch(blockerControllerProvider).value;
    final blockedAppCount = blockerConfig?.blockedPackages.length ?? 0;

    final todayFocusMins = streakSummary?.todayStat.totalFocusMinutes ?? 0;
    final cycleInSet = (pomodoro.completedCycles % 4) + 1;
    final isFocusedRun = pomodoro.isRunning;
    final needsAlarmOrNotif = !isFocusedRun &&
        perms != null &&
        (!perms.hasExactAlarm || !perms.hasNotification);

    return SafeArea(
      bottom: false,
      child: LayoutBuilder(
        builder: (context, constraints) {
          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 112),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight:
                    (constraints.maxHeight - 132).clamp(0.0, double.infinity),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Top Mode Selector (melipat halus saat timer aktif agar fokus penuh ke timer)
                  Column(
                    children: [
                      AnimatedCrossFade(
                        duration: const Duration(milliseconds: 300),
                        sizeCurve: Curves.easeOutCubic,
                        crossFadeState: isFocusedRun
                            ? CrossFadeState.showSecond
                            : CrossFadeState.showFirst,
                        firstChild: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: p.surfaceContainer,
                            borderRadius: p.borderRadius(999),
                            border: p.isAnime
                                ? Border.all(
                                    color: RhythmPalette.evaOrange,
                                    width: 1.5,
                                  )
                                : p.cardBorder,
                            boxShadow: p.cardShadow,
                          ),
                          child: Row(
                            children: [
                              _ModeTabButton(
                                label: 'Focus (${pomodoro.focusMinutes}m)',
                                selected: pomodoro.phase == PomodoroPhase.focus,
                                palette: p,
                                onTap: () =>
                                    notifier.selectPhase(PomodoroPhase.focus),
                              ),
                              _ModeTabButton(
                                label: 'Short Break',
                                selected:
                                    pomodoro.phase == PomodoroPhase.shortBreak,
                                palette: p,
                                onTap: () => notifier
                                    .selectPhase(PomodoroPhase.shortBreak),
                              ),
                              _ModeTabButton(
                                label: 'Long Break',
                                selected:
                                    pomodoro.phase == PomodoroPhase.longBreak,
                                palette: p,
                                onTap: () => notifier
                                    .selectPhase(PomodoroPhase.longBreak),
                              ),
                            ],
                          ),
                        ),
                        secondChild: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 2),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  shape: p.isAnime
                                      ? BoxShape.rectangle
                                      : BoxShape.circle,
                                  color: p.isAnime
                                      ? RhythmPalette.evaGreen
                                      : RhythmPalette.mint,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                p.isAnime
                                    ? '${pomodoro.phase.label.toUpperCase()} // FOCUS LOCK ACTIVE'
                                    : '${pomodoro.phase.label} • Focus Mode',
                                style: TextStyle(
                                  fontFamily: p.isAnime ? 'monospace' : null,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: p.isAnime ? 0.8 : 0.2,
                                  color: p.isAnime
                                      ? RhythmPalette.evaOrange
                                      : p.onCanvas,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        alignment: WrapAlignment.center,
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          // Badge 1: Apps Locked / SEALED / 封印 (aktif selama timer berjalan)
                          if (p.isAnime)
                            EvaParallelogramBox(
                              skew: 6.0,
                              fillColor: pomodoro.isRunning
                                  ? RhythmPalette.evaRedTint
                                  : RhythmPalette.evaInset,
                              borderColor: pomodoro.isRunning
                                  ? RhythmPalette.evaRed
                                  : RhythmPalette.evaLine,
                              glow: pomodoro.isRunning,
                              borderWidth: 1.5,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    pomodoro.isRunning
                                        ? Icons.lock_rounded
                                        : Icons.shield_outlined,
                                    size: 14,
                                    color: pomodoro.isRunning
                                        ? RhythmPalette.onEvaRedTint
                                        : RhythmPalette.evaMuted,
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    pomodoro.isRunning
                                        ? (blockedAppCount > 0
                                            ? 'SEALED ($blockedAppCount) / 封印'
                                            : 'SEALED / 封印')
                                        : 'AUTO-SEAL ON START',
                                    style: TextStyle(
                                      fontFamily: 'monospace',
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                      color: pomodoro.isRunning
                                          ? RhythmPalette.onEvaRedTint
                                          : RhythmPalette.evaMuted,
                                    ),
                                  ),
                                ],
                              ),
                            )
                          else
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: pomodoro.isRunning
                                    ? p.coralTint
                                    : p.surfaceInset,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    pomodoro.isRunning
                                        ? Icons.lock_rounded
                                        : Icons.shield_outlined,
                                    size: 14,
                                    color: pomodoro.isRunning
                                        ? p.onCoralTint
                                        : p.textMuted,
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    pomodoro.isRunning
                                        ? (blockedAppCount > 0
                                            ? '$blockedAppCount Apps Locked'
                                            : 'Apps Locked')
                                        : 'Locks Apps on Start',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: pomodoro.isRunning
                                          ? p.onCoralTint
                                          : p.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          // Badge 2: Linked Focus Task / Tag Chip
                          if (p.isAnime)
                            EvaParallelogramBox(
                              skew: 6.0,
                              fillColor: RhythmPalette.evaOrangeTint,
                              borderColor: RhythmPalette.evaOrange,
                              borderWidth: 1.5,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              onTap: () =>
                                  _showEditTagDialog(context, ref, pomodoro, p),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.task_alt_rounded,
                                    size: 14,
                                    color: RhythmPalette.onEvaOrangeTint,
                                  ),
                                  const SizedBox(width: 5),
                                  ConstrainedBox(
                                    constraints:
                                        const BoxConstraints(maxWidth: 124),
                                    child: Text(
                                      pomodoro.sessionLabel.isEmpty
                                          ? 'Deep Focus'
                                          : pomodoro.sessionLabel,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: RhythmPalette.onEvaOrangeTint,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            )
                          else
                            InkWell(
                              borderRadius: BorderRadius.circular(999),
                              onTap: () =>
                                  _showEditTagDialog(context, ref, pomodoro, p),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: p.skyTint,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.task_alt_rounded,
                                      size: 14,
                                      color: p.onSkyTint,
                                    ),
                                    const SizedBox(width: 5),
                                    ConstrainedBox(
                                      constraints:
                                          const BoxConstraints(maxWidth: 130),
                                      child: Text(
                                        pomodoro.sessionLabel.isEmpty
                                            ? 'Deep Focus'
                                            : pomodoro.sessionLabel,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: p.onSkyTint,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          // Badge 3: Alarm Ready / Needs Alarm Permission Quick Chip
                          if (perms != null)
                            if (p.isAnime)
                              EvaParallelogramBox(
                                skew: 6.0,
                                fillColor: perms.isTimerAlarmReady
                                    ? RhythmPalette.evaGreenTint
                                    : RhythmPalette.evaOrangeTint,
                                borderColor: perms.isTimerAlarmReady
                                    ? RhythmPalette.evaGreen
                                    : RhythmPalette.evaOrange,
                                tipAccentColor: perms.isTimerAlarmReady
                                    ? RhythmPalette.evaOrange
                                    : null,
                                glow: perms.isTimerAlarmReady,
                                borderWidth: 1.5,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 5,
                                ),
                                onTap: () async {
                                  if (!perms.hasNotification) {
                                    await permController
                                        .requestTimerNotificationPermission();
                                  } else if (!perms.hasExactAlarm) {
                                    await permController.requestExactAlarm();
                                  } else {
                                    await _showSettingsAndHistorySheet(
                                      context,
                                      ref,
                                      pomodoro,
                                      p,
                                    );
                                  }
                                },
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      perms.isTimerAlarmReady
                                          ? Icons.alarm_on_rounded
                                          : Icons.alarm_off_rounded,
                                      size: 14,
                                      color: perms.isTimerAlarmReady
                                          ? RhythmPalette.onEvaGreenTint
                                          : RhythmPalette.onEvaOrangeTint,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      perms.isTimerAlarmReady
                                          ? 'ALARM ON'
                                          : 'IZIN ALARM',
                                      style: TextStyle(
                                        fontFamily: 'monospace',
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                        color: perms.isTimerAlarmReady
                                            ? RhythmPalette.onEvaGreenTint
                                            : RhythmPalette.onEvaOrangeTint,
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            else
                              InkWell(
                                borderRadius: BorderRadius.circular(999),
                                onTap: () async {
                                  if (!perms.hasNotification) {
                                    await permController
                                        .requestTimerNotificationPermission();
                                  } else if (!perms.hasExactAlarm) {
                                    await permController.requestExactAlarm();
                                  } else {
                                    await _showSettingsAndHistorySheet(
                                      context,
                                      ref,
                                      pomodoro,
                                      p,
                                    );
                                  }
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: perms.isTimerAlarmReady
                                        ? p.mintTint
                                        : p.peachTint,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        perms.isTimerAlarmReady
                                            ? Icons.alarm_on_rounded
                                            : Icons.alarm_off_rounded,
                                        size: 14,
                                        color: perms.isTimerAlarmReady
                                            ? p.onMintTint
                                            : p.onPeachTint,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        perms.isTimerAlarmReady
                                            ? 'Alarm'
                                            : 'Allow Alarm',
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w700,
                                          color: perms.isTimerAlarmReady
                                              ? p.onMintTint
                                              : p.onPeachTint,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                          // Badge 4: Keep Screen On / Stay Awake Toggle Chip
                          if (p.isAnime)
                            EvaParallelogramBox(
                              skew: 6.0,
                              fillColor: pomodoro.keepScreenOn
                                  ? RhythmPalette.evaGreenTint
                                  : RhythmPalette.evaInset,
                              borderColor: pomodoro.keepScreenOn
                                  ? RhythmPalette.evaGreen
                                  : RhythmPalette.evaLine,
                              glow: pomodoro.keepScreenOn && pomodoro.isRunning,
                              borderWidth: 1.5,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 5,
                              ),
                              onTap: () => notifier
                                  .setKeepScreenOn(!pomodoro.keepScreenOn),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    pomodoro.keepScreenOn
                                        ? Icons.visibility_rounded
                                        : Icons.visibility_off_outlined,
                                    size: 14,
                                    color: pomodoro.keepScreenOn
                                        ? RhythmPalette.onEvaGreenTint
                                        : RhythmPalette.evaMuted,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    pomodoro.keepScreenOn
                                        ? 'AWAKE ON'
                                        : 'AWAKE OFF',
                                    style: TextStyle(
                                      fontFamily: 'monospace',
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                      color: pomodoro.keepScreenOn
                                          ? RhythmPalette.onEvaGreenTint
                                          : RhythmPalette.evaMuted,
                                    ),
                                  ),
                                ],
                              ),
                            )
                          else
                            InkWell(
                              borderRadius: BorderRadius.circular(999),
                              onTap: () => notifier
                                  .setKeepScreenOn(!pomodoro.keepScreenOn),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: pomodoro.keepScreenOn
                                      ? p.mintTint
                                      : p.surfaceInset,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      pomodoro.keepScreenOn
                                          ? Icons.visibility_rounded
                                          : Icons.visibility_off_outlined,
                                      size: 14,
                                      color: pomodoro.keepScreenOn
                                          ? p.onMintTint
                                          : p.textMuted,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      pomodoro.keepScreenOn
                                          ? 'Stay Awake'
                                          : 'Auto Sleep',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                        color: pomodoro.keepScreenOn
                                            ? p.onMintTint
                                            : p.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          // Compact Tune Icon Pill (opens Customize Timer & History)
                          InkWell(
                            borderRadius: p.borderRadius(999),
                            onTap: () => _showSettingsAndHistorySheet(
                              context,
                              ref,
                              pomodoro,
                              p,
                            ),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: p.surfaceContainer,
                                borderRadius: p.borderRadius(999),
                                border: p.cardBorder,
                              ),
                              child: Icon(
                                Icons.tune_rounded,
                                size: 15,
                                color: p.textMuted,
                              ),
                            ),
                          ),
                        ],
                      ),

                      // Banner Izin Alarm Timer (muncul otomatis jika Exact Alarm atau Notifikasi belum diizinkan)
                      if (needsAlarmOrNotif) ...[
                        const SizedBox(height: 10),
                        RhythmCard(
                          palette: p,
                          borderRadius: 16,
                          evaBorderColor: RhythmPalette.evaOrange,
                          evaLeftAccent: RhythmPalette.evaOrange,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          onTap: () async {
                            if (!perms.hasNotification) {
                              await permController
                                  .requestTimerNotificationPermission();
                            } else {
                              await permController.requestExactAlarm();
                            }
                          },
                          child: Row(
                            children: [
                              Container(
                                width: 34,
                                height: 34,
                                decoration: BoxDecoration(
                                  color: p.isAnime
                                      ? RhythmPalette.evaOrangeTint
                                      : p.peachTint,
                                  borderRadius: p.borderRadius(10),
                                  border: p.isAnime
                                      ? Border.all(
                                          color: RhythmPalette.evaOrange,
                                        )
                                      : null,
                                ),
                                child: Icon(
                                  Icons.alarm_rounded,
                                  size: 18,
                                  color: p.isAnime
                                      ? RhythmPalette.onEvaOrangeTint
                                      : p.onPeachTint,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      !perms.hasNotification
                                          ? (p.isAnime
                                              ? 'NOTIFICATION OFF // 通知権限'
                                              : 'Izin Notifikasi Timer Nonaktif')
                                          : (p.isAnime
                                              ? 'EXACT ALARM OFF // 警報権限'
                                              : 'Izin Alarm Timer Belum Aktif'),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontFamily:
                                            p.isAnime ? 'monospace' : null,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: p.isAnime
                                            ? RhythmPalette.evaOrange
                                            : p.onCanvas,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      !perms.hasNotification
                                          ? 'Izinkan notifikasi agar alarm timer dapat berbunyi.'
                                          : 'Izinkan Exact Alarm agar timer berbunyi tepat waktu saat layar mati.',
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        color: p.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: p.isAnime
                                      ? RhythmPalette.evaOrange
                                      : RhythmPalette.periwinkle,
                                  borderRadius: p.borderRadius(999),
                                ),
                                child: Text(
                                  p.isAnime ? 'IZINKAN' : 'Izinkan',
                                  style: TextStyle(
                                    fontFamily: p.isAnime ? 'monospace' : null,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: p.isAnime
                                        ? RhythmPalette.onEvaOrange
                                        : RhythmPalette.onPeriwinkle,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],

                      if (p.isAnime) ...[
                        const SizedBox(height: 10),
                        // MAGI Emblem Study Strip + Parallelogram Internal Battery Power Gauge
                        RhythmCard(
                          palette: p,
                          evaBorderColor: RhythmPalette.evaOrange,
                          evaLeftAccent: RhythmPalette.evaOrange,
                          padding: const EdgeInsets.all(10),
                          child: Row(
                            children: [
                              const EvaTacticalEmblem(size: 44),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      '活動限界まで // ACTIVE TIME REMAINING',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontFamily: 'monospace',
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w700,
                                        color: RhythmPalette.evaOrange,
                                      ),
                                    ),
                                    const SizedBox(height: 5),
                                    SizedBox(
                                      width: double.infinity,
                                      child: EvaParallelogramGaugeBar(
                                        ratio: (1.0 - pomodoro.progress)
                                            .clamp(0.05, 1.0),
                                        segments: 14,
                                        height: 10,
                                        skew: 4.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),

                  const SizedBox(height: 12),

                  // Center Focal Point: Chronograph / NERV Internal Battery Ring
                  CircularTimer(
                    progress: pomodoro.progress,
                    timeText: pomodoro.formattedRemaining,
                    isRunning: pomodoro.isRunning,
                    endTimeMs: pomodoro.endTimeMs,
                    remainingMillis: pomodoro.remainingMillis,
                    totalPhaseMillis: pomodoro.totalPhaseSeconds * 1000,
                    palette: p,
                    onAdjustMinutes: notifier.adjustMinutes,
                    onTapTime: () => _showSettingsAndHistorySheet(
                      context,
                      ref,
                      pomodoro,
                      p,
                    ),
                  ),

                  const SizedBox(height: 12),

                  // Focus Ambience / Tactical Audio Feed Card
                  RhythmCard(
                    palette: p,
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.graphic_eq_rounded,
                                  size: 17,
                                  color: p.isAnime
                                      ? RhythmPalette.evaOrange
                                      : RhythmPalette.mint,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  p.isAnime ? 'Audio Feed' : 'Focus Ambience',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: p.onCanvas,
                                  ),
                                ),
                              ],
                            ),
                            Text(
                              _ambienceStatusLabel(
                                pomodoro.ambience,
                                p.isAnime,
                              ),
                              style: TextStyle(
                                fontFamily: 'monospace',
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: p.isAnime
                                    ? RhythmPalette.evaGreen
                                    : p.textMuted,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            for (final opt in const [
                              ('rain', 'Rain', Icons.water_drop_outlined),
                              ('lofi', 'Lo-Fi', Icons.headphones_rounded),
                              ('noise', 'Noise', Icons.waves_rounded),
                              ('mute', 'Mute', Icons.volume_off_outlined),
                            ]) ...[
                              Expanded(
                                child: InkWell(
                                  borderRadius: p.borderRadius(14),
                                  onTap: () => notifier.setAmbience(opt.$1),
                                  child: Container(
                                    margin: const EdgeInsets.symmetric(
                                      horizontal: 2,
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 7,
                                    ),
                                    decoration: BoxDecoration(
                                      color: pomodoro.ambience == opt.$1
                                          ? (p.isAnime
                                              ? RhythmPalette.evaOrangeTint
                                              : p.mintTint)
                                          : p.surfaceInset,
                                      borderRadius: p.borderRadius(14),
                                      border: p.isAnime
                                          ? Border.all(
                                              color: pomodoro.ambience == opt.$1
                                                  ? RhythmPalette.evaOrange
                                                  : RhythmPalette.evaLine,
                                              width: 1.4,
                                            )
                                          : null,
                                    ),
                                    child: Column(
                                      children: [
                                        Icon(
                                          opt.$3,
                                          size: 16,
                                          color: pomodoro.ambience == opt.$1
                                              ? (p.isAnime
                                                  ? RhythmPalette
                                                      .onEvaOrangeTint
                                                  : p.onMintTint)
                                              : p.textMuted,
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          opt.$2,
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w600,
                                            color: pomodoro.ambience == opt.$1
                                                ? (p.isAnime
                                                    ? RhythmPalette
                                                        .onEvaOrangeTint
                                                    : p.onMintTint)
                                                : p.textMuted,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        if (pomodoro.ambience != 'mute') ...[
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Icon(
                                Icons.volume_down_rounded,
                                size: 17,
                                color: p.isAnime
                                    ? RhythmPalette.evaOrange
                                    : RhythmPalette.mint,
                              ),
                              Expanded(
                                child: SliderTheme(
                                  data: SliderTheme.of(context).copyWith(
                                    trackHeight: 4,
                                    thumbShape: const RoundSliderThumbShape(
                                      enabledThumbRadius: 7,
                                    ),
                                    overlayShape: const RoundSliderOverlayShape(
                                      overlayRadius: 14,
                                    ),
                                    activeTrackColor: p.isAnime
                                        ? RhythmPalette.evaOrange
                                        : RhythmPalette.mint,
                                    inactiveTrackColor: p.surfaceInset,
                                    thumbColor: p.isAnime
                                        ? RhythmPalette.evaOrange
                                        : RhythmPalette.mint,
                                  ),
                                  child: Slider(
                                    value: pomodoro.ambienceVolume
                                        .clamp(0.05, 1.0),
                                    min: 0.05,
                                    max: 1.0,
                                    onChanged: notifier.setAmbienceVolume,
                                  ),
                                ),
                              ),
                              SizedBox(
                                width: 36,
                                child: Text(
                                  '${(pomodoro.ambienceVolume * 100).round()}%',
                                  textAlign: TextAlign.right,
                                  style: TextStyle(
                                    fontFamily: 'monospace',
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: p.isAnime
                                        ? RhythmPalette.onEvaOrangeTint
                                        : p.textMuted,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),

                  const SizedBox(height: 14),

                  // Controls & 4-Dot / 4-LED Cycle Tracker
                  Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          _RoundControlButton(
                            icon: Icons.refresh_rounded,
                            tooltip: 'Reset timer',
                            palette: p,
                            onTap: notifier.reset,
                          ),
                          const SizedBox(width: 18),
                          if (p.isAnime)
                            SizedBox(
                              width: 152,
                              child: EvaChamferButton(
                                label: pomodoro.isRunning ? 'Pause' : 'Engage',
                                icon: pomodoro.isRunning
                                    ? Icons.pause_rounded
                                    : Icons.play_arrow_rounded,
                                expanded: true,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 12),
                                onTap: pomodoro.isRunning
                                    ? notifier.pause
                                    : () => _handleStartPressed(
                                          context: context,
                                          p: p,
                                          notifier: notifier,
                                          perms: perms,
                                        ),
                              ),
                            )
                          else
                            InkWell(
                              borderRadius: BorderRadius.circular(999),
                              onTap: pomodoro.isRunning
                                  ? notifier.pause
                                  : () => _handleStartPressed(
                                        context: context,
                                        p: p,
                                        notifier: notifier,
                                        perms: perms,
                                      ),
                              child: Container(
                                constraints:
                                    const BoxConstraints(minWidth: 148),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 26,
                                  vertical: 13,
                                ),
                                decoration: BoxDecoration(
                                  color: RhythmPalette.periwinkle,
                                  borderRadius: BorderRadius.circular(999),
                                  boxShadow: p.cardShadow,
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      pomodoro.isRunning
                                          ? Icons.pause_rounded
                                          : Icons.play_arrow_rounded,
                                      color: RhythmPalette.onPeriwinkle,
                                      size: 20,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      pomodoro.isRunning ? 'Pause' : 'Start',
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w600,
                                        color: RhythmPalette.onPeriwinkle,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          const SizedBox(width: 18),
                          _RoundControlButton(
                            icon: Icons.skip_next_rounded,
                            tooltip: 'Skip to next session',
                            palette: p,
                            onTap: notifier.skipPhase,
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          for (int i = 1; i <= 4; i++)
                            if (p.isAnime)
                              Padding(
                                padding: const EdgeInsets.only(right: 5),
                                child: EvaParallelogramBox(
                                  skew: 4.0,
                                  width: 16,
                                  height: 10,
                                  padding: EdgeInsets.zero,
                                  glow: i <= cycleInSet,
                                  fillColor: i < cycleInSet
                                      ? RhythmPalette.evaGreen
                                      : (i == cycleInSet
                                          ? RhythmPalette.evaOrange
                                          : RhythmPalette.evaInset),
                                  borderColor: i < cycleInSet
                                      ? RhythmPalette.onEvaGreenTint
                                      : (i == cycleInSet
                                          ? RhythmPalette.onEvaOrangeTint
                                          : RhythmPalette.evaLine),
                                  tipAccentColor: i < cycleInSet
                                      ? RhythmPalette.evaOrange
                                      : null,
                                  borderWidth: 1.0,
                                  child: const SizedBox.shrink(),
                                ),
                              )
                            else
                              Container(
                                margin: const EdgeInsets.only(right: 5),
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: i < cycleInSet
                                      ? RhythmPalette.mint
                                      : (i == cycleInSet
                                          ? RhythmPalette.periwinkle
                                          : p.surfaceInset),
                                  border: Border.all(color: p.borderSubtle),
                                ),
                              ),
                          const SizedBox(width: 4),
                          Text(
                            p.isAnime
                                ? 'SESSION $cycleInSet/4 • ${todayFocusMins}M'
                                : 'Session $cycleInSet of 4 • ${todayFocusMins}m today',
                            style: TextStyle(
                              fontFamily: p.isAnime ? 'monospace' : null,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: p.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  String _ambienceStatusLabel(String ambience, bool isEva) {
    final name = switch (ambience) {
      'rain' => 'Night Rain',
      'lofi' => 'Lo-Fi Study',
      'noise' => 'Brown Noise',
      _ => 'Muted',
    };
    return isEva ? '[ ${name.toUpperCase()} ]' : name;
  }

  Future<void> _showEditTagDialog(
    BuildContext context,
    WidgetRef ref,
    PomodoroState current,
    RhythmPalette p,
  ) async {
    await showDialog<void>(
      context: context,
      builder: (_) => _FocusTagDialog(
        initialLabel: current.sessionLabel,
        palette: p,
        onSave: (label) =>
            ref.read(pomodoroProvider.notifier).setSessionLabel(label),
      ),
    );
  }

  Future<void> _showSettingsAndHistorySheet(
    BuildContext context,
    WidgetRef ref,
    PomodoroState current,
    RhythmPalette p,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: p.surfaceContainer,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(p.isAnime ? 0 : 28),
        ),
        side: p.isAnime
            ? const BorderSide(color: RhythmPalette.evaOrange, width: 1.5)
            : BorderSide.none,
      ),
      builder: (_) => _PomodoroCustomizeSheet(
        current: current,
        palette: p,
      ),
    );
  }
}

class _FocusTagDialog extends StatefulWidget {
  const _FocusTagDialog({
    required this.initialLabel,
    required this.palette,
    required this.onSave,
  });

  final String initialLabel;
  final RhythmPalette palette;
  final ValueChanged<String> onSave;

  @override
  State<_FocusTagDialog> createState() => _FocusTagDialogState();
}

class _FocusTagDialogState extends State<_FocusTagDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialLabel);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    return AlertDialog(
      backgroundColor: p.surfaceContainer,
      shape: RoundedRectangleBorder(
        borderRadius: p.borderRadius(20),
        side: p.isAnime
            ? const BorderSide(color: RhythmPalette.evaOrange, width: 1.5)
            : BorderSide.none,
      ),
      title: const Text('Focus Tag'),
      content: TextField(
        controller: _controller,
        textInputAction: TextInputAction.done,
        onSubmitted: (_) => _save(),
        decoration: const InputDecoration(
          hintText: 'e.g. Deep Coding, Study, Writing',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () {
            FocusScope.of(context).unfocus();
            Navigator.of(context).pop();
          },
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _save,
          child: const Text('Save'),
        ),
      ],
    );
  }

  void _save() {
    FocusScope.of(context).unfocus();
    widget.onSave(_controller.text.trim());
    Navigator.of(context).pop();
  }
}

class _PomodoroCustomizeSheet extends ConsumerStatefulWidget {
  const _PomodoroCustomizeSheet({
    required this.current,
    required this.palette,
  });

  final PomodoroState current;
  final RhythmPalette palette;

  @override
  ConsumerState<_PomodoroCustomizeSheet> createState() =>
      _PomodoroCustomizeSheetState();
}

class _PomodoroCustomizeSheetState
    extends ConsumerState<_PomodoroCustomizeSheet> {
  late int _focusMin;
  late int _shortMin;
  late int _longMin;

  @override
  void initState() {
    super.initState();
    _focusMin = widget.current.focusMinutes;
    _shortMin = widget.current.shortBreakMinutes;
    _longMin = widget.current.longBreakMinutes;
  }

  void _applyPreset(int focus, int shortB, int longB) {
    setState(() {
      _focusMin = focus;
      _shortMin = shortB;
      _longMin = longB;
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final pomodoro = ref.watch(pomodoroProvider);
    final sessionsAsync = ref.watch(recentFocusSessionsProvider);
    final perms = ref.watch(permissionControllerProvider).value;
    final permController = ref.read(permissionControllerProvider.notifier);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20, 14, 20, bottomInset + 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: p.isAnime ? RhythmPalette.evaLine : p.borderSubtle,
                  borderRadius: p.borderRadius(999),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  p.isAnime ? '|| CUSTOMIZE TIMER ||' : 'Customize Timer',
                  style: TextStyle(
                    fontFamily: p.isAnime ? 'monospace' : null,
                    fontSize: p.isAnime ? 15 : 18,
                    fontWeight: FontWeight.w700,
                    color: p.isAnime ? RhythmPalette.evaOrange : p.onCanvas,
                  ),
                ),
                TextButton.icon(
                  onPressed: () {
                    ref.read(pomodoroProvider.notifier).skipPhase();
                    Navigator.of(context).pop();
                  },
                  icon: const Icon(Icons.skip_next_rounded, size: 18),
                  label: const Text('Skip Phase'),
                ),
              ],
            ),
            const SizedBox(height: 10),

            // Keep Screen On Toggle Card
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: p.surfaceInset,
                borderRadius: p.borderRadius(16),
                border: p.isAnime
                    ? Border.all(
                        color: pomodoro.keepScreenOn
                            ? RhythmPalette.evaGreen
                            : RhythmPalette.evaLine,
                      )
                    : null,
              ),
              child: Row(
                children: [
                  Icon(
                    pomodoro.keepScreenOn
                        ? Icons.visibility_rounded
                        : Icons.visibility_off_outlined,
                    size: 20,
                    color: pomodoro.keepScreenOn
                        ? (p.isAnime
                            ? RhythmPalette.evaGreen
                            : RhythmPalette.mint)
                        : p.textMuted,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          p.isAnime
                              ? 'KEEP SCREEN ON // 画面常時点灯'
                              : 'Keep Screen On',
                          style: TextStyle(
                            fontFamily: p.isAnime ? 'monospace' : null,
                            fontSize: p.isAnime ? 12 : 13.5,
                            fontWeight: FontWeight.w700,
                            color: p.onCanvas,
                          ),
                        ),
                        const SizedBox(height: 1),
                        Text(
                          'Layar tetap menyala & tidak mati sendiri saat timer aktif',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: p.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Switch(
                    value: pomodoro.keepScreenOn,
                    activeTrackColor: p.isAnime
                        ? RhythmPalette.evaGreen
                        : RhythmPalette.mint,
                    onChanged: (v) => ref
                        .read(pomodoroProvider.notifier)
                        .setKeepScreenOn(v),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Timer Alarm & Notification Permission Status Panel
            if (perms != null) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: p.surfaceInset,
                  borderRadius: p.borderRadius(16),
                  border: p.isAnime
                      ? Border.all(
                          color: perms.isTimerAlarmReady &&
                                  perms.isBatteryOptimizationIgnored
                              ? RhythmPalette.evaGreen
                              : RhythmPalette.evaOrange,
                        )
                      : null,
                ),
                child: Column(
                  children: [
                    _AlarmPermissionRow(
                      palette: p,
                      icon: Icons.alarm_rounded,
                      title: 'Exact Timer Alarm',
                      subtitle: perms.hasExactAlarm
                          ? 'Alarm berbunyi tepat waktu di latar belakang'
                          : 'Diperlukan agar alarm berbunyi tepat waktu',
                      isGranted: perms.hasExactAlarm,
                      onAllow: permController.requestExactAlarm,
                    ),
                    const SizedBox(height: 10),
                    _AlarmPermissionRow(
                      palette: p,
                      icon: Icons.notifications_active_outlined,
                      title: 'Timer Notifications',
                      subtitle: perms.hasNotification
                          ? 'Suara & pop-up alarm timer aktif'
                          : 'Diperlukan untuk menampilkan notifikasi alarm',
                      isGranted: perms.hasNotification,
                      onAllow: permController.requestTimerNotificationPermission,
                    ),
                    const SizedBox(height: 10),
                    _AlarmPermissionRow(
                      palette: p,
                      icon: Icons.battery_saver_rounded,
                      title: 'Anti-Sleep / Battery Unrestricted',
                      subtitle: perms.isBatteryOptimizationIgnored
                          ? 'Aplikasi bebas dari pembatasan tidur baterai'
                          : 'Mencegah sistem mematikan timer saat idle',
                      isGranted: perms.isBatteryOptimizationIgnored,
                      onAllow: permController.requestIgnoreBatteryOptimization,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
            ],

            // Quick Presets
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _PresetPill(
                  label: 'Classic 25/5',
                  selected: _focusMin == 25 && _shortMin == 5 && _longMin == 15,
                  palette: p,
                  onTap: () => _applyPreset(25, 5, 15),
                ),
                _PresetPill(
                  label: 'Deep 50/10',
                  selected:
                      _focusMin == 50 && _shortMin == 10 && _longMin == 20,
                  palette: p,
                  onTap: () => _applyPreset(50, 10, 20),
                ),
                _PresetPill(
                  label: 'Sprint 15/3',
                  selected: _focusMin == 15 && _shortMin == 3 && _longMin == 10,
                  palette: p,
                  onTap: () => _applyPreset(15, 3, 10),
                ),
                _PresetPill(
                  label: 'Ultra 90/15',
                  selected:
                      _focusMin == 90 && _shortMin == 15 && _longMin == 30,
                  palette: p,
                  onTap: () => _applyPreset(90, 15, 30),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Custom Sliders + Stepper (- / +)
            _DurationSlider(
              label: 'Focus Duration',
              minutes: _focusMin,
              min: 1,
              max: 180,
              palette: p,
              onChanged: (v) => setState(() => _focusMin = v),
            ),
            _DurationSlider(
              label: 'Short Break',
              minutes: _shortMin,
              min: 1,
              max: 60,
              palette: p,
              onChanged: (v) => setState(() => _shortMin = v),
            ),
            _DurationSlider(
              label: 'Long Break',
              minutes: _longMin,
              min: 1,
              max: 90,
              palette: p,
              onChanged: (v) => setState(() => _longMin = v),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: p.isAnime
                  ? EvaChamferButton(
                      label: 'APPLY CUSTOM TIMER',
                      expanded: true,
                      onTap: () async {
                        await ref
                            .read(pomodoroProvider.notifier)
                            .updateDurations(
                              focusMinutes: _focusMin,
                              shortBreakMinutes: _shortMin,
                              longBreakMinutes: _longMin,
                            );
                        if (context.mounted) {
                          Navigator.of(context).pop();
                        }
                      },
                    )
                  : FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: RhythmPalette.periwinkle,
                        foregroundColor: RhythmPalette.onPeriwinkle,
                      ),
                      onPressed: () async {
                        await ref
                            .read(pomodoroProvider.notifier)
                            .updateDurations(
                              focusMinutes: _focusMin,
                              shortBreakMinutes: _shortMin,
                              longBreakMinutes: _longMin,
                            );
                        if (context.mounted) {
                          Navigator.of(context).pop();
                        }
                      },
                      child: const Text('Apply Custom Timer'),
                    ),
            ),
            const SizedBox(height: 18),
            Text(
              'Recent Focus Sessions',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: p.onCanvas,
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 130,
              child: sessionsAsync.when(
                loading: () =>
                    const Center(child: CircularProgressIndicator()),
                error: (e, _) => Text('Error: $e'),
                data: (sessions) {
                  if (sessions.isEmpty) {
                    return Center(
                      child: Text(
                        'No completed focus sessions yet.',
                        style: TextStyle(color: p.textMuted),
                      ),
                    );
                  }
                  return ListView.builder(
                    itemCount: sessions.length,
                    itemBuilder: (context, idx) {
                      final s = sessions[idx];
                      final dt = s.completedDateTime;
                      final timeStr =
                          '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')} '
                          '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
                      return ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(
                          Icons.check_circle_rounded,
                          color: p.isAnime
                              ? RhythmPalette.evaGreen
                              : RhythmPalette.mint,
                          size: 20,
                        ),
                        title: Text(
                          s.label.isEmpty
                              ? 'Focus (${s.durationMinutes}m)'
                              : '${s.label} (${s.durationMinutes}m)',
                        ),
                        trailing: Text(
                          timeStr,
                          style: TextStyle(
                            fontSize: 12,
                            color: p.textMuted,
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AlarmPermissionRow extends StatelessWidget {
  const _AlarmPermissionRow({
    required this.palette,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.isGranted,
    required this.onAllow,
  });

  final RhythmPalette palette;
  final IconData icon;
  final String title;
  final String subtitle;
  final bool isGranted;
  final VoidCallback onAllow;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return Row(
      children: [
        Icon(
          icon,
          size: 19,
          color: isGranted
              ? (p.isAnime ? RhythmPalette.evaGreen : RhythmPalette.mint)
              : (p.isAnime ? RhythmPalette.evaOrange : RhythmPalette.peach),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: p.onCanvas,
                ),
              ),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 11.5,
                  color: p.textMuted,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        if (isGranted)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: p.isAnime ? RhythmPalette.evaGreenTint : p.mintTint,
              borderRadius: p.borderRadius(999),
              border: p.isAnime
                  ? Border.all(color: RhythmPalette.evaGreen)
                  : null,
            ),
            child: Text(
              p.isAnime ? 'ACTIVE' : 'Granted',
              style: TextStyle(
                fontFamily: p.isAnime ? 'monospace' : null,
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: p.isAnime ? RhythmPalette.onEvaGreenTint : p.onMintTint,
              ),
            ),
          )
        else
          InkWell(
            borderRadius: p.borderRadius(999),
            onTap: onAllow,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              decoration: BoxDecoration(
                color: p.isAnime
                    ? RhythmPalette.evaOrange
                    : RhythmPalette.periwinkle,
                borderRadius: p.borderRadius(999),
              ),
              child: Text(
                p.isAnime ? 'ALLOW' : 'Izinkan',
                style: TextStyle(
                  fontFamily: p.isAnime ? 'monospace' : null,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: p.isAnime
                      ? RhythmPalette.onEvaOrange
                      : RhythmPalette.onPeriwinkle,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _PresetPill extends StatelessWidget {
  const _PresetPill({
    required this.label,
    required this.selected,
    required this.palette,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final RhythmPalette palette;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isEva = palette.isAnime;
    final activeBg =
        isEva ? RhythmPalette.evaOrange : RhythmPalette.periwinkle;
    final activeFg =
        isEva ? RhythmPalette.onEvaOrange : RhythmPalette.onPeriwinkle;

    return InkWell(
      borderRadius: palette.borderRadius(999),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? activeBg : palette.surfaceInset,
          borderRadius: palette.borderRadius(999),
          border: isEva
              ? Border.all(
                  color: selected
                      ? RhythmPalette.onEvaOrangeTint
                      : RhythmPalette.evaLine,
                )
              : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: selected ? activeFg : palette.onCanvas,
          ),
        ),
      ),
    );
  }
}

class _ModeTabButton extends StatelessWidget {
  const _ModeTabButton({
    required this.label,
    required this.selected,
    required this.palette,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final RhythmPalette palette;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isEva = palette.isAnime;
    final activeBg =
        isEva ? RhythmPalette.evaOrange : RhythmPalette.periwinkle;
    final activeFg =
        isEva ? RhythmPalette.onEvaOrange : RhythmPalette.onPeriwinkle;

    if (isEva) {
      return Expanded(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 1.5),
          child: EvaParallelogramBox(
            skew: 6.0,
            fillColor: selected ? activeBg : Colors.transparent,
            borderColor: selected
                ? RhythmPalette.onEvaOrangeTint
                : RhythmPalette.evaLine.withValues(alpha: 0.6),
            borderWidth: 1.2,
            glow: selected,
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 3),
            onTap: onTap,
            child: Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: selected ? activeFg : palette.textMuted,
              ),
            ),
          ),
        ),
      );
    }

    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
          decoration: BoxDecoration(
            color: selected ? activeBg : Colors.transparent,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: selected ? activeFg : palette.textMuted,
            ),
          ),
        ),
      ),
    );
  }
}

class _RoundControlButton extends StatelessWidget {
  const _RoundControlButton({
    required this.icon,
    required this.tooltip,
    required this.palette,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final RhythmPalette palette;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isEva = palette.isAnime;
    return Tooltip(
      message: tooltip,
      child: InkWell(
        borderRadius: palette.borderRadius(999),
        onTap: onTap,
        child: Container(
          width: isEva ? 44 : 48,
          height: isEva ? 44 : 48,
          decoration: BoxDecoration(
            color: palette.surfaceContainer,
            shape: isEva ? BoxShape.rectangle : BoxShape.circle,
            border: isEva
                ? Border.all(color: RhythmPalette.evaOrange, width: 1.5)
                : palette.cardBorder,
            boxShadow: palette.cardShadow,
          ),
          child: Icon(icon, color: palette.onCanvas, size: 22),
        ),
      ),
    );
  }
}

class _DurationSlider extends StatelessWidget {
  const _DurationSlider({
    required this.label,
    required this.minutes,
    required this.min,
    required this.max,
    required this.palette,
    required this.onChanged,
  });

  final String label;
  final int minutes;
  final int min;
  final int max;
  final RhythmPalette palette;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: palette.onCanvas,
              ),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                InkWell(
                  borderRadius: palette.borderRadius(999),
                  onTap: minutes > min ? () => onChanged(minutes - 1) : null,
                  child: Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: palette.surfaceInset,
                      borderRadius: palette.borderRadius(999),
                    ),
                    child: Icon(
                      Icons.remove_rounded,
                      size: 16,
                      color: palette.onCanvas,
                    ),
                  ),
                ),
                SizedBox(
                  width: 64,
                  child: Text(
                    '$minutes min',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: palette.onCanvas,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
                InkWell(
                  borderRadius: palette.borderRadius(999),
                  onTap: minutes < max ? () => onChanged(minutes + 1) : null,
                  child: Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: palette.surfaceInset,
                      borderRadius: palette.borderRadius(999),
                    ),
                    child: Icon(
                      Icons.add_rounded,
                      size: 16,
                      color: palette.onCanvas,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
        Slider(
          value: minutes.toDouble().clamp(min.toDouble(), max.toDouble()),
          min: min.toDouble(),
          max: max.toDouble(),
          divisions: max - min,
          onChanged: (v) => onChanged(v.round()),
        ),
      ],
    );
  }
}
