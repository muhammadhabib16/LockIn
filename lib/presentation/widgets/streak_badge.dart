import 'package:flutter/material.dart';
import 'package:lockinapp/core/theme/app_theme.dart';
import 'package:lockinapp/data/models/daily_stat_model.dart';
import 'package:lockinapp/presentation/widgets/eva_hud.dart';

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

  static const List<String> _dayLabelsCasual = [
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];
  static const List<String> _dayLabelsEva = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  @override
  Widget build(BuildContext context) {
    if (palette.isAnime) {
      return _buildEvaCard();
    }
    return _buildCasualCard();
  }

  Widget _buildEvaCard() {
    return EvaChamferBox(
      cut: 14,
      borderColor: RhythmPalette.evaOrange,
      backgroundColor: RhythmPalette.evaCard,
      padding: const EdgeInsets.all(15),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Telemetry Header
          Container(
            padding: const EdgeInsets.only(bottom: 8),
            decoration: const BoxDecoration(
              border: Border(
                bottom: BorderSide(color: RhythmPalette.evaLine),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  decoration: const BoxDecoration(
                    border: Border(
                      left: BorderSide(
                        color: RhythmPalette.evaOrange,
                        width: 2,
                      ),
                      right: BorderSide(
                        color: RhythmPalette.evaOrange,
                        width: 2,
                      ),
                    ),
                  ),
                  child: const Text(
                    '|| UNIT-00 NEURAL LINK ||',
                    style: TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.8,
                      color: RhythmPalette.evaOrange,
                    ),
                  ),
                ),
                Text(
                  summary.todayStat.isStreakMet ? 'SYNCED' : 'NOMINAL',
                  style: const TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: RhythmPalette.evaGreen,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Tactical Emblem + Neural Link Quote Box
          Row(
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  const EvaTacticalEmblem(size: 62),
                  Positioned(
                    right: -5,
                    bottom: -5,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 5,
                        vertical: 1.5,
                      ),
                      decoration: BoxDecoration(
                        color: RhythmPalette.evaOrange,
                        border: Border.all(color: RhythmPalette.evaCanvas),
                      ),
                      child: const Text(
                        'UNIT-00',
                        style: TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                          color: RhythmPalette.onEvaOrange,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: const BoxDecoration(
                    color: RhythmPalette.evaInset,
                    border: Border(
                      top: BorderSide(color: RhythmPalette.evaLine, width: 1.5),
                      right:
                          BorderSide(color: RhythmPalette.evaLine, width: 1.5),
                      bottom:
                          BorderSide(color: RhythmPalette.evaLine, width: 1.5),
                      left: BorderSide(
                        color: RhythmPalette.evaOrange,
                        width: 4.0,
                      ),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Flexible(
                            child: Text(
                              '${summary.currentStreak}-DAY SYNC STREAK',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontFamily: 'monospace',
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: RhythmPalette.evaOrange,
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'MAX: ${summary.longestStreak}D',
                            style: const TextStyle(
                              fontFamily: 'monospace',
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: RhythmPalette.evaMuted,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        '"All systems nominal. Stay locked in on your mission."',
                        style: TextStyle(
                          fontSize: 12,
                          color: RhythmPalette.evaOnCanvas,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // 7-Day MAGI Segmented Phosphor Telemetry Bars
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
                      color: isToday && !isMet
                          ? RhythmPalette.evaOrange
                          : (isMet
                              ? RhythmPalette.evaGreenTint
                              : RhythmPalette.evaInset),
                      border: Border.all(
                        color: isToday && !isMet
                            ? RhythmPalette.onEvaOrangeTint
                            : (isMet
                                ? RhythmPalette.evaGreen
                                : RhythmPalette.evaLine),
                        width: 1.5,
                      ),
                      boxShadow: isToday && !isMet
                          ? [
                              BoxShadow(
                                color: RhythmPalette.evaOrange
                                    .withValues(alpha: 0.55),
                                blurRadius: 12,
                              ),
                            ]
                          : null,
                    ),
                    child: isToday && !isMet
                        ? const Icon(
                            Icons.bolt_rounded,
                            size: 16,
                            color: RhythmPalette.onEvaOrange,
                          )
                        : (isMet
                            ? const Icon(
                                Icons.check_rounded,
                                size: 16,
                                color: RhythmPalette.onEvaGreenTint,
                              )
                            : null),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _dayLabelsEva[weekdayIndex],
                    style: TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: isToday
                          ? RhythmPalette.evaOrange
                          : RhythmPalette.evaMuted,
                    ),
                  ),
                ],
              );
            }).toList(),
          ),
          const SizedBox(height: 12),

          // Oscilloscope Sync Ratio Waveform
          EvaSyncWaveformBar(
            syncPercent: summary.todayStat.isStreakMet ? '99.2%' : '98.4%',
          ),
        ],
      ),
    );
  }

  Widget _buildCasualCard() {
    return RhythmCard(
      palette: palette,
      onTap: onTap,
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: palette.peachTint,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.local_fire_department_rounded,
                        color: RhythmPalette.peach,
                        size: 24,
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
                              fontWeight: FontWeight.w600,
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
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                decoration: BoxDecoration(
                  color: palette.mintTint,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  'On Track',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: palette.onMintTint,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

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
                            ? palette.onMintTint
                            : (isMet
                                ? RhythmPalette.mint
                                : palette.borderSubtle),
                        width: isToday ? 2.0 : 1.0,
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
                    _dayLabelsCasual[weekdayIndex],
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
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
