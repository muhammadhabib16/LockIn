import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:lockinapp/core/theme/app_theme.dart';
import 'package:lockinapp/presentation/widgets/eva_hud.dart';

class CircularTimer extends StatefulWidget {
  const CircularTimer({
    super.key,
    required this.progress,
    required this.timeText,
    required this.isRunning,
    required this.palette,
    required this.onAdjustMinutes,
    this.endTimeMs = 0,
    this.remainingMillis = 0,
    this.totalPhaseMillis = 25 * 60 * 1000,
    this.onTapTime,
    this.size = 244,
  });

  final double progress;
  final String timeText;
  final bool isRunning;
  final RhythmPalette palette;
  final ValueChanged<int> onAdjustMinutes;
  final int endTimeMs;
  final int remainingMillis;
  final int totalPhaseMillis;
  final VoidCallback? onTapTime;
  final double size;

  @override
  State<CircularTimer> createState() => _CircularTimerState();
}

class _CircularTimerState extends State<CircularTimer> {
  Timer? _subsecondTimer;

  @override
  void initState() {
    super.initState();
    _syncSubsecondTimer();
  }

  @override
  void didUpdateWidget(covariant CircularTimer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isRunning != widget.isRunning ||
        oldWidget.endTimeMs != widget.endTimeMs) {
      _syncSubsecondTimer();
    }
  }

  @override
  void dispose() {
    _subsecondTimer?.cancel();
    _subsecondTimer = null;
    super.dispose();
  }

  void _syncSubsecondTimer() {
    if (widget.isRunning && widget.endTimeMs > 0) {
      _subsecondTimer ??= Timer.periodic(
        const Duration(milliseconds: 33),
        (_) {
          if (mounted) {
            setState(() {});
          }
        },
      );
    } else {
      _subsecondTimer?.cancel();
      _subsecondTimer = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = widget.palette;
    final isEva = palette.isAnime;
    final idleSize = isEva ? 224.0 : widget.size;
    final activeSize = isEva ? 264.0 : (widget.size + 32.0);
    final targetScaleT = widget.isRunning ? 1.0 : 0.0;

    final int liveRemMs;
    if (widget.isRunning && widget.endTimeMs > 0) {
      liveRemMs = (widget.endTimeMs - DateTime.now().millisecondsSinceEpoch)
          .clamp(0, math.max(1, widget.totalPhaseMillis));
    } else {
      liveRemMs = widget.remainingMillis.clamp(0, 999999 * 1000);
    }

    final totalSecs = liveRemMs ~/ 1000;
    final minsStr = (totalSecs ~/ 60).toString().padLeft(2, '0');
    final secsStr = (totalSecs % 60).toString().padLeft(2, '0');
    final centisStr = ((liveRemMs % 1000) ~/ 10).toString().padLeft(2, '0');

    final displayTime = (widget.isRunning && widget.endTimeMs > 0) ||
            widget.remainingMillis > 0
        ? '$minsStr:$secsStr'
        : widget.timeText;

    final liveProgress = widget.isRunning &&
            widget.endTimeMs > 0 &&
            widget.totalPhaseMillis > 0
        ? ((widget.totalPhaseMillis - liveRemMs) / widget.totalPhaseMillis)
            .clamp(0.0, 1.0)
        : widget.progress;

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: targetScaleT),
      duration: const Duration(milliseconds: 340),
      curve: Curves.easeOutCubic,
      builder: (context, t, _) {
        final effectiveSize = lerpDouble(idleSize, activeSize, t)!;
        final timeFontSize = lerpDouble(44.0, 52.0, t)!;
        final centisFontSize = lerpDouble(13.0, 15.0, t)!;
        final ringStroke = lerpDouble(12.0, 14.0, t)!;

        return Stack(
          alignment: Alignment.center,
          children: [
            // Ambient Glow behind ring (enhanced when running)
            if (!isEva)
              ImageFiltered(
                imageFilter: ImageFilter.blur(sigmaX: 32, sigmaY: 32),
                child: Container(
                  width: effectiveSize * 0.80,
                  height: effectiveSize * 0.80,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: RhythmPalette.periwinkle
                        .withValues(alpha: lerpDouble(0.12, 0.20, t)!),
                  ),
                ),
              )
            else if (t > 0.05)
              ImageFiltered(
                imageFilter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
                child: Container(
                  width: effectiveSize * 0.72,
                  height: effectiveSize * 0.72,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: RhythmPalette.evaOrange
                        .withValues(alpha: 0.11 * t),
                  ),
                ),
              ),

            SizedBox(
              width: effectiveSize,
              height: effectiveSize,
              child: CustomPaint(
                painter: _ChronographRingPainter(
                  progress: liveProgress,
                  isEva: isEva,
                  strokeWidth: ringStroke,
                  trackColor:
                      isEva ? const Color(0xFF211710) : palette.surfaceInset,
                  tickColor: isEva
                      ? RhythmPalette.evaOrange
                          .withValues(alpha: lerpDouble(0.65, 0.88, t)!)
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
                        EvaParallelogramBox(
                          skew: 5.5,
                          fillColor: RhythmPalette.evaRedTint,
                          borderColor: RhythmPalette.evaRed,
                          borderWidth: 1.2,
                          glow: widget.isRunning,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          child: Text(
                            widget.isRunning
                                ? 'ACTIVE // 内部電源'
                                : 'INTERNAL / 内部電源',
                            style: const TextStyle(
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
                          widget.isRunning ? 'LOCKED IN' : 'READY',
                          style: const TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 1.2,
                            color: RhythmPalette.mint,
                          ),
                        ),
                      SizedBox(height: lerpDouble(4, 6, t)!),

                      // Center Countdown Display (tap to customize durations)
                      InkWell(
                        borderRadius: palette.borderRadius(12),
                        onTap: widget.onTapTime,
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
                                displayTime,
                                style: TextStyle(
                                  fontSize: timeFontSize,
                                  height: 1.08,
                                  letterSpacing: -1,
                                  fontWeight: FontWeight.w700,
                                  color: isEva
                                      ? RhythmPalette.evaOrange
                                      : palette.onCanvas,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                  shadows: isEva
                                      ? [
                                          Shadow(
                                            color: Color(0x66FF6A00),
                                            blurRadius: lerpDouble(6, 12, t)!,
                                          ),
                                        ]
                                      : null,
                                ),
                              ),
                              if (isEva)
                                Padding(
                                  padding: const EdgeInsets.only(left: 2),
                                  child: Text(
                                    '.$centisStr',
                                    style: TextStyle(
                                      fontFamily: 'monospace',
                                      fontSize: centisFontSize,
                                      fontWeight: FontWeight.w700,
                                      color: RhythmPalette.onEvaOrangeTint,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                      SizedBox(height: lerpDouble(8, 10, t)!),

                      // Quick -5m / +5m Adjust Buttons inside dial
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _QuickAdjustChip(
                            label: '-5m',
                            palette: palette,
                            onTap: () => widget.onAdjustMinutes(-5),
                          ),
                          const SizedBox(width: 8),
                          _QuickAdjustChip(
                            label: '+5m',
                            palette: palette,
                            onTap: () => widget.onAdjustMinutes(5),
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
      },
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
    this.strokeWidth = 12.0,
    required this.trackColor,
    required this.tickColor,
    required this.startColor,
    required this.endColor,
  });

  final double progress;
  final bool isEva;
  final double strokeWidth;
  final Color trackColor;
  final Color tickColor;
  final Color startColor;
  final Color endColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final outerRadius = (size.shortestSide / 2) - 3.0;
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
        oldDelegate.strokeWidth != strokeWidth ||
        oldDelegate.trackColor != trackColor;
  }
}
