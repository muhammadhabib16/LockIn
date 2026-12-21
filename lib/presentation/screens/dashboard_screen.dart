import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lockinapp/core/theme/app_theme.dart';
import 'package:lockinapp/data/models/category_model.dart';
import 'package:lockinapp/data/models/daily_stat_model.dart';
import 'package:lockinapp/presentation/providers/blocker_provider.dart';
import 'package:lockinapp/presentation/providers/calendar_provider.dart';
import 'package:lockinapp/presentation/providers/notes_provider.dart';
import 'package:lockinapp/presentation/providers/permission_provider.dart';
import 'package:lockinapp/presentation/providers/pomodoro_provider.dart';
import 'package:lockinapp/presentation/providers/reminder_provider.dart';
import 'package:lockinapp/presentation/providers/streak_provider.dart';
import 'package:lockinapp/presentation/providers/theme_provider.dart';
import 'package:lockinapp/presentation/screens/calendar_screen.dart';
import 'package:lockinapp/presentation/screens/daily_steps_screen.dart';
import 'package:lockinapp/presentation/screens/main_shell_screen.dart';
import 'package:lockinapp/presentation/screens/permission_onboarding_screen.dart';
import 'package:lockinapp/presentation/screens/reminders_screen.dart';
import 'package:lockinapp/presentation/screens/screen_time_analytics_screen.dart';
import 'package:lockinapp/presentation/screens/streak_goals_screen.dart';
import 'package:lockinapp/presentation/screens/theme_settings_screen.dart';
import 'package:lockinapp/presentation/widgets/eva_hud.dart';
import 'package:lockinapp/presentation/widgets/streak_badge.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  static const List<String> _weekdays = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];
  static const List<String> _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeState = ref.watch(themeProvider);
    final p = context.rhythm(style: themeState.style, accent: themeState.accent);

    final permissionAsync = ref.watch(permissionControllerProvider);
    final blockerAsync = ref.watch(blockerControllerProvider);
    final streakAsync = ref.watch(streakProvider);
    final notesAsync = ref.watch(notesProvider);
    final calendarAsync = ref.watch(calendarProvider);
    final pomodoroState = ref.watch(pomodoroProvider);
    final reminderState = ref.watch(reminderControllerProvider).value;
    final hasActiveReminders = (reminderState?.enabledReminderCount ?? 0) > 0 ||
        ((reminderState?.masterEnabled ?? false) &&
            (reminderState?.dailyStreakNudgeEnabled ?? false));
    final nextReminder = reminderState?.nextUpcomingReminder;

    final now = DateTime.now();
    final dateSubtitle =
        '${_weekdays[now.weekday - 1]}, ${_months[now.month - 1]} ${now.day}, ${now.year}';

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 120),
        children: [
          // Top Header: Tactical NERV Header (Evangelion) vs Casual Header
          if (p.isAnime) ...[
            EvaTacticalHeader(
              telemetryPrefix: 'MAGI-01 // 神経接続 // AAA',
              title: 'Pilot Ready, LockIn',
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  EvaParallelogramBox(
                    skew: 6.0,
                    fillColor: RhythmPalette.evaGreenTint,
                    borderColor: RhythmPalette.evaGreen,
                    tipAccentColor: RhythmPalette.evaOrange,
                    borderWidth: 1.5,
                    glow: true,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                    child: const Text(
                      'SYNC 98%',
                      style: TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: RhythmPalette.onEvaGreenTint,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  InkWell(
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const RemindersScreen(),
                        ),
                      );
                    },
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: RhythmPalette.evaCard,
                            border: Border.all(
                              color: hasActiveReminders
                                  ? RhythmPalette.evaGreen
                                  : RhythmPalette.evaOrange,
                              width: 1.5,
                            ),
                            boxShadow: p.cardShadow,
                          ),
                          child: Icon(
                            hasActiveReminders
                                ? Icons.notifications_active_rounded
                                : Icons.notifications_outlined,
                            size: 18,
                            color: hasActiveReminders
                                ? RhythmPalette.evaGreen
                                : RhythmPalette.evaOnCanvas,
                          ),
                        ),
                        if (hasActiveReminders)
                          Positioned(
                            right: -2,
                            top: -2,
                            child: Container(
                              width: 8,
                              height: 8,
                              color: RhythmPalette.evaGreen,
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  InkWell(
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const ThemeSettingsScreen(),
                        ),
                      );
                    },
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: RhythmPalette.evaCard,
                        border: Border.all(
                          color: RhythmPalette.evaOrange,
                          width: 1.5,
                        ),
                        boxShadow: p.cardShadow,
                      ),
                      child: const Icon(
                        Icons.settings_rounded,
                        size: 19,
                        color: RhythmPalette.evaOnCanvas,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            const EvaMagiDeliberationStrip(),
            const SizedBox(height: 14),
          ] else ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              'Hey, Ready to Focus?',
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w700,
                                color: p.onCanvas,
                                letterSpacing: -0.25,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          const Icon(
                            Icons.wb_sunny_rounded,
                            size: 20,
                            color: RhythmPalette.peach,
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        dateSubtitle,
                        style: TextStyle(
                          fontSize: 12,
                          color: p.textMuted,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    InkWell(
                      borderRadius: BorderRadius.circular(999),
                      onTap: () =>
                          ref.read(themeProvider.notifier).cycleThemeMode(),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: p.surfaceContainer,
                          borderRadius: BorderRadius.circular(999),
                          border: p.cardBorder,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              p.isDark
                                  ? Icons.dark_mode_rounded
                                  : Icons.light_mode_rounded,
                              size: 15,
                              color: p.isDark
                                  ? RhythmPalette.periwinkle
                                  : RhythmPalette.peach,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'Theme',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: p.onCanvas,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    InkWell(
                      borderRadius: BorderRadius.circular(999),
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const RemindersScreen(),
                          ),
                        );
                      },
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: p.surfaceContainer,
                              shape: BoxShape.circle,
                              border: p.cardBorder,
                              boxShadow: p.cardShadow,
                            ),
                            child: Icon(
                              hasActiveReminders
                                  ? Icons.notifications_active_rounded
                                  : Icons.notifications_outlined,
                              size: 20,
                              color: hasActiveReminders
                                  ? RhythmPalette.mint
                                  : p.onCanvas,
                            ),
                          ),
                          if (hasActiveReminders)
                            Positioned(
                              right: 2,
                              top: 2,
                              child: Container(
                                width: 8,
                                height: 8,
                                decoration: const BoxDecoration(
                                  color: RhythmPalette.mint,
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    InkWell(
                      borderRadius: BorderRadius.circular(999),
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const ThemeSettingsScreen(),
                          ),
                        );
                      },
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: p.surfaceContainer,
                          shape: BoxShape.circle,
                          border: p.cardBorder,
                          boxShadow: p.cardShadow,
                        ),
                        child: Icon(
                          Icons.settings_rounded,
                          size: 20,
                          color: p.onCanvas,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 16),
          ],

          // Gentle Permission Setup Banner (only if critical permissions missing)
          permissionAsync.maybeWhen(
            data: (perms) {
              if (perms.allCriticalGranted) return const SizedBox.shrink();
              return Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: RhythmCard(
                  palette: p,
                  backgroundColor: p.peachTint,
                  evaBorderColor: RhythmPalette.evaOrange,
                  evaLeftAccent: RhythmPalette.evaOrange,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const PermissionOnboardingScreen(),
                      ),
                    );
                  },
                  child: Row(
                    children: [
                      Icon(
                        Icons.shield_outlined,
                        color: p.onPeachTint,
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Quick Setup needed (${perms.grantedCount}/4 permissions active)',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: p.onPeachTint,
                          ),
                        ),
                      ),
                      Icon(
                        Icons.arrow_forward_ios_rounded,
                        size: 14,
                        color: p.onPeachTint,
                      ),
                    ],
                  ),
                ),
              );
            },
            orElse: () => const SizedBox.shrink(),
          ),

          // Hero Card: Productivity Streak / UNIT-00 Neural Link
          StreakBadgeCard(
            summary: streakAsync.value ??
                StreakSummary(
                  currentStreak: 0,
                  longestStreak: 0,
                  todayStat: DailyStatModel.empty(''),
                  last7Days: List.generate(
                    7,
                    (i) => DailyStatModel.empty('2026-12-0${i + 1}'),
                  ),
                ),
            palette: p,
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const StreakGoalsScreen(),
                ),
              );
            },
          ),
          const SizedBox(height: 14),

          // App Blocker / A.T. Field Blocker Status Card
          blockerAsync.when(
            loading: () => const SizedBox.shrink(),
            error: (_, _) => const SizedBox.shrink(),
            data: (cfg) {
              final perms = permissionAsync.value;
              final serviceReady = (perms?.hasUsageAccess ?? false) &&
                  (perms?.hasOverlay ?? false);
              final effectiveActive = cfg.isBlockerActive && serviceReady;

              final enabledSchedules =
                  cfg.schedules.where((s) => s.enabled).toList();
              final scheduleHint = !serviceReady && cfg.isBlockerActive
                  ? 'Tap to enable Usage Access'
                  : (enabledSchedules.isNotEmpty
                      ? 'Next: ${enabledSchedules.first.formattedRange.split(' ').first}'
                      : '${cfg.usageLimitMinutes}m limit');

              return RhythmCard(
                palette: p,
                evaBorderColor: effectiveActive
                    ? RhythmPalette.evaGreen
                    : RhythmPalette.evaLine,
                evaLeftAccent: effectiveActive
                    ? RhythmPalette.evaGreen
                    : RhythmPalette.evaOrange,
                padding: EdgeInsets.all(p.isAnime ? 14 : 16),
                onTap: () {
                  if (!serviceReady) {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const PermissionOnboardingScreen(),
                      ),
                    );
                  } else {
                    ref.read(mainTabProvider.notifier).setTab(3);
                  }
                },
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    if (p.isAnime) ...[
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: RhythmPalette.evaOrangeTint,
                          border: Border.all(
                            color: RhythmPalette.evaOrange,
                            width: 1.5,
                          ),
                        ),
                        child: const Icon(
                          Icons.shield_rounded,
                          size: 20,
                          color: RhythmPalette.onEvaOrangeTint,
                        ),
                      ),
                      const SizedBox(width: 12),
                    ],
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  p.isAnime
                                      ? 'A.T. Field Blocker'
                                      : 'App Blocker: ${effectiveActive ? "On" : "Off"}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                    color: p.onCanvas,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              if (p.isAnime)
                                EvaParallelogramBox(
                                  skew: 5.5,
                                  fillColor: effectiveActive
                                      ? RhythmPalette.evaGreenTint
                                      : RhythmPalette.evaInset,
                                  borderColor: effectiveActive
                                      ? RhythmPalette.evaGreen
                                      : RhythmPalette.evaLine,
                                  tipAccentColor: effectiveActive
                                      ? RhythmPalette.evaOrange
                                      : null,
                                  glow: effectiveActive,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 7,
                                    vertical: 2,
                                  ),
                                  child: Text(
                                    effectiveActive ? 'ACTIVE' : 'STANDBY',
                                    style: TextStyle(
                                      fontFamily: 'monospace',
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: effectiveActive
                                          ? RhythmPalette.onEvaGreenTint
                                          : RhythmPalette.evaMuted,
                                    ),
                                  ),
                                )
                              else
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: effectiveActive
                                        ? p.mintTint
                                        : (cfg.isBlockerActive && !serviceReady
                                            ? p.coralTint
                                            : p.surfaceInset),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    effectiveActive
                                        ? 'Active'
                                        : (cfg.isBlockerActive && !serviceReady
                                            ? 'Needs Setup'
                                            : 'Paused'),
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: effectiveActive
                                          ? p.onMintTint
                                          : (cfg.isBlockerActive &&
                                                  !serviceReady
                                              ? p.onCoralTint
                                              : p.textMuted),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${cfg.blockedPackages.length} apps ${p.isAnime ? "sealed" : "watched"} • $scheduleHint',
                            style: TextStyle(
                              fontSize: 12,
                              color: p.textMuted,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    EvaAdaptiveSwitch(
                      value: effectiveActive,
                      palette: p,
                      activeEvaColor: RhythmPalette.evaOrange,
                      onChanged: (v) {
                        if (v && !serviceReady) {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) =>
                                  const PermissionOnboardingScreen(),
                            ),
                          );
                          return;
                        }
                        ref
                            .read(blockerControllerProvider.notifier)
                            .toggleBlockerActive(v);
                      },
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 14),

          // Quick Focus Banner: Hazard Strip + Chamfered CTA (Evangelion) vs Periwinkle Card (Casual)
          if (p.isAnime)
            EvaChamferBox(
              cut: 8,
              borderColor: RhythmPalette.evaOrange,
              backgroundColor: RhythmPalette.evaCard,
              padding: EdgeInsets.zero,
              child: IntrinsicHeight(
                child: Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        RhythmPalette.evaOrangeTint,
                        RhythmPalette.evaCard,
                      ],
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const EvaHazardStrip(width: 10),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(12, 14, 14, 14),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      pomodoroState.isRunning
                                          ? 'ACTIVE // ${pomodoroState.formattedRemaining}'
                                          : 'DIRECTIVE 01 // FOCUS',
                                      style: const TextStyle(
                                        fontFamily: 'monospace',
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: RhythmPalette.onEvaOrangeTint,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      pomodoroState.isRunning
                                          ? '${pomodoroState.phase.label} Engaged'
                                          : 'Launch ${pomodoroState.focusMinutes}m Sprint',
                                      style: const TextStyle(
                                        fontSize: 17,
                                        fontWeight: FontWeight.w700,
                                        color: RhythmPalette.evaOnCanvas,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 10),
                              EvaChamferButton(
                                label: pomodoroState.isRunning
                                    ? 'HUD'
                                    : 'Engage',
                                icon: pomodoroState.isRunning
                                    ? Icons.timer_rounded
                                    : Icons.play_arrow_rounded,
                                onTap: () async {
                                  if (!pomodoroState.isRunning) {
                                    await ref
                                        .read(pomodoroProvider.notifier)
                                        .start();
                                  }
                                  ref.read(mainTabProvider.notifier).setTab(1);
                                },
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            )
          else
            Container(
              decoration: BoxDecoration(
                color: RhythmPalette.periwinkle,
                borderRadius: BorderRadius.circular(16),
                boxShadow: p.cardShadow,
              ),
              clipBehavior: Clip.antiAlias,
              child: Stack(
                children: [
                  Positioned(
                    right: -24,
                    top: -24,
                    child: Container(
                      width: 96,
                      height: 96,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withValues(alpha: 0.16),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                pomodoroState.isRunning
                                    ? '${pomodoroState.phase.label} Running'
                                    : 'Quick Focus',
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  color: RhythmPalette.onPeriwinkle,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                pomodoroState.isRunning
                                    ? '${pomodoroState.formattedRemaining} remaining'
                                    : 'Pauses distracting apps',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: RhythmPalette.onPeriwinkle,
                                  fontFeatures: [FontFeature.tabularFigures()],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        InkWell(
                          borderRadius: BorderRadius.circular(999),
                          onTap: () async {
                            if (!pomodoroState.isRunning) {
                              await ref.read(pomodoroProvider.notifier).start();
                            }
                            ref.read(mainTabProvider.notifier).setTab(1);
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 9,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  pomodoroState.isRunning
                                      ? Icons.timer_rounded
                                      : Icons.play_arrow_rounded,
                                  size: 18,
                                  color: RhythmPalette.periwinkle,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  pomodoroState.isRunning
                                      ? 'Open Timer'
                                      : 'Start ${pomodoroState.focusMinutes}m Focus',
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF1A1E28),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 14),

          // Compact Telemetry / Quick Insights Pills (Screen Time & Daily Movement)
          Row(
            children: [
              Expanded(
                child: RhythmCard(
                  palette: p,
                  evaLeftAccent: RhythmPalette.evaOrange,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const ScreenTimeAnalyticsScreen(),
                      ),
                    );
                  },
                  child: Row(
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: p.skyTint,
                          shape:
                              p.isAnime ? BoxShape.rectangle : BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.bar_chart_rounded,
                          size: 18,
                          color: p.onSkyTint,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Screen Time',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: p.onCanvas,
                              ),
                            ),
                            Text(
                              p.isAnime ? 'USAGE LOG' : 'Usage & pickups',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: p.isAnime ? 'monospace' : null,
                                fontSize: 11,
                                color: p.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: RhythmCard(
                  palette: p,
                  evaLeftAccent: RhythmPalette.evaGreen,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const DailyStepsScreen(),
                      ),
                    );
                  },
                  child: Row(
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: p.mintTint,
                          shape:
                              p.isAnime ? BoxShape.rectangle : BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.directions_walk_rounded,
                          size: 18,
                          color: p.onMintTint,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Movement',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: p.onCanvas,
                              ),
                            ),
                            Text(
                              '${streakAsync.value?.todayStat.dailySteps ?? 0} steps',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: 'monospace',
                                fontSize: 11,
                                color: p.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // LockIn Start Reminders Quick Card
          RhythmCard(
            palette: p,
            evaLeftAccent: hasActiveReminders
                ? RhythmPalette.evaGreen
                : RhythmPalette.evaOrange,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const RemindersScreen(),
                ),
              );
            },
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: hasActiveReminders ? p.mintTint : p.peachTint,
                    shape: p.isAnime ? BoxShape.rectangle : BoxShape.circle,
                  ),
                  child: Icon(
                    hasActiveReminders
                        ? Icons.notifications_active_rounded
                        : Icons.alarm_add_rounded,
                    size: 18,
                    color: hasActiveReminders ? p.onMintTint : p.onPeachTint,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'LockIn Reminders',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: p.onCanvas,
                        ),
                      ),
                      Text(
                        nextReminder != null
                            ? 'Next: ${nextReminder.reminder.formattedTime} (${nextReminder.reminder.formattedDays})'
                            : (hasActiveReminders
                                ? 'Streak Nudge at ${reminderState!.formattedStreakNudgeTime}'
                                : 'Set daily reminders to start focusing'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: p.isAnime ? 'monospace' : null,
                          fontSize: 11,
                          color: p.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 18,
                  color: p.textMuted,
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // Priority Tasks / Priority Directives
          notesAsync.when(
            loading: () => const SizedBox.shrink(),
            error: (_, _) => const SizedBox.shrink(),
            data: (notesState) {
              final pinnedTasks = notesState.notes
                  .where(
                    (n) => n.isTask && !n.isCompleted && n.isPinnedToPopup,
                  )
                  .toList(growable: false);

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: EdgeInsets.only(bottom: p.isAnime ? 6 : 0),
                    decoration: p.isAnime
                        ? const BoxDecoration(
                            border: Border(
                              bottom: BorderSide(color: RhythmPalette.evaLine),
                            ),
                          )
                        : null,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          p.isAnime ? 'Priority Directives' : 'Priority Tasks',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            color: p.onCanvas,
                          ),
                        ),
                        if (p.isAnime)
                          EvaParallelogramBox(
                            skew: 6.0,
                            fillColor: RhythmPalette.evaOrangeTint,
                            borderColor: RhythmPalette.evaOrange,
                            borderWidth: 1.5,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 4,
                            ),
                            onTap: () =>
                                ref.read(mainTabProvider.notifier).setTab(2),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.push_pin_rounded,
                                  size: 13,
                                  color: RhythmPalette.onEvaOrangeTint,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  '${pinnedTasks.length} PINNED',
                                  style: const TextStyle(
                                    fontFamily: 'monospace',
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: RhythmPalette.onEvaOrangeTint,
                                  ),
                                ),
                              ],
                            ),
                          )
                        else
                          InkWell(
                            borderRadius: BorderRadius.circular(999),
                            onTap: () =>
                                ref.read(mainTabProvider.notifier).setTab(2),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: p.peachTint,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.push_pin_rounded,
                                    size: 13,
                                    color: p.onPeachTint,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    '${pinnedTasks.length} Pinned',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: p.onPeachTint,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (pinnedTasks.isEmpty)
                    RhythmCard(
                      palette: p,
                      padding: const EdgeInsets.all(14),
                      onTap: () =>
                          ref.read(mainTabProvider.notifier).setTab(2),
                      child: Row(
                        children: [
                          Icon(
                            Icons.push_pin_outlined,
                            size: 20,
                            color: p.textMuted,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'No pinned tasks yet. Pin important tasks in Notes to track them here.',
                              style: TextStyle(
                                fontSize: 13,
                                color: p.textMuted,
                              ),
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    Column(
                      children: [
                        for (int i = 0; i < pinnedTasks.length; i++) ...[
                          Builder(
                            builder: (context) {
                              final note = pinnedTasks[i];
                              final category =
                                  notesState.categoryById(note.categoryId);
                              final (catBg, catFg) = category != null
                                  ? _categoryTint(category, p)
                                  : (p.skyTint, p.onSkyTint);
                              final dueText = note.formattedDue;

                              return RhythmCard(
                                palette: p,
                                evaBorderColor: i == 0
                                    ? RhythmPalette.evaOrange
                                    : RhythmPalette.evaLine,
                                evaRightAccent: i == 0
                                    ? RhythmPalette.evaOrange
                                    : RhythmPalette.evaLine,
                                padding: const EdgeInsets.all(12),
                                onTap: () => ref
                                    .read(mainTabProvider.notifier)
                                    .setTab(2),
                                child: Row(
                                  children: [
                                    InkWell(
                                      borderRadius: p.borderRadius(8),
                                      onTap: () => ref
                                          .read(notesProvider.notifier)
                                          .toggleNoteCompleted(note),
                                      child: Container(
                                        width: 20,
                                        height: 20,
                                        alignment: Alignment.center,
                                        decoration: BoxDecoration(
                                          color: p.isAnime
                                              ? RhythmPalette.evaInset
                                              : Colors.transparent,
                                          borderRadius: p.borderRadius(6),
                                          border: Border.all(
                                            color: p.isAnime
                                                ? (i == 0 ||
                                                        note.completedSubtasksCount >
                                                            0
                                                    ? RhythmPalette.evaOrange
                                                    : RhythmPalette.evaLine)
                                                : (note.completedSubtasksCount >
                                                        0
                                                    ? RhythmPalette.periwinkle
                                                        .withValues(alpha: 0.7)
                                                    : p.borderSubtle),
                                            width: p.isAnime ? 1.5 : 2,
                                          ),
                                        ),
                                        child: note.completedSubtasksCount > 0
                                            ? Container(
                                                width: 9,
                                                height: 9,
                                                decoration: BoxDecoration(
                                                  color: p.isAnime
                                                      ? RhythmPalette.evaOrange
                                                      : RhythmPalette.periwinkle
                                                          .withValues(
                                                              alpha: 0.5),
                                                  borderRadius:
                                                      p.borderRadius(2),
                                                ),
                                              )
                                            : null,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            note.title,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 15,
                                              fontWeight: FontWeight.w600,
                                              color: p.onCanvas,
                                            ),
                                          ),
                                          if (category != null ||
                                              note.subtasks.isNotEmpty ||
                                              dueText != null) ...[
                                            const SizedBox(height: 5),
                                            Wrap(
                                              spacing: 6,
                                              runSpacing: 4,
                                              children: [
                                                if (category != null)
                                                  Container(
                                                    padding: const EdgeInsets
                                                        .symmetric(
                                                      horizontal: 8,
                                                      vertical: 2,
                                                    ),
                                                    decoration: BoxDecoration(
                                                      color: catBg,
                                                      borderRadius:
                                                          p.borderRadius(999),
                                                      border: p.isAnime
                                                          ? Border.all(
                                                              color: catFg
                                                                  .withValues(
                                                                alpha: 0.5,
                                                              ),
                                                            )
                                                          : null,
                                                    ),
                                                    child: Text(
                                                      category.name,
                                                      style: TextStyle(
                                                        fontSize: 11,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                        color: catFg,
                                                      ),
                                                    ),
                                                  ),
                                                if (note.subtasks.isNotEmpty)
                                                  Container(
                                                    padding: const EdgeInsets
                                                        .symmetric(
                                                      horizontal: 8,
                                                      vertical: 2,
                                                    ),
                                                    decoration: BoxDecoration(
                                                      color: p.surfaceInset,
                                                      borderRadius:
                                                          p.borderRadius(999),
                                                      border: p.isAnime
                                                          ? Border.all(
                                                              color:
                                                                  RhythmPalette
                                                                      .evaLine,
                                                            )
                                                          : null,
                                                    ),
                                                    child: Text(
                                                      '${note.completedSubtasksCount}/${note.subtasks.length}',
                                                      style: TextStyle(
                                                        fontFamily: 'monospace',
                                                        fontSize: 11,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                        color: p.textMuted,
                                                        fontFeatures: const [
                                                          FontFeature
                                                              .tabularFigures(),
                                                        ],
                                                      ),
                                                    ),
                                                  ),
                                                if (dueText != null)
                                                  Container(
                                                    padding: const EdgeInsets
                                                        .symmetric(
                                                      horizontal: 8,
                                                      vertical: 2,
                                                    ),
                                                    decoration: BoxDecoration(
                                                      color: note.isOverdue
                                                          ? p.coralTint
                                                          : p.surfaceInset,
                                                      borderRadius:
                                                          p.borderRadius(999),
                                                      border: p.isAnime
                                                          ? Border.all(
                                                              color: note
                                                                      .isOverdue
                                                                  ? RhythmPalette
                                                                      .evaRed
                                                                  : RhythmPalette
                                                                      .evaLine,
                                                            )
                                                          : null,
                                                    ),
                                                    child: Text(
                                                      dueText,
                                                      style: TextStyle(
                                                        fontFamily: 'monospace',
                                                        fontSize: 11,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                        color: note.isOverdue
                                                            ? p.onCoralTint
                                                            : p.textMuted,
                                                      ),
                                                    ),
                                                  ),
                                              ],
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Icon(
                                      Icons.push_pin_rounded,
                                      size: 18,
                                      color: p.isAnime
                                          ? RhythmPalette.evaOrange
                                          : RhythmPalette.peach,
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                          if (i < pinnedTasks.length - 1)
                            const SizedBox(height: 8),
                        ],
                      ],
                    ),
                  const SizedBox(height: 18),
                ],
              );
            },
          ),

          // Today's Agenda / Schedule Log
          Container(
            padding: EdgeInsets.only(bottom: p.isAnime ? 6 : 0),
            decoration: p.isAnime
                ? const BoxDecoration(
                    border: Border(
                      bottom: BorderSide(color: RhythmPalette.evaLine),
                    ),
                  )
                : null,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  p.isAnime ? 'Schedule Log' : "Today's Agenda",
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: p.onCanvas,
                  ),
                ),
                InkWell(
                  borderRadius: p.borderRadius(999),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const CalendarScreen(),
                      ),
                    );
                  },
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: p.skyTint,
                      borderRadius: p.borderRadius(999),
                      border: p.isAnime
                          ? Border.all(
                              color: RhythmPalette.evaOrange
                                  .withValues(alpha: 0.7),
                              width: 1.5,
                            )
                          : null,
                    ),
                    child: Text(
                      'Google Calendar',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: p.onSkyTint,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),

          calendarAsync.when(
            loading: () => const Padding(
              padding: EdgeInsets.all(16),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (_, _) => _EmptyAgendaCard(
              palette: p,
              text: 'Tap to open Calendar & Daily Rhythm.',
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const CalendarScreen(),
                  ),
                );
              },
            ),
            data: (calState) {
              if (!calState.hasPermission) {
                return _EmptyAgendaCard(
                  palette: p,
                  text: 'Connect Google Calendar to view your daily rhythm.',
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const CalendarScreen(),
                      ),
                    );
                  },
                );
              }
              final todayEvents = calState.todayEvents;
              if (todayEvents.isEmpty) {
                return _EmptyAgendaCard(
                  palette: p,
                  text:
                      'No scheduled events today. Tap to view timeline or add one!',
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const CalendarScreen(),
                      ),
                    );
                  },
                );
              }

              const barColors = [
                RhythmPalette.sky,
                RhythmPalette.peach,
                RhythmPalette.mint,
              ];

              return Column(
                children: List.generate(
                  todayEvents.length.clamp(0, 4),
                  (index) {
                    final event = todayEvents[index];
                    final barColor = p.isAnime
                        ? RhythmPalette.evaOrange
                        : barColors[index % barColors.length];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: RhythmCard(
                        palette: p,
                        padding: const EdgeInsets.all(12),
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const CalendarScreen(),
                            ),
                          );
                        },
                        child: IntrinsicHeight(
                          child: Row(
                            children: [
                              Container(
                                width: 6,
                                decoration: BoxDecoration(
                                  color: barColor,
                                  borderRadius: p.borderRadius(999),
                                  boxShadow: p.isAnime
                                      ? [
                                          BoxShadow(
                                            color: RhythmPalette.evaOrange
                                                .withValues(alpha: 0.6),
                                            blurRadius: 8,
                                          ),
                                        ]
                                      : null,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      event.formattedTimeRange,
                                      style: TextStyle(
                                        fontFamily: 'monospace',
                                        fontSize: 12,
                                        fontWeight: FontWeight.w500,
                                        color: p.textMuted,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      event.title,
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w600,
                                        color: p.onCanvas,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  (Color, Color) _categoryTint(CategoryModel cat, RhythmPalette p) {
    final lower = cat.name.toLowerCase();
    if (lower.contains('belanja') ||
        cat.colorHex.contains('34D399') ||
        cat.colorHex.contains('5A9987')) {
      return (p.mintTint, p.onMintTint);
    }
    if (lower.contains('ide') ||
        cat.colorHex.contains('FB923C') ||
        cat.colorHex.contains('FBBF24') ||
        cat.colorHex.contains('C49668')) {
      return (p.peachTint, p.onPeachTint);
    }
    if (lower.contains('penting') ||
        cat.colorHex.contains('F87171') ||
        cat.colorHex.contains('C27078')) {
      return (p.coralTint, p.onCoralTint);
    }
    return (p.skyTint, p.onSkyTint);
  }
}

class _EmptyAgendaCard extends StatelessWidget {
  const _EmptyAgendaCard({
    required this.palette,
    required this.text,
    required this.onTap,
  });

  final RhythmPalette palette;
  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return RhythmCard(
      palette: palette,
      onTap: onTap,
      child: Row(
        children: [
          Icon(Icons.event_available_rounded, color: palette.textMuted),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: TextStyle(fontSize: 13, color: palette.textMuted),
            ),
          ),
        ],
      ),
    );
  }
}
