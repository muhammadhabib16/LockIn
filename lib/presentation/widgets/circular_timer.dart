import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:lockinapp/core/theme/app_theme.dart';
import 'package:lockinapp/presentation/widgets/eva_hud.dart';

class CircularTimer extends StatelessWidget {
  const CircularTimer({
    super.key,
    required this.progress,
    required this.timeText,
    required this.isRunning,
    required this.palette,
    required this.onAdjustMinutes,
    this.onTapTime,
    this.size = 244,
  });

  final double progress;
  final String timeText;
  final bool isRunning;
  final RhythmPalette palette;
  final ValueChanged<int> onAdjustMinutes;
  final VoidCallback? onTapTime;
  final double size;

  @override
  Widget build(BuildContext context) {
    final isEva = palette.isAnime;
    final effectiveSize = isEva ? 224.0 : size;

    return Stack(
      alignment: Alignment.center,
      children: [
        // Blurred Ambient Glow behind ring (Casual mode)
        if (!isEva)
          ImageFiltered(
            imageFilter: ImageFilter.blur(sigmaX: 32, sigmaY: 32),
            child: Container(
              width: effectiveSize * 0.78,
              height: effectiveSize * 0.78,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: RhythmPalette.periwinkle.withValues(alpha: 0.12),
              ),
            ),
          ),

        SizedBox(
          width: effectiveSize,
          height: effectiveSize,
          child: CustomPaint(
            painter: _ChronographRingPainter(
              progress: progress,
              isEva: isEva,
              trackColor:
                  isEva ? const Color(0xFF211710) : palette.surfaceInset,
              tickColor: isEva
                  ? RhythmPalette.evaOrange.withValues(alpha: 0.65)
                  : palette.borderSubtle,
              startColor:
                  isEva ? RhythmPalette.evaOrange : RhythmPalette.mint,
              endColor: isEva
                  ? RhythmPalette.onEvaOrangeTint
                  : RhythmPalette.periwinkle,
            ),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Top Status Label inside dial
                  if (isEva)
                    const EvaParallelogramBox(
                      skew: 5.5,
                      fillColor: RhythmPalette.evaRedTint,
                      borderColor: RhythmPalette.evaRed,
                      borderWidth: 1.2,
                      padding: EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      child: Text(
                        'INTERNAL / 内部電源',
                        style: TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.0,
                          color: RhythmPalette.onEvaRedTint,
                        ),
                      ),
                    )
                  else
                    Text(
                      isRunning ? 'LOCKED IN' : 'READY',
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1.2,
                        color: RhythmPalette.mint,
                      ),
                    ),
                  const SizedBox(height: 4),

                  // Center Countdown Display (tap to customize durations)
                  InkWell(
                    borderRadius: palette.borderRadius(12),
                    onTap: onTapTime,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            timeText,
                            style: TextStyle(
                              fontSize: 44,
                              height: 48 / 44,
                              letterSpacing: -1,
                              fontWeight: FontWeight.w700,
                              color: isEva
                                  ? RhythmPalette.evaOrange
                                  : palette.onCanvas,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                              shadows: isEva
                                  ? const [
                                      Shadow(
                                        color: Color(0x55FF6A00),
                                        blurRadius: 6,
                                      ),
                                    ]
                                  : null,
                            ),
                          ),
                          if (isEva)
                            const Padding(
                              padding: EdgeInsets.only(left: 2),
                              child: Text(
                                '.00',
                                style: TextStyle(
                                  fontFamily: 'monospace',
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: RhythmPalette.onEvaOrangeTint,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),

                  // Quick -5m / +5m Adjust Buttons inside dial
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _QuickAdjustChip(
                        label: '-5m',
                        palette: palette,
                        onTap: () => onAdjustMinutes(-5),
                      ),
                      const SizedBox(width: 8),
                      _QuickAdjustChip(
                        label: '+5m',
                        palette: palette,
                        onTap: () => onAdjustMinutes(5),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _QuickAdjustChip extends StatelessWidget {
  const _QuickAdjustChip({
    required this.label,
    required this.palette,
    required this.onTap,
  });

  final String label;
  final RhythmPalette palette;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isEva = palette.isAnime;
    if (isEva) {
      return EvaParallelogramBox(
        skew: 5.0,
        fillColor: RhythmPalette.evaInset,
        borderColor: RhythmPalette.evaOrange,
        borderWidth: 1.4,
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
        onTap: onTap,
        child: Text(
          label,
          style: const TextStyle(
            fontFamily: 'monospace',
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: RhythmPalette.onEvaOrangeTint,
          ),
        ),
      );
    }

    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
        decoration: BoxDecoration(
          color: palette.surfaceInset,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: 'monospace',
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: palette.textMuted,
          ),
        ),
      ),
    );
  }
}

class _ChronographRingPainter extends CustomPainter {
  _ChronographRingPainter({
    required this.progress,
    required this.isEva,
    required this.trackColor,
    required this.tickColor,
    required this.startColor,
    required this.endColor,
  });

  final double progress;
  final bool isEva;
  final Color trackColor;
  final Color tickColor;
  final Color startColor;
  final Color endColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final outerRadius = (size.shortestSide / 2) - 3.0;
    const strokeWidth = 12.0;
    final mainRadius = outerRadius - 14.0;
    final rect = Rect.fromCircle(center: center, radius: mainRadius);

    // 1. Outer Dashed Chronograph Tick Ring
    final tickPaint = Paint()
      ..color = tickColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    const tickCount = 60;
    for (int i = 0; i < tickCount; i++) {
      final a = (2 * math.pi / tickCount) * i;
      const sweep = 0.032;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: outerRadius),
        a,
        sweep,
        false,
        tickPaint,
      );
    }

    // 2. Main Track Circle
    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawCircle(center, mainRadius, trackPaint);

    // 3. Remaining Progress Arc
    final effectiveSweep =
        progress <= 0.001 ? 1.0 : (1.0 - progress).clamp(0.02, 1.0);

    final arcPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [startColor, endColor],
      ).createShader(rect)
      ..style = PaintingStyle.stroke
      ..strokeCap = isEva ? StrokeCap.butt : StrokeCap.round
      ..strokeWidth = strokeWidth;

    canvas.drawArc(
      rect,
      -math.pi / 2,
      2 * math.pi * effectiveSweep,
      false,
      arcPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _ChronographRingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.isEva != isEva ||
        oldDelegate.trackColor != trackColor;
  }
}
