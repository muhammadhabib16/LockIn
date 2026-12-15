import 'package:flutter/material.dart';
import 'package:lockinapp/core/theme/app_theme.dart';
import 'package:lockinapp/data/models/daily_stat_model.dart';

class StreakBadgeCard extends StatelessWidget {
  const StreakBadgeCard({
    super.key,
    required this.summary,
    required this.palette,
    this.onTap,
  });

  final StreakSummary summary;
  final RhythmPalette palette;
  final VoidCallback? onTap;

  static const List<String> _dayLabels = [
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];

  @override
  Widget build(BuildContext context) {
    final endGradientColor =
        palette.isAnime ? palette.sakuraTint : palette.peachTint;

    return RhythmCard(
      palette: palette,
      onTap: onTap,
      padding: const EdgeInsets.all(18),
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          palette.mintTint,
          palette.surfaceContainer,
          endGradientColor,
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    if (palette.isAnime)
                      Container(
                        width: 54,
                        height: 54,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: palette.surfaceContainer,
                          border:
                              Border.all(color: palette.inkOutline, width: 2),
                        ),
                        child: ClipOval(
                          child: Image.asset(
                            'assets/images/chibi_mascot.png',
                            fit: BoxFit.cover,
                          ),
                        ),
                      )
                    else
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: palette.surfaceContainer,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.05),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.local_fire_department_rounded,
                          color: RhythmPalette.peach,
                          size: 26,
                        ),
                      ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${summary.currentStreak} Days Streak',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: palette.onCanvas,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Best: ${summary.longestStreak} Days',
                            style: TextStyle(
                              fontSize: 12,
                              color: palette.textMuted,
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
              if (palette.isAnime)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: RhythmPalette.mint,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: palette.inkOutline, width: 1.5),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.star_rounded,
                        size: 14,
                        color: RhythmPalette.onMint,
                      ),
                      SizedBox(width: 3),
                      Text(
                        'Nice!',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: RhythmPalette.onMint,
                        ),
                      ),
                    ],
                  ),
                )
              else
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                  decoration: BoxDecoration(
                    color: palette.mintTint,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    summary.todayStat.isStreakMet ? 'Done Today' : 'On Track',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: palette.onMintTint,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 18),

          // 7-Day Pill Tracker
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: summary.last7Days.map((dayStat) {
              final weekdayIndex = _weekdayIndex(dayStat.dateKey);
              final isToday = dayStat.dateKey == summary.todayStat.dateKey;
              final isMet = dayStat.isStreakMet;

              return Column(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isMet
                          ? RhythmPalette.mint
                          : palette.surfaceContainer,
                      border: Border.all(
                        color: isToday
                            ? (palette.isAnime
                                ? RhythmPalette.sakura
                                : palette.onMintTint)
                            : (palette.isAnime
                                ? palette.inkOutline
                                : palette.borderSubtle),
                        width: isToday || palette.isAnime ? 2.0 : 1.0,
                      ),
                    ),
                    child: isMet
                        ? const Icon(
                            Icons.check_rounded,
                            size: 16,
                            color: RhythmPalette.onMint,
                          )
                        : null,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _dayLabels[weekdayIndex],
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: isToday ? FontWeight.w700 : FontWeight.w600,
                      color: isToday ? palette.onCanvas : palette.textMuted,
                    ),
                  ),
                ],
              );
            }).toList(),
          ),
        ],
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
}
