import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:lockinapp/core/theme/app_theme.dart';

class CircularTimer extends StatelessWidget {
  const CircularTimer({
    super.key,
    required this.progress,
    required this.timeText,
    required this.tagText,
    required this.palette,
    required this.onTapTag,
    this.onTapTime,
    this.size = 256,
  });

  final double progress;
  final String timeText;
  final String tagText;
  final RhythmPalette palette;
  final VoidCallback onTapTag;
  final VoidCallback? onTapTime;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (palette.isAnime)
          Transform.translate(
            offset: const Offset(0, 18),
            child: Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: palette.surfaceContainer,
                border: Border.all(color: palette.inkOutline, width: 2.2),
                boxShadow: palette.cardShadow,
              ),
              child: ClipOval(
                child: Image.asset(
                  'assets/images/chibi_mascot.png',
                  fit: BoxFit.cover,
                ),
              ),
            ),
          ),
        SizedBox(
          width: size,
          height: size,
          child: CustomPaint(
            painter: _GradientRingPainter(
              progress: progress,
              trackColor: palette.surfaceInset,
              endColor: palette.isAnime
                  ? RhythmPalette.sakura
                  : RhythmPalette.sky,
            ),
            child: Center(
              child: Padding(
                padding: EdgeInsets.only(top: palette.isAnime ? 12 : 0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: onTapTime,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              timeText,
                              style: TextStyle(
                                fontSize: 44,
                                height: 48 / 44,
                                letterSpacing: -1,
                                fontWeight: FontWeight.w700,
                                color: palette.onCanvas,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                            if (onTapTime != null)
                              Text(
                                'Tap to customize',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                  color: palette.textMuted,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    InkWell(
                      borderRadius: BorderRadius.circular(999),
                      onTap: onTapTag,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: palette.skyTint,
                          borderRadius: BorderRadius.circular(999),
                          border: palette.isAnime
                              ? Border.all(
                                  color: palette.inkOutline,
                                  width: 1.4,
                                )
                              : null,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.code_rounded,
                              size: 16,
                              color: palette.onSkyTint,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              tagText.isEmpty ? 'Deep Focus' : tagText,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: palette.onSkyTint,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _GradientRingPainter extends CustomPainter {
  _GradientRingPainter({
    required this.progress,
    required this.trackColor,
    required this.endColor,
  });

  final double progress;
  final Color trackColor;
  final Color endColor;

  @override
  void paint(Canvas canvas, Size size) {
    const strokeWidth = 14.0;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.shortestSide - strokeWidth * 2) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawCircle(center, radius, trackPaint);

    // Tampilkan sisa cincin (atau progres penuh saat belum dimulai)
    final effectiveSweep =
        progress <= 0.001 ? 1.0 : (1.0 - progress).clamp(0.02, 1.0);

    final arcPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [RhythmPalette.mint, endColor],
      ).createShader(rect)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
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
  bool shouldRepaint(covariant _GradientRingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.trackColor != trackColor ||
        oldDelegate.endColor != endColor;
  }
}
