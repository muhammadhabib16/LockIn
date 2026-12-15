import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lockinapp/core/theme/app_theme.dart';
import 'package:lockinapp/presentation/providers/theme_provider.dart';
import 'package:lockinapp/presentation/providers/wellness_provider.dart';
import 'package:lockinapp/presentation/widgets/eva_hud.dart';

class DailyStepsScreen extends ConsumerWidget {
  const DailyStepsScreen({super.key});

  static const List<String> _dayLetters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeState = ref.watch(themeProvider);
    final p = context.rhythm(style: themeState.style, accent: themeState.accent);
    final wellnessAsync = ref.watch(wellnessProvider);
    final notifier = ref.read(wellnessProvider.notifier);

    return Scaffold(
      backgroundColor: p.canvas,
      body: EvaCrtBackground(
        enabled: p.isAnime,
        child: SafeArea(
        child: wellnessAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, _) => Center(child: Text('Error loading steps: $err')),
          data: (w) {
            final maxSteps = w.last7Days.fold<int>(
              w.stepGoal,
              (prev, d) => d.dailySteps > prev ? d.dailySteps : prev,
            );

            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 36),
              children: [
                // Top App Bar
                if (p.isAnime)
                  EvaTacticalHeader(
                    telemetryPrefix: '生体活動 // BIOMETRICS',
                    title: 'Daily Movement',
                    accentColor: RhythmPalette.evaGreen,
                    onBack: () => Navigator.of(context).pop(),
                    trailing: InkWell(
                      onTap: w.hasPermission
                          ? notifier.refresh
                          : notifier.requestPermission,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: RhythmPalette.evaGreenTint,
                          border: Border.all(color: RhythmPalette.evaGreen),
                        ),
                        child: Text(
                          w.hasPermission ? 'HEALTH SYNC ✓' : 'CONNECT',
                          style: const TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: RhythmPalette.onEvaGreenTint,
                          ),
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
                          Text(
                            'Daily Movement',
                            style: TextStyle(
                              fontSize: 21,
                              fontWeight: FontWeight.w700,
                              color: p.onCanvas,
                              letterSpacing: -0.25,
                            ),
                          ),
                        ],
                      ),
                      InkWell(
                        borderRadius: BorderRadius.circular(999),
                        onTap: w.hasPermission
                            ? notifier.refresh
                            : notifier.requestPermission,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: w.hasPermission ? p.mintTint : p.peachTint,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                w.hasPermission ? 'Health Connect' : 'Connect',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: w.hasPermission
                                      ? p.onMintTint
                                      : p.onPeachTint,
                                ),
                              ),
                              const SizedBox(width: 4),
                              Icon(
                                w.hasPermission
                                    ? Icons.check_rounded
                                    : Icons.sensors_rounded,
                                size: 13,
                                color: w.hasPermission
                                    ? p.onMintTint
                                    : p.onPeachTint,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                const SizedBox(height: 18),

                // Hero Steps Progress Card
                RhythmCard(
                  palette: p,
                  borderRadius: 22,
                  evaChamfer: 14,
                  evaBorderColor: RhythmPalette.evaGreen,
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      SizedBox(
                        width: 186,
                        height: 186,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            SizedBox(
                              width: 186,
                              height: 186,
                              child: CircularProgressIndicator(
                                value: w.progress,
                                strokeWidth: 12,
                                backgroundColor: p.surfaceInset,
                                color: RhythmPalette.mint,
                                strokeCap: StrokeCap.round,
                              ),
                            ),
                            Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.directions_walk_rounded,
                                  size: 24,
                                  color: RhythmPalette.mint,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  _formatNumber(w.todaySteps),
                                  style: TextStyle(
                                    fontSize: 30,
                                    fontWeight: FontWeight.w700,
                                    color: p.onCanvas,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                                Text(
                                  '/ ${_formatNumber(w.stepGoal)} steps goal',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: p.textMuted,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: p.mintTint,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    '${w.percent}% reached',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: p.onMintTint,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                      Divider(color: p.surfaceInset, height: 1),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: _MiniStat(
                              value: '${w.distanceKm.toStringAsFixed(1)} km',
                              label: 'Distance',
                              palette: p,
                            ),
                          ),
                          Container(
                            width: 1,
                            height: 30,
                            color: p.surfaceInset,
                          ),
                          Expanded(
                            child: _MiniStat(
                              value: '${w.activeKcal} kcal',
                              label: 'Active',
                              palette: p,
                            ),
                          ),
                          Container(
                            width: 1,
                            height: 30,
                            color: p.surfaceInset,
                          ),
                          Expanded(
                            child: _MiniStat(
                              value: '${w.walkingMinutes}m',
                              label: 'Walking',
                              palette: p,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      // Quick manual log buttons (handy for smartwatch sync / testing)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          _QuickStepChip(
                            label: '+500 steps',
                            palette: p,
                            onTap: () => notifier.addManualSteps(500),
                          ),
                          const SizedBox(width: 8),
                          _QuickStepChip(
                            label: '+1,000 steps',
                            palette: p,
                            onTap: () => notifier.addManualSteps(1000),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // Weekly Steps Trend Card
                RhythmCard(
                  palette: p,
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Last 7 Days',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: p.onCanvas,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: p.mintTint,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              '${w.daysHitGoal}/7 days hit goal',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: p.onMintTint,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        height: 98,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: List.generate(w.last7Days.length, (i) {
                            final day = w.last7Days[i];
                            final hit = day.dailySteps >= w.stepGoal;
                            final ratio = maxSteps > 0
                                ? (day.dailySteps / maxSteps).clamp(0.1, 1.0)
                                : 0.1;
                            final weekdayIdx = _weekdayIndex(day.dateKey);
                            return Column(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                Container(
                                  width: 16,
                                  height: 70 * ratio,
                                  decoration: BoxDecoration(
                                    color: hit
                                        ? RhythmPalette.mint
                                        : p.surfaceInset,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  _dayLetters[weekdayIdx],
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: p.textMuted,
                                  ),
                                ),
                              ],
                            );
                          }),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // Digital vs Physical Balance Banner
                RhythmCard(
                  palette: p,
                  borderRadius: 22,
                  evaLeftAccent: RhythmPalette.evaOrange,
                  backgroundColor: p.peachTint,
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: const BoxDecoration(
                          color: RhythmPalette.peach,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.self_improvement_rounded,
                          size: 22,
                          color: RhythmPalette.onPeach,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Digital vs Physical Balance',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: p.onPeachTint,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              w.todaySteps >= w.stepGoal
                                  ? 'Awesome balance today! ${w.todayFocusMinutes}m focused + ${_formatNumber(w.todaySteps)} steps reached!'
                                  : '${w.todayFocusMinutes}m focused + ${_formatNumber(w.todaySteps)} steps so far. Take a short 10m walk after your next Pomodoro!',
                              style: TextStyle(
                                fontSize: 13,
                                color: p.onPeachTint,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
        ),
      ),
    );
  }

  int _weekdayIndex(String dateKey) {
    final parts = dateKey.split('-');
    if (parts.length != 3) return 0;
    final y = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    final d = int.tryParse(parts[2]);
    if (y == null || m == null || d == null) return 0;
    return (DateTime(y, m, d).weekday - 1).clamp(0, 6);
  }

  String _formatNumber(int n) {
    final s = n.toString();
    final buf = StringBuffer();
    for (int i = 0; i < s.length; i++) {
      final posFromEnd = s.length - i;
      buf.write(s[i]);
      if (posFromEnd > 1 && posFromEnd % 3 == 1) {
        buf.write(',');
      }
    }
    return buf.toString();
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({
    required this.value,
    required this.label,
    required this.palette,
  });

  final String value;
  final String label;
  final RhythmPalette palette;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: palette.onCanvas,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: TextStyle(fontSize: 11, color: palette.textMuted),
        ),
      ],
    );
  }
}

class _QuickStepChip extends StatelessWidget {
  const _QuickStepChip({
    required this.label,
    required this.palette,
    required this.onTap,
  });

  final String label;
  final RhythmPalette palette;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: palette.surfaceInset,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: palette.onCanvas,
          ),
        ),
      ),
    );
  }
}
