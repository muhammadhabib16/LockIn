import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lockinapp/core/theme/app_theme.dart';
import 'package:lockinapp/presentation/providers/blocker_provider.dart';
import 'package:lockinapp/presentation/providers/notes_provider.dart';
import 'package:lockinapp/presentation/providers/pomodoro_provider.dart';
import 'package:lockinapp/presentation/providers/streak_provider.dart';
import 'package:lockinapp/presentation/providers/theme_provider.dart';
import 'package:lockinapp/presentation/widgets/eva_hud.dart';

class HomeWidgetsScreen extends ConsumerWidget {
  const HomeWidgetsScreen({super.key});

  static const List<String> _dayLetters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeState = ref.watch(themeProvider);
    final p = context.rhythm(style: themeState.style, accent: themeState.accent);
    final streak = ref.watch(streakProvider).value;
    final blocker = ref.watch(blockerControllerProvider).value;
    final notesState = ref.watch(notesProvider).value;
    final pomodoro = ref.watch(pomodoroProvider);

    final pinnedTasks = (notesState?.notes ?? const [])
        .where((n) => n.isTask && !n.isCompleted && n.isPinnedToPopup)
        .take(3)
        .toList(growable: false);
    final blockerOn = blocker?.isBlockerActive ?? false;

    return Scaffold(
      backgroundColor: p.canvas,
      body: EvaCrtBackground(
        enabled: p.isAnime,
        child: Container(
          decoration: p.isAnime
              ? null
              : BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [p.periwinkleTint, p.canvas, p.mintTint],
                  ),
                ),
          child: SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 36),
              children: [
                // Header
                if (p.isAnime)
                  EvaTacticalHeader(
                    telemetryPrefix: '端末表示 // WIDGETS',
                    title: 'Home Widgets',
                    onBack: () => Navigator.of(context).pop(),
                    trailing: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: RhythmPalette.evaCard,
                        border: Border.all(color: RhythmPalette.evaOrange),
                      ),
                      child: const Text(
                        '4×2 HUD',
                        style: TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: RhythmPalette.evaOrange,
                        ),
                      ),
                    ),
                  )
                else
                  Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    InkWell(
                      borderRadius: BorderRadius.circular(999),
                      onTap: () => Navigator.of(context).pop(),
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
                          Icons.arrow_back_rounded,
                          size: 20,
                          color: p.onCanvas,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Home Widgets',
                          style: TextStyle(
                            fontSize: 21,
                            fontWeight: FontWeight.w700,
                            color: p.onCanvas,
                            letterSpacing: -0.25,
                          ),
                        ),
                        Text(
                          'Android 4×2 Launcher Previews',
                          style: TextStyle(fontSize: 12, color: p.textMuted),
                        ),
                      ],
                    ),
                  ],
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: p.surfaceContainer,
                    borderRadius: BorderRadius.circular(999),
                    border: p.cardBorder,
                  ),
                  child: Text(
                    '4×2',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: p.textMuted,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),

            // Widget 1 — Streak & Quick Focus
            Text(
              p.isAnime
                  ? '|| WIDGET 01 — SYNC STREAK & FOCUS ||'
                  : 'Widget 1 — Streak & Quick Focus',
              style: TextStyle(
                fontFamily: p.isAnime ? 'monospace' : null,
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: p.isAnime ? RhythmPalette.evaOrange : p.textMuted,
              ),
            ),
            const SizedBox(height: 8),
            RhythmCard(
              palette: p,
              borderRadius: 22,
              evaChamfer: 14,
              evaBorderColor: RhythmPalette.evaOrange,
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: p.peachTint,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.local_fire_department_rounded,
                              size: 20,
                              color: RhythmPalette.peach,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            '${streak?.currentStreak ?? 0} Days',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: p.onCanvas,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: blockerOn ? p.mintTint : p.surfaceInset,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          blockerOn ? 'Blocker On' : 'Blocker Off',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: blockerOn ? p.onMintTint : p.textMuted,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: List.generate(7, (i) {
                      final days = streak?.last7Days ?? const [];
                      final met = i < days.length && days[i].isStreakMet;
                      return Column(
                        children: [
                          Container(
                            width: 24,
                            height: 24,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: met ? RhythmPalette.mint : p.surfaceInset,
                            ),
                            child: met
                                ? const Icon(
                                    Icons.check_rounded,
                                    size: 14,
                                    color: RhythmPalette.onMint,
                                  )
                                : null,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _dayLetters[i],
                            style: TextStyle(fontSize: 11, color: p.textMuted),
                          ),
                        ],
                      );
                    }),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      color: RhythmPalette.periwinkle,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.play_arrow_rounded,
                          size: 18,
                          color: RhythmPalette.onPeriwinkle,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Start ${pomodoro.focusMinutes}m Focus',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: RhythmPalette.onPeriwinkle,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Widget 2 — Priority Tasks
            Text(
              p.isAnime
                  ? '|| WIDGET 02 — PRIORITY DIRECTIVES ||'
                  : 'Widget 2 — Priority Tasks',
              style: TextStyle(
                fontFamily: p.isAnime ? 'monospace' : null,
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: p.isAnime ? RhythmPalette.evaOrange : p.textMuted,
              ),
            ),
            const SizedBox(height: 8),
            RhythmCard(
              palette: p,
              borderRadius: 22,
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Text(
                            'Priority Tasks',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: p.onCanvas,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: p.peachTint,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              '${pinnedTasks.length} Pinned',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: p.onPeachTint,
                              ),
                            ),
                          ),
                        ],
                      ),
                      Container(
                        width: 30,
                        height: 30,
                        decoration: const BoxDecoration(
                          color: RhythmPalette.periwinkle,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.add_rounded,
                          size: 18,
                          color: RhythmPalette.onPeriwinkle,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (pinnedTasks.isEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: p.surfaceInset,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(
                        'Pin tasks in Notes to show them on your home screen widget.',
                        style: TextStyle(fontSize: 12, color: p.textMuted),
                      ),
                    )
                  else
                    ...pinnedTasks.map(
                      (task) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 9,
                          ),
                          decoration: BoxDecoration(
                            color: p.surfaceInset,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 16,
                                height: 16,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(4),
                                  border: Border.all(
                                    color: task.isOverdue
                                        ? RhythmPalette.coral
                                        : RhythmPalette.periwinkle,
                                    width: 1.5,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  task.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: p.onCanvas,
                                  ),
                                ),
                              ),
                              if (task.formattedDue != null) ...[
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: task.isOverdue
                                        ? p.coralTint
                                        : p.peachTint,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    task.isOverdue
                                        ? 'Overdue'
                                        : task.formattedDue!,
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                      color: task.isOverdue
                                          ? p.onCoralTint
                                          : p.onPeachTint,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // How to add tip card
            RhythmCard(
              palette: p,
              backgroundColor: p.skyTint,
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Icon(Icons.widgets_rounded, size: 22, color: p.onSkyTint),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'To add on Android: long-press your home screen → tap Widgets → find LockIn.',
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
          ],
        ),
        ),
        ),
      ),
    );
  }
}
