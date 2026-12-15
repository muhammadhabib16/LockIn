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
import 'package:lockinapp/presentation/providers/streak_provider.dart';
import 'package:lockinapp/presentation/providers/theme_provider.dart';
import 'package:lockinapp/presentation/screens/calendar_screen.dart';
import 'package:lockinapp/presentation/screens/daily_steps_screen.dart';
import 'package:lockinapp/presentation/screens/main_shell_screen.dart';
import 'package:lockinapp/presentation/screens/permission_onboarding_screen.dart';
import 'package:lockinapp/presentation/screens/screen_time_analytics_screen.dart';
import 'package:lockinapp/presentation/screens/streak_goals_screen.dart';
import 'package:lockinapp/presentation/screens/theme_settings_screen.dart';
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

    final now = DateTime.now();
    final dateSubtitle =
        '${_weekdays[now.weekday - 1]}, ${_months[now.month - 1]} ${now.day}, ${now.year}';

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 120),
        children: [
          // Top Header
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
                        color: p.isAnime ? p.sakuraTint : p.surfaceContainer,
                        borderRadius: BorderRadius.circular(999),
                        border: p.cardBorder,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            p.isAnime
                                ? Icons.auto_awesome_rounded
                                : (p.isDark
                                    ? Icons.dark_mode_rounded
                                    : Icons.light_mode_rounded),
                            size: 15,
                            color: p.isAnime
                                ? p.onSakuraTint
                                : (p.isDark
                                    ? RhythmPalette.periwinkle
                                    : RhythmPalette.peach),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            p.isAnime ? 'Anime' : 'Theme',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color:
                                  p.isAnime ? p.onSakuraTint : p.onCanvas,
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

          // Gentle Permission Setup Banner (hanya tampil jika izin inti belum lengkap)
          permissionAsync.maybeWhen(
            data: (perms) {
              if (perms.allCriticalGranted) return const SizedBox.shrink();
              return Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: RhythmCard(
                  palette: p,
                  backgroundColor: p.peachTint,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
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

          // Hero Card: Productivity Streak (tap to customize Daily Streak Goals)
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
          const SizedBox(height: 16),

          // App Blocker Status Card
          blockerAsync.when(
            loading: () => const SizedBox.shrink(),
            error: (_, _) => const SizedBox.shrink(),
            data: (cfg) {
              final perms = permissionAsync.value;
              final serviceReady =
                  (perms?.hasUsageAccess ?? false) && (perms?.hasOverlay ?? false);
              final effectiveActive = cfg.isBlockerActive && serviceReady;

              final enabledSchedules =
                  cfg.schedules.where((s) => s.enabled).toList();
              final scheduleHint = !serviceReady && cfg.isBlockerActive
                  ? 'Tap to enable Usage Access'
                  : (enabledSchedules.isNotEmpty
                      ? 'Next: ${enabledSchedules.first.formattedRange.split(' ').first} ${enabledSchedules.first.name}'
                      : '${cfg.usageLimitMinutes}m limit • ${cfg.cooldownDurationMinutes}m cooldown');

              return RhythmCard(
                palette: p,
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
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                'App Blocker: ${effectiveActive ? "On" : "Off"}',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: p.onCanvas,
                                ),
                              ),
                              const SizedBox(width: 8),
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
                                    fontWeight: FontWeight.w600,
                                    color: effectiveActive
                                        ? p.onMintTint
                                        : (cfg.isBlockerActive && !serviceReady
                                            ? p.onCoralTint
                                            : p.textMuted),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${cfg.blockedPackages.length} apps watched • $scheduleHint',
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
                    Switch(
                      value: effectiveActive,
                      onChanged: (v) {
                        if (v && !serviceReady) {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const PermissionOnboardingScreen(),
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
          const SizedBox(height: 16),

          // Quick Focus Banner
          Container(
            decoration: BoxDecoration(
              color: RhythmPalette.periwinkle,
              borderRadius: BorderRadius.circular(20),
              border: p.isAnime
                  ? Border.all(color: p.inkOutline, width: 2)
                  : null,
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
                      color: Colors.white.withValues(alpha: 0.18),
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
                                fontWeight: FontWeight.w700,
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
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(999),
                            border: p.isAnime
                                ? Border.all(
                                    color: const Color(0xFF2D3248),
                                    width: 2,
                                  )
                                : null,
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
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF1F2430),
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
          const SizedBox(height: 16),

          // Quick Insights Row: Screen Time & Daily Movement
          Row(
            children: [
              Expanded(
                child: RhythmCard(
                  palette: p,
                  padding: const EdgeInsets.all(12),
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
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: p.skyTint,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.bar_chart_rounded,
                          size: 20,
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
                                fontWeight: FontWeight.w700,
                                color: p.onCanvas,
                              ),
                            ),
                            Text(
                              'Usage & pickups',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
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
                  padding: const EdgeInsets.all(12),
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
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: p.mintTint,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.directions_walk_rounded,
                          size: 20,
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
                                fontWeight: FontWeight.w700,
                                color: p.onCanvas,
                              ),
                            ),
                            Text(
                              '${streakAsync.value?.todayStat.dailySteps ?? 0} steps',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11,
                                color: p.textMuted,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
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
          const SizedBox(height: 20),

          // Pinned Priority Tasks & Notes (from code.html)
          notesAsync.when(
            loading: () => const SizedBox.shrink(),
            error: (_, _) => const SizedBox.shrink(),
            data: (notesState) {
              final pinnedTasks = notesState.notes
                  .where((n) => !n.isCompleted && n.isPinnedToPopup)
                  .toList(growable: false);

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Priority Tasks',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: p.onCanvas,
                        ),
                      ),
                      InkWell(
                        borderRadius: BorderRadius.circular(999),
                        onTap: () =>
                            ref.read(mainTabProvider.notifier).setTab(2),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: p.peachTint,
                            borderRadius: BorderRadius.circular(999),
                            border: p.isAnime
                                ? Border.all(color: p.inkOutline, width: 1.2)
                                : null,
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
                  const SizedBox(height: 12),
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
                                padding: const EdgeInsets.all(12),
                                onTap: () => ref
                                    .read(mainTabProvider.notifier)
                                    .setTab(2),
                                child: Row(
                                  children: [
                                    InkWell(
                                      borderRadius: BorderRadius.circular(8),
                                      onTap: () => ref
                                          .read(notesProvider.notifier)
                                          .toggleNoteCompleted(note),
                                      child: Container(
                                        width: 22,
                                        height: 22,
                                        decoration: BoxDecoration(
                                          color: Colors.transparent,
                                          borderRadius:
                                              BorderRadius.circular(7),
                                          border: Border.all(
                                            color: p.isAnime
                                                ? p.inkOutline
                                                : p.borderSubtle,
                                            width: 2,
                                          ),
                                        ),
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
                                                          BorderRadius.circular(
                                                        999,
                                                      ),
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
                                                          : (note.isDueToday
                                                              ? p.peachTint
                                                              : p.surfaceInset),
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                        999,
                                                      ),
                                                    ),
                                                    child: Row(
                                                      mainAxisSize:
                                                          MainAxisSize.min,
                                                      children: [
                                                        Icon(
                                                          Icons
                                                              .schedule_rounded,
                                                          size: 11,
                                                          color: note.isOverdue
                                                              ? p.onCoralTint
                                                              : (note.isDueToday
                                                                  ? p.onPeachTint
                                                                  : p.textMuted),
                                                        ),
                                                        const SizedBox(
                                                          width: 3,
                                                        ),
                                                        Text(
                                                          dueText,
                                                          style: TextStyle(
                                                            fontSize: 11,
                                                            fontWeight:
                                                                FontWeight.w600,
                                                            color: note
                                                                    .isOverdue
                                                                ? p.onCoralTint
                                                                : (note.isDueToday
                                                                    ? p.onPeachTint
                                                                    : p.textMuted),
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                              ],
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    const Icon(
                                      Icons.push_pin_rounded,
                                      size: 18,
                                      color: RhythmPalette.peach,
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
                  const SizedBox(height: 20),
                ],
              );
            },
          ),

          // Today's Agenda (Google Calendar)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                "Today's Agenda",
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: p.onCanvas,
                ),
              ),
              InkWell(
                borderRadius: BorderRadius.circular(999),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const CalendarScreen(),
                    ),
                  );
                },
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: p.skyTint,
                    borderRadius: BorderRadius.circular(999),
                    border: p.isAnime
                        ? Border.all(color: p.inkOutline, width: 1.2)
                        : null,
                  ),
                  child: Text(
                    'Google Calendar →',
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
          const SizedBox(height: 12),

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
                  text: 'No scheduled events today. Tap to view timeline or add one!',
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
                    final barColor = barColors[index % barColors.length];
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
                                width: 5,
                                decoration: BoxDecoration(
                                  color: barColor,
                                  borderRadius: BorderRadius.circular(999),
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
                                        fontSize: 12,
                                        fontWeight: FontWeight.w500,
                                        color: p.textMuted,
                                        fontFeatures: const [
                                          FontFeature.tabularFigures(),
                                        ],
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
    if (lower.contains('belanja') || cat.colorHex.contains('34D399')) {
      return (p.mintTint, p.onMintTint);
    }
    if (lower.contains('ide') ||
        cat.colorHex.contains('FB923C') ||
        cat.colorHex.contains('FBBF24')) {
      return (p.peachTint, p.onPeachTint);
    }
    if (lower.contains('penting') || cat.colorHex.contains('F87171')) {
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
