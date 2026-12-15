import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lockinapp/core/native/blocker_bridge.dart';
import 'package:lockinapp/core/theme/app_theme.dart';
import 'package:lockinapp/presentation/providers/analytics_provider.dart';
import 'package:lockinapp/presentation/providers/blocker_provider.dart';
import 'package:lockinapp/presentation/providers/permission_provider.dart';
import 'package:lockinapp/presentation/providers/streak_provider.dart';
import 'package:lockinapp/presentation/providers/theme_provider.dart';
import 'package:lockinapp/presentation/widgets/eva_hud.dart';

class ScreenTimeAnalyticsScreen extends ConsumerStatefulWidget {
  const ScreenTimeAnalyticsScreen({super.key});

  @override
  ConsumerState<ScreenTimeAnalyticsScreen> createState() =>
      _ScreenTimeAnalyticsScreenState();
}

class _ScreenTimeAnalyticsScreenState
    extends ConsumerState<ScreenTimeAnalyticsScreen> {
  int _selectedDays = 1;
  bool _monitoredOnly = false;

  @override
  Widget build(BuildContext context) {
    final themeState = ref.watch(themeProvider);
    final p = context.rhythm(style: themeState.style, accent: themeState.accent);
    final analyticsAsync =
        ref.watch(screenTimeAnalyticsProvider(_selectedDays));
    final blockerConfig = ref.watch(blockerControllerProvider).value;
    final streakGoals = ref.watch(streakGoalsProvider).value;
    final streakSummary = ref.watch(streakProvider).value;
    final blockedPkgs = blockerConfig?.blockedPackages ?? const <String>{};

    return Scaffold(
      backgroundColor: p.canvas,
      body: EvaCrtBackground(
        enabled: p.isAnime,
        child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 36),
          children: [
            // Top App Bar
            if (p.isAnime)
              EvaTacticalHeader(
                telemetryPrefix: '監視記録 // USAGE LOG',
                title: 'Screen Time',
                onBack: () => Navigator.of(context).pop(),
                trailing: Container(
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    color: RhythmPalette.evaCard,
                    border: Border.all(color: RhythmPalette.evaOrange),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _RangePill(
                        label: 'TODAY',
                        selected: _selectedDays == 1,
                        palette: p,
                        onTap: () => setState(() => _selectedDays = 1),
                      ),
                      _RangePill(
                        label: '7D',
                        selected: _selectedDays == 7,
                        palette: p,
                        onTap: () => setState(() => _selectedDays = 7),
                      ),
                    ],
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
                        'Screen Time',
                        style: TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.w700,
                          color: p.onCanvas,
                          letterSpacing: -0.25,
                        ),
                      ),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      color: p.surfaceContainer,
                      borderRadius: BorderRadius.circular(999),
                      border: p.cardBorder,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _RangePill(
                          label: 'Today',
                          selected: _selectedDays == 1,
                          palette: p,
                          onTap: () => setState(() => _selectedDays = 1),
                        ),
                        _RangePill(
                          label: '7 Days',
                          selected: _selectedDays == 7,
                          palette: p,
                          onTap: () => setState(() => _selectedDays = 7),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            const SizedBox(height: 18),

            analyticsAsync.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(48),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (err, _) => RhythmCard(
                palette: p,
                child: Text('Could not load usage analytics: $err'),
              ),
              data: (data) {
                if (!data.hasPermission) {
                  return RhythmCard(
                    palette: p,
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        Icon(
                          Icons.query_stats_rounded,
                          size: 42,
                          color: p.accent,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Usage Access Required',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: p.onCanvas,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Enable Usage Access so LockIn can display your daily screen time and app pickup stats (100% offline).',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 13, color: p.textMuted),
                        ),
                        const SizedBox(height: 14),
                        FilledButton(
                          onPressed: () {
                            ref
                                .read(permissionControllerProvider.notifier)
                                .openUsageAccessSettings();
                          },
                          child: const Text('Enable Usage Access'),
                        ),
                      ],
                    ),
                  );
                }

                final socialMs = data.apps
                    .where((a) => blockedPkgs.contains(a.packageName))
                    .fold<int>(0, (sum, a) => sum + a.totalMs);
                final socialMinutes = (socialMs / 60000).round();
                final socialCap = streakGoals?.maxSocialMediaMinutes ?? 60;
                final socialProgress =
                    socialCap > 0 ? (socialMinutes / socialCap).clamp(0.0, 1.0) : 0.0;

                // Comparison vs yesterday (for Today mode)
                final diffPct = (_selectedDays == 1 && data.yesterdayTotalMs > 0)
                    ? (((data.totalMs - data.yesterdayTotalMs) /
                                data.yesterdayTotalMs) *
                            100)
                        .round()
                    : null;

                // Most Opened app
                AppUsageItem? mostOpened;
                for (final app in data.apps) {
                  if (mostOpened == null ||
                      app.launchCount > mostOpened.launchCount) {
                    mostOpened = app;
                  }
                }

                final focusMinutesToday =
                    streakSummary?.todayStat.totalFocusMinutes ?? 0;

                final displayedApps = _monitoredOnly
                    ? data.apps
                        .where((a) => blockedPkgs.contains(a.packageName))
                        .toList(growable: false)
                    : data.apps;
                final maxAppMs = displayedApps.isNotEmpty
                    ? displayedApps.first.totalMs.clamp(1, 1 << 30)
                    : 1;

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Hero Summary Card
                    RhythmCard(
                      palette: p,
                      borderRadius: 22,
                      evaChamfer: 14,
                      evaBorderColor: RhythmPalette.evaOrange,
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      _selectedDays == 1
                                          ? 'Total Screen Time Today'
                                          : 'Total Screen Time (7 Days)',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: p.textMuted,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      _formatDuration(data.totalMinutes),
                                      style: TextStyle(
                                        fontSize: 30,
                                        fontWeight: FontWeight.w700,
                                        color: p.onCanvas,
                                        fontFeatures: const [
                                          FontFeature.tabularFigures(),
                                        ],
                                      ),
                                    ),
                                    if (diffPct != null) ...[
                                      const SizedBox(height: 6),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 3,
                                        ),
                                        decoration: BoxDecoration(
                                          color: diffPct <= 0
                                              ? p.mintTint
                                              : p.coralTint,
                                          borderRadius:
                                              BorderRadius.circular(999),
                                        ),
                                        child: Text(
                                          diffPct <= 0
                                              ? '↓ ${diffPct.abs()}% vs yesterday'
                                              : '↑ $diffPct% vs yesterday',
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                            color: diffPct <= 0
                                                ? p.onMintTint
                                                : p.onCoralTint,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              const SizedBox(width: 12),
                              Column(
                                children: [
                                  SizedBox(
                                    width: 74,
                                    height: 74,
                                    child: Stack(
                                      alignment: Alignment.center,
                                      children: [
                                        CircularProgressIndicator(
                                          value: socialProgress,
                                          strokeWidth: 7,
                                          backgroundColor: p.surfaceInset,
                                          color: socialMinutes > socialCap
                                              ? RhythmPalette.coral
                                              : RhythmPalette.peach,
                                          strokeCap: StrokeCap.round,
                                        ),
                                        Text(
                                          '$socialMinutes/${socialCap}m',
                                          style: TextStyle(
                                            fontFamily: 'monospace',
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                            color: p.onCanvas,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Social Limit',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: p.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          if (data.dailyTotals.isNotEmpty) ...[
                            const SizedBox(height: 18),
                            Divider(color: p.surfaceInset, height: 1),
                            const SizedBox(height: 14),
                            _WeeklyBarChart(
                              points: data.dailyTotals,
                              palette: p,
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Quick Metric Row
                    Row(
                      children: [
                        Expanded(
                          child: RhythmCard(
                            palette: p,
                            padding: const EdgeInsets.all(12),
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
                                    Icons.touch_app_rounded,
                                    size: 19,
                                    color: p.onSkyTint,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Most Opened',
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: p.textMuted,
                                        ),
                                      ),
                                      Text(
                                        mostOpened != null
                                            ? '${mostOpened.appName} • ${mostOpened.launchCount}x'
                                            : 'No data yet',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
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
                        const SizedBox(width: 10),
                        Expanded(
                          child: RhythmCard(
                            palette: p,
                            padding: const EdgeInsets.all(12),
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
                                    Icons.shield_rounded,
                                    size: 19,
                                    color: p.onMintTint,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Focus Saved',
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: p.textMuted,
                                        ),
                                      ),
                                      Text(
                                        '${_formatDuration(focusMinutesToday)} saved',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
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
                      ],
                    ),
                    const SizedBox(height: 18),

                    // Most Used Apps Header
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Most Used Apps',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: p.onCanvas,
                          ),
                        ),
                        InkWell(
                          borderRadius: BorderRadius.circular(999),
                          onTap: () =>
                              setState(() => _monitoredOnly = !_monitoredOnly),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: _monitoredOnly
                                  ? RhythmPalette.periwinkle
                                  : p.periwinkleTint,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              'Monitored Only',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: _monitoredOnly
                                    ? RhythmPalette.onPeriwinkle
                                    : p.onPeriwinkleTint,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),

                    if (displayedApps.isEmpty)
                      RhythmCard(
                        palette: p,
                        child: Center(
                          child: Text(
                            _monitoredOnly
                                ? 'No usage recorded for monitored apps yet.'
                                : 'No app usage recorded in this period.',
                            style: TextStyle(fontSize: 13, color: p.textMuted),
                          ),
                        ),
                      )
                    else
                      ...displayedApps.map((app) {
                        final isMonitored =
                            blockedPkgs.contains(app.packageName);
                        final fraction =
                            (app.totalMs / maxAppMs).clamp(0.06, 1.0);
                        final barColor = isMonitored
                            ? RhythmPalette.coral
                            : RhythmPalette.sky;
                        final badgeBg =
                            isMonitored ? p.coralTint : p.skyTint;
                        final badgeFg =
                            isMonitored ? p.onCoralTint : p.onSkyTint;
                        final initials = _initials(app.appName);

                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: RhythmCard(
                            palette: p,
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      width: 40,
                                      height: 40,
                                      decoration: BoxDecoration(
                                        color: badgeBg,
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      alignment: Alignment.center,
                                      child: Text(
                                        initials,
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w700,
                                          color: badgeFg,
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
                                            app.appName,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w700,
                                              color: p.onCanvas,
                                            ),
                                          ),
                                          Text(
                                            '${app.launchCount} pickup${app.launchCount == 1 ? '' : 's'}${isMonitored ? ' • Monitored' : ''}',
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: p.textMuted,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Text(
                                      _formatDuration(app.totalMinutes),
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w700,
                                        color: p.onCanvas,
                                        fontFeatures: const [
                                          FontFeature.tabularFigures(),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(999),
                                  child: LinearProgressIndicator(
                                    value: fraction,
                                    minHeight: 6,
                                    backgroundColor: p.surfaceInset,
                                    color: barColor,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }),
                  ],
                );
              },
            ),
          ],
        ),
        ),
      ),
    );
  }

  String _formatDuration(int totalMinutes) {
    if (totalMinutes < 60) return '${totalMinutes}m';
    final h = totalMinutes ~/ 60;
    final m = totalMinutes % 60;
    return m > 0 ? '${h}h ${m}m' : '${h}h';
  }

  String _initials(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return '?';
    final parts = trimmed.split(RegExp(r'\s+'));
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return trimmed.substring(0, trimmed.length >= 2 ? 2 : 1).toUpperCase();
  }
}

class _RangePill extends StatelessWidget {
  const _RangePill({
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
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: selected ? activeBg : Colors.transparent,
          borderRadius: palette.borderRadius(999),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: isEva ? 'monospace' : null,
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: selected ? activeFg : palette.textMuted,
          ),
        ),
      ),
    );
  }
}

class _WeeklyBarChart extends StatelessWidget {
  const _WeeklyBarChart({
    required this.points,
    required this.palette,
  });

  final List<DailyScreenTimePoint> points;
  final RhythmPalette palette;

  @override
  Widget build(BuildContext context) {
    final maxMin = points.fold<int>(
      60,
      (prev, e) => e.totalMinutes > prev ? e.totalMinutes : prev,
    );

    return SizedBox(
      height: 100,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: List.generate(points.length, (i) {
          final pt = points[i];
          final isToday = i == points.length - 1;
          final heightRatio = (pt.totalMinutes / maxMin).clamp(0.08, 1.0);
          return Column(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Container(
                width: 16,
                height: 72 * heightRatio,
                decoration: BoxDecoration(
                  color: isToday
                      ? RhythmPalette.coral
                      : RhythmPalette.periwinkle.withValues(alpha: 0.72),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                pt.dayLabel,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: isToday ? FontWeight.w700 : FontWeight.w500,
                  color: isToday ? RhythmPalette.coral : palette.textMuted,
                ),
              ),
            ],
          );
        }),
      ),
    );
  }
}
