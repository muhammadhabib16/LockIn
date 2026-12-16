import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:lockinapp/core/theme/app_theme.dart';

/// Clipper poligon chamfer khas NERV / MAGI HUD:
/// Memotong sudut kanan-atas (top-right) dan kiri-bawah (bottom-left) secara diagonal.
class EvaChamferClipper extends CustomClipper<Path> {
  const EvaChamferClipper({this.cut = 14.0});

  final double cut;

  @override
  Path getClip(Size size) {
    final c = cut.clamp(0.0, math.min(size.width, size.height) * 0.45);
    return Path()
      ..moveTo(0, 0)
      ..lineTo(size.width - c, 0)
      ..lineTo(size.width, c)
      ..lineTo(size.width, size.height)
      ..lineTo(c, size.height)
      ..lineTo(0, size.height - c)
      ..close();
  }

  @override
  bool shouldReclip(covariant EvaChamferClipper oldClipper) =>
      oldClipper.cut != cut;
}

/// Clipper oktagon tajam untuk emblem A.T. Field Evangelion.
class EvaOctagonClipper extends CustomClipper<Path> {
  const EvaOctagonClipper();

  @override
  Path getClip(Size size) {
    final dx = size.width * 0.22;
    final dy = size.height * 0.22;
    return Path()
      ..moveTo(dx, 0)
      ..lineTo(size.width - dx, 0)
      ..lineTo(size.width, dy)
      ..lineTo(size.width, size.height - dy)
      ..lineTo(size.width - dx, size.height)
      ..lineTo(dx, size.height)
      ..lineTo(0, size.height - dy)
      ..lineTo(0, dy)
      ..close();
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

/// Clipper jajar genjang (parallelogram) miring khas indikator daya & telemetri Evangelion.
class EvaParallelogramClipper extends CustomClipper<Path> {
  const EvaParallelogramClipper({this.skew = 7.0});

  final double skew;

  @override
  Path getClip(Size size) {
    final s = skew.abs().clamp(0.0, size.width * 0.35);
    if (skew >= 0) {
      return Path()
        ..moveTo(s, 0)
        ..lineTo(size.width, 0)
        ..lineTo(size.width - s, size.height)
        ..lineTo(0, size.height)
        ..close();
    } else {
      return Path()
        ..moveTo(0, 0)
        ..lineTo(size.width - s, 0)
        ..lineTo(size.width, size.height)
        ..lineTo(s, size.height)
        ..close();
    }
  }

  @override
  bool shouldReclip(covariant EvaParallelogramClipper oldClipper) =>
      oldClipper.skew != skew;
}

/// Kontainer bentuk Jajar Genjang (Parallelogram) vektor tajam khas HUD Evangelion
/// lengkap dengan garis tepi menyala (serta aksen ujung amber opsional seperti indikator daya NERV).
class EvaParallelogramBox extends StatelessWidget {
  const EvaParallelogramBox({
    super.key,
    required this.child,
    this.skew = 7.0,
    this.fillColor = RhythmPalette.evaCard,
    this.borderColor = RhythmPalette.evaOrange,
    this.tipAccentColor,
    this.borderWidth = 1.4,
    this.padding = const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    this.width,
    this.height,
    this.alignment,
    this.glow = false,
    this.onTap,
  });

  final Widget child;
  final double skew;
  final Color fillColor;
  final Color borderColor;
  final Color? tipAccentColor;
  final double borderWidth;
  final EdgeInsetsGeometry padding;
  final double? width;
  final double? height;
  final AlignmentGeometry? alignment;
  final bool glow;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final extraH = (skew.abs() * 0.55);
    final resolvedPad = padding.resolve(Directionality.of(context));
    final effectivePadding = EdgeInsets.fromLTRB(
      resolvedPad.left + extraH,
      resolvedPad.top,
      resolvedPad.right + extraH,
      resolvedPad.bottom,
    );

    Widget content = Container(
      width: width,
      height: height,
      alignment: alignment,
      padding: width != null && height != null && padding == EdgeInsets.zero
          ? EdgeInsets.zero
          : effectivePadding,
      child: child,
    );

    if (onTap != null) {
      content = ClipPath(
        clipper: EvaParallelogramClipper(skew: skew),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            child: content,
          ),
        ),
      );
    }

    return CustomPaint(
      painter: _EvaParallelogramPainter(
        skew: skew,
        fillColor: fillColor,
        borderColor: borderColor,
        tipAccentColor: tipAccentColor,
        borderWidth: borderWidth,
        glow: glow,
      ),
      child: content,
    );
  }
}

class _EvaParallelogramPainter extends CustomPainter {
  const _EvaParallelogramPainter({
    required this.skew,
    required this.fillColor,
    required this.borderColor,
    this.tipAccentColor,
    required this.borderWidth,
    required this.glow,
  });

  final double skew;
  final Color fillColor;
  final Color borderColor;
  final Color? tipAccentColor;
  final double borderWidth;
  final bool glow;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;
    final inset = borderWidth * 0.5;
    final w = size.width;
    final h = size.height;
    final s = skew.abs().clamp(0.0, w * 0.35);

    final Offset tl;
    final Offset tr;
    final Offset br;
    final Offset bl;
    if (skew >= 0) {
      tl = Offset(s + inset, inset);
      tr = Offset(w - inset, inset);
      br = Offset(w - s - inset, h - inset);
      bl = Offset(inset, h - inset);
    } else {
      tl = Offset(inset, inset);
      tr = Offset(w - s - inset, inset);
      br = Offset(w - inset, h - inset);
      bl = Offset(s + inset, h - inset);
    }

    final path = Path()
      ..moveTo(tl.dx, tl.dy)
      ..lineTo(tr.dx, tr.dy)
      ..lineTo(br.dx, br.dy)
      ..lineTo(bl.dx, bl.dy)
      ..close();

    if (glow && borderColor.a > 0) {
      canvas.drawPath(
        path,
        Paint()
          ..color = borderColor.withValues(alpha: 0.32)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
      );
    }

    if (fillColor.a > 0) {
      canvas.drawPath(
        path,
        Paint()
          ..color = fillColor
          ..style = PaintingStyle.fill,
      );
    }

    if (borderWidth > 0 && borderColor.a > 0) {
      canvas.drawPath(
        path,
        Paint()
          ..color = borderColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = borderWidth
          ..strokeJoin = StrokeJoin.miter,
      );
    }

    // Aksen ujung miring kiri & kanan berwarna amber/oranye seperti bar daya fosfor Evangelion
    if (tipAccentColor != null) {
      final tipPaint = Paint()
        ..color = tipAccentColor!
        ..style = PaintingStyle.stroke
        ..strokeWidth = borderWidth + 0.7
        ..strokeCap = StrokeCap.square;
      canvas.drawLine(bl, tl, tipPaint);
      canvas.drawLine(tr, br, tipPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _EvaParallelogramPainter oldDelegate) {
    return oldDelegate.skew != skew ||
        oldDelegate.fillColor != fillColor ||
        oldDelegate.borderColor != borderColor ||
        oldDelegate.tipAccentColor != tipAccentColor ||
        oldDelegate.borderWidth != borderWidth ||
        oldDelegate.glow != glow;
  }
}

/// Bar indikator daya deretan jajar genjang fosfor hijau + aksen amber khas Evangelion Entry Plug.
class EvaParallelogramGaugeBar extends StatelessWidget {
  const EvaParallelogramGaugeBar({
    super.key,
    this.ratio = 0.85,
    this.segments = 12,
    this.height = 12,
    this.skew = 4.5,
    this.activeColor = RhythmPalette.evaGreen,
    this.tipColor = RhythmPalette.evaOrange,
  });

  final double ratio;
  final int segments;
  final double height;
  final double skew;
  final Color activeColor;
  final Color tipColor;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: CustomPaint(
        painter: _EvaGaugeSegmentsPainter(
          ratio: ratio.clamp(0.0, 1.0),
          segments: segments,
          skew: skew,
          activeColor: activeColor,
          tipColor: tipColor,
        ),
      ),
    );
  }
}

class _EvaGaugeSegmentsPainter extends CustomPainter {
  const _EvaGaugeSegmentsPainter({
    required this.ratio,
    required this.segments,
    required this.skew,
    required this.activeColor,
    required this.tipColor,
  });

  final double ratio;
  final int segments;
  final double skew;
  final Color activeColor;
  final Color tipColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (segments <= 0 || size.width <= 0) return;
    const gap = 3.5;
    final usableWidth = size.width - skew - gap * (segments - 1);
    if (usableWidth <= 0) return;
    final segW = usableWidth / segments;
    final activeCount = (ratio * segments).round().clamp(0, segments);

    for (int i = 0; i < segments; i++) {
      final x = i * (segW + gap);
      final isLit = i < activeCount;
      final tl = Offset(x + skew, 0.5);
      final tr = Offset(x + skew + segW, 0.5);
      final br = Offset(x + segW, size.height - 0.5);
      final bl = Offset(x, size.height - 0.5);

      final path = Path()
        ..moveTo(tl.dx, tl.dy)
        ..lineTo(tr.dx, tr.dy)
        ..lineTo(br.dx, br.dy)
        ..lineTo(bl.dx, bl.dy)
        ..close();

      if (isLit) {
        canvas.drawPath(
          path,
          Paint()
            ..color = activeColor.withValues(alpha: 0.35)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3.5),
        );
        canvas.drawPath(
          path,
          Paint()
            ..color = activeColor
            ..style = PaintingStyle.fill,
        );
        final tipPaint = Paint()
          ..color = tipColor
          ..strokeWidth = 1.4;
        canvas.drawLine(bl, tl, tipPaint);
        canvas.drawLine(tr, br, tipPaint);
      } else {
        canvas.drawPath(
          path,
          Paint()
            ..color = RhythmPalette.evaInset
            ..style = PaintingStyle.fill,
        );
        canvas.drawPath(
          path,
          Paint()
            ..color = RhythmPalette.evaLine
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.0,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _EvaGaugeSegmentsPainter oldDelegate) {
    return oldDelegate.ratio != ratio ||
        oldDelegate.segments != segments ||
        oldDelegate.activeColor != activeColor;
  }
}

/// Kontainer chamfer 2-lapis (bingkai luar menyala + permukaan kartu dalam).
class EvaChamferBox extends StatelessWidget {
  const EvaChamferBox({
    super.key,
    required this.child,
    this.cut = 14.0,
    this.borderColor = RhythmPalette.evaOrange,
    this.backgroundColor = RhythmPalette.evaCard,
    this.borderWidth = 2.0,
    this.padding = const EdgeInsets.all(16),
    this.glow = true,
    this.onTap,
  });

  final Widget child;
  final double cut;
  final Color borderColor;
  final Color backgroundColor;
  final double borderWidth;
  final EdgeInsetsGeometry padding;
  final bool glow;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    Widget inner = ClipPath(
      clipper: EvaChamferClipper(cut: math.max(0, cut - borderWidth * 0.5)),
      child: Container(
        color: backgroundColor,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: padding,
              child: child,
            ),
          ),
        ),
      ),
    );

    return Container(
      decoration: glow
          ? BoxDecoration(
              boxShadow: [
                BoxShadow(
                  color: borderColor.withValues(alpha: 0.24),
                  blurRadius: 20,
                ),
              ],
            )
          : null,
      child: ClipPath(
        clipper: EvaChamferClipper(cut: cut),
        child: Container(
          color: borderColor,
          padding: EdgeInsets.all(borderWidth),
          child: inner,
        ),
      ),
    );
  }
}

/// Tombol aksi taktis chamfered khas Evangelion HUD.
class EvaChamferButton extends StatelessWidget {
  const EvaChamferButton({
    super.key,
    required this.label,
    this.icon,
    this.onTap,
    this.fillColor = RhythmPalette.evaOrange,
    this.textColor = RhythmPalette.onEvaOrange,
    this.borderColor = RhythmPalette.onEvaOrangeTint,
    this.cut = 8.0,
    this.padding = const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
    this.expanded = false,
  });

  final String label;
  final IconData? icon;
  final VoidCallback? onTap;
  final Color fillColor;
  final Color textColor;
  final Color borderColor;
  final double cut;
  final EdgeInsetsGeometry padding;
  final bool expanded;

  @override
  Widget build(BuildContext context) {
    final content = Row(
      mainAxisSize: expanded ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (icon != null) ...[
          Icon(icon, size: 17, color: textColor),
          const SizedBox(width: 6),
        ],
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.4,
              color: textColor,
            ),
          ),
        ),
      ],
    );

    return Container(
      width: expanded ? double.infinity : null,
      decoration: BoxDecoration(
        boxShadow: [
          BoxShadow(
            color: fillColor.withValues(alpha: 0.36),
            blurRadius: 16,
          ),
        ],
      ),
      child: ClipPath(
        clipper: EvaChamferClipper(cut: cut),
        child: Container(
          color: borderColor,
          padding: const EdgeInsets.all(1),
          child: ClipPath(
            clipper: EvaChamferClipper(cut: math.max(0, cut - 0.5)),
            child: Material(
              color: fillColor,
              child: InkWell(
                onTap: onTap,
                child: Padding(
                  padding: padding,
                  child: content,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Latar CRT Terminal Evangelion: Grid taktis 24px + titik fosfor hijau 48px + scanlines + vignette.
class EvaCrtBackground extends StatelessWidget {
  const EvaCrtBackground({
    super.key,
    required this.enabled,
    required this.child,
  });

  final bool enabled;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!enabled) return child;
    return Stack(
      fit: StackFit.expand,
      children: [
        const IgnorePointer(
          child: CustomPaint(
            painter: _EvaGridPainter(),
          ),
        ),
        child,
        const IgnorePointer(
          child: CustomPaint(
            painter: _EvaScanlineVignettePainter(),
          ),
        ),
      ],
    );
  }
}

class _EvaGridPainter extends CustomPainter {
  const _EvaGridPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final linePaint = Paint()
      ..color = const Color(0xFFD4773B).withValues(alpha: 0.065)
      ..strokeWidth = 1.0;

    for (double x = 0; x < size.width; x += 24) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), linePaint);
    }
    for (double y = 0; y < size.height; y += 24) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), linePaint);
    }

    final dotPaint = Paint()
      ..color = const Color(0xFF54B878).withValues(alpha: 0.16)
      ..style = PaintingStyle.fill;
    for (double x = 24; x < size.width; x += 48) {
      for (double y = 24; y < size.height; y += 48) {
        canvas.drawCircle(Offset(x, y), 1.1, dotPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _EvaScanlineVignettePainter extends CustomPainter {
  const _EvaScanlineVignettePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final scanPaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.07)
      ..strokeWidth = 1.0;
    for (double y = 0; y < size.height; y += 3.5) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), scanPaint);
    }

    final rect = Offset.zero & size;
    final vignette = RadialGradient(
      radius: 0.92,
      colors: [
        Colors.transparent,
        Colors.black.withValues(alpha: 0.16),
      ],
      stops: const [0.72, 1.0],
    );
    canvas.drawRect(rect, Paint()..shader = vignette.createShader(rect));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Tipografi judul bergaya Evangelion Matisse-EB (condensed heavy serif + chromatic phosphor shadow).
class EvaMatisseTitle extends StatelessWidget {
  const EvaMatisseTitle(
    this.text, {
    super.key,
    this.fontSize = 24,
    this.color = RhythmPalette.evaOnCanvas,
    this.centered = false,
  });

  final String text;
  final double fontSize;
  final Color color;
  final bool centered;

  @override
  Widget build(BuildContext context) {
    return Transform(
      alignment: centered ? Alignment.center : Alignment.centerLeft,
      transform: Matrix4.diagonal3Values(0.84, 1.0, 1.0),
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        textAlign: centered ? TextAlign.center : TextAlign.start,
        style: TextStyle(
          fontFamily: 'serif',
          fontSize: fontSize,
          fontWeight: FontWeight.w900,
          letterSpacing: -0.6,
          height: 1.15,
          color: color,
          shadows: const [
            Shadow(
              color: Color(0x45E60012),
              offset: Offset(-0.6, 0),
              blurRadius: 1,
            ),
            Shadow(
              color: Color(0x4054B878),
              offset: Offset(0.6, 0),
              blurRadius: 1,
            ),
          ],
        ),
      ),
    );
  }
}

/// Header halaman taktis NERV dengan garis pilar kiri dan kode telemetri bilingual.
class EvaTacticalHeader extends StatelessWidget {
  const EvaTacticalHeader({
    super.key,
    required this.telemetryPrefix,
    required this.title,
    this.accentColor = RhythmPalette.evaOrange,
    this.onBack,
    this.trailing,
  });

  final String telemetryPrefix;
  final String title;
  final Color accentColor;
  final VoidCallback? onBack;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: accentColor, width: 2),
        ),
      ),
      child: Row(
        children: [
          if (onBack != null) ...[
            InkWell(
              onTap: onBack,
              child: Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: RhythmPalette.evaCard,
                  border: Border.all(color: accentColor, width: 1.5),
                ),
                child: Icon(
                  Icons.arrow_back_rounded,
                  size: 18,
                  color: accentColor,
                ),
              ),
            ),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: Container(
              padding: const EdgeInsets.only(left: 10),
              decoration: BoxDecoration(
                border: Border(
                  left: BorderSide(color: accentColor, width: 4),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    telemetryPrefix,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.0,
                      color: accentColor,
                      shadows: [
                        Shadow(
                          color: accentColor.withValues(alpha: 0.35),
                          blurRadius: 4,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 1),
                  EvaMatisseTitle(title, fontSize: 23),
                ],
              ),
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: 8),
            trailing!,
          ],
        ],
      ),
    );
  }
}

/// Strip 3-node sistem superkomputer MAGI (MELCHIOR-1, BALTHASAR-2, CASPER-3).
class EvaMagiDeliberationStrip extends StatelessWidget {
  const EvaMagiDeliberationStrip({
    super.key,
    this.compact = false,
    this.casperStandby = true,
  });

  final bool compact;
  final bool casperStandby;

  @override
  Widget build(BuildContext context) {
    final nodes = [
      (compact ? 'MEL-1' : 'MELCHIOR-1', '承認', true),
      (compact ? 'BAL-2' : 'BALTHASAR-2', '承認', true),
      (
        compact ? 'CAS-3' : 'CASPER-3',
        casperStandby ? '待機' : '承認',
        !casperStandby,
      ),
    ];

    return Row(
      children: [
        for (int i = 0; i < nodes.length; i++) ...[
          Expanded(
            child: EvaParallelogramBox(
              skew: 6.5,
              fillColor: nodes[i].$3
                  ? RhythmPalette.evaGreenTint
                  : RhythmPalette.evaOrangeTint,
              borderColor: nodes[i].$3
                  ? RhythmPalette.evaGreen
                  : RhythmPalette.evaOrange,
              tipAccentColor:
                  nodes[i].$3 ? RhythmPalette.evaOrange : null,
              borderWidth: 1.4,
              glow: true,
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 6),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Text(
                      nodes[i].$1,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: nodes[i].$3
                            ? RhythmPalette.onEvaGreenTint
                            : RhythmPalette.onEvaOrangeTint,
                      ),
                    ),
                  ),
                  const SizedBox(width: 3),
                  Text(
                    nodes[i].$2,
                    style: TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: nodes[i].$3
                          ? RhythmPalette.evaGreen
                          : RhythmPalette.evaOrange,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (i < nodes.length - 1) const SizedBox(width: 4),
        ],
      ],
    );
  }
}

/// Bar osiloskop rasio sinkronisasi (シンクロ率 98.4%).
class EvaSyncWaveformBar extends StatelessWidget {
  const EvaSyncWaveformBar({
    super.key,
    this.syncPercent = '98.4%',
  });

  final String syncPercent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: RhythmPalette.evaInset,
        border: Border.all(color: RhythmPalette.evaLine),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'シンクロ率 $syncPercent',
                style: const TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: RhythmPalette.evaGreen,
                  shadows: [
                    Shadow(color: Color(0x4554B878), blurRadius: 4),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              const SizedBox(
                width: 126,
                height: 16,
                child: CustomPaint(painter: _EvaWaveformPainter()),
              ),
            ],
          ),
          const SizedBox(height: 6),
          const SizedBox(
            width: double.infinity,
            child: EvaParallelogramGaugeBar(
              ratio: 0.92,
              segments: 14,
              height: 9,
              skew: 4.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _EvaWaveformPainter extends CustomPainter {
  const _EvaWaveformPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = RhythmPalette.evaGreen
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;

    const pts = <Offset>[
      Offset(0, 10),
      Offset(18, 10),
      Offset(23, 4),
      Offset(28, 16),
      Offset(33, 2),
      Offset(38, 18),
      Offset(43, 10),
      Offset(65, 10),
      Offset(70, 5),
      Offset(75, 15),
      Offset(80, 3),
      Offset(85, 17),
      Offset(90, 10),
      Offset(115, 10),
      Offset(120, 6),
      Offset(125, 14),
      Offset(130, 10),
      Offset(140, 10),
    ];

    final sx = size.width / 140.0;
    final sy = size.height / 20.0;
    final path = Path()..moveTo(pts.first.dx * sx, pts.first.dy * sy);
    for (int i = 1; i < pts.length; i++) {
      path.lineTo(pts[i].dx * sx, pts[i].dy * sy);
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Garis peringatan diagonal merah (-45°) khas NERV Emergency / Directive.
class EvaHazardStrip extends StatelessWidget {
  const EvaHazardStrip({
    super.key,
    this.width,
    this.height,
    this.color = const Color(0x88FF453A),
  });

  final double? width;
  final double? height;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: height,
      child: CustomPaint(
        painter: _EvaHazardPainter(color: color),
      ),
    );
  }
}

class _EvaHazardPainter extends CustomPainter {
  const _EvaHazardPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    final paint = Paint()
      ..color = color
      ..strokeWidth = 5.0;
    const step = 11.0;
    final maxDim = size.width + size.height;
    for (double d = -size.height; d < maxDim; d += step) {
      canvas.drawLine(
        Offset(d, 0),
        Offset(d + size.height, size.height),
        paint,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _EvaHazardPainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Emblem vektor taktis MAGI / A.T. Field (100% offline, tajam di semua ukuran).
class EvaTacticalEmblem extends StatelessWidget {
  const EvaTacticalEmblem({
    super.key,
    this.size = 56,
    this.octagonal = false,
  });

  final double size;
  final bool octagonal;

  @override
  Widget build(BuildContext context) {
    final inner = Container(
      width: size,
      height: size,
      color: RhythmPalette.evaInset,
      child: CustomPaint(
        painter: _EvaEmblemPainter(),
      ),
    );

    if (octagonal) {
      return ClipPath(
        clipper: const EvaOctagonClipper(),
        child: Container(
          color: RhythmPalette.evaOrange,
          padding: const EdgeInsets.all(2),
          child: ClipPath(
            clipper: const EvaOctagonClipper(),
            child: inner,
          ),
        ),
      );
    }

    return ClipPath(
      clipper: const EvaChamferClipper(cut: 8),
      child: Container(
        color: RhythmPalette.evaOrange,
        padding: const EdgeInsets.all(1.8),
        child: ClipPath(
          clipper: const EvaChamferClipper(cut: 7),
          child: inner,
        ),
      ),
    );
  }
}

class _EvaEmblemPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = math.min(size.width, size.height) * 0.42;

    // Concentric octagonal A.T. Field rings
    final ringColors = [
      RhythmPalette.evaOrange,
      RhythmPalette.onEvaOrangeTint,
      RhythmPalette.evaGreen,
    ];
    for (int k = 0; k < 3; k++) {
      final rk = r * (1.0 - k * 0.27);
      final path = Path();
      for (int i = 0; i < 8; i++) {
        final angle = (math.pi / 4) * i + math.pi / 8;
        final pt = Offset(
          c.dx + rk * math.cos(angle),
          c.dy + rk * math.sin(angle),
        );
        if (i == 0) {
          path.moveTo(pt.dx, pt.dy);
        } else {
          path.lineTo(pt.dx, pt.dy);
        }
      }
      path.close();
      canvas.drawPath(
        path,
        Paint()
          ..color = ringColors[k].withValues(alpha: 0.85 - k * 0.15)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6,
      );
    }

    // Crosshair lines
    final crossPaint = Paint()
      ..color = RhythmPalette.evaOrange.withValues(alpha: 0.45)
      ..strokeWidth = 1.0;
    canvas.drawLine(Offset(c.dx - r, c.dy), Offset(c.dx + r, c.dy), crossPaint);
    canvas.drawLine(Offset(c.dx, c.dy - r), Offset(c.dx, c.dy + r), crossPaint);

    // Core dot
    canvas.drawCircle(
      c,
      2.4,
      Paint()..color = RhythmPalette.evaRed,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Saklar toggle persegi tajam khas terminal NERV (otomatis kembali ke Switch biasa di mode Casual).
class EvaAdaptiveSwitch extends StatelessWidget {
  const EvaAdaptiveSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    required this.palette,
    this.activeEvaColor = RhythmPalette.evaOrange,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;
  final RhythmPalette palette;
  final Color activeEvaColor;

  @override
  Widget build(BuildContext context) {
    if (!palette.isAnime) {
      return Switch(value: value, onChanged: onChanged);
    }

    return GestureDetector(
      onTap: onChanged == null ? null : () => onChanged!(!value),
      child: EvaParallelogramBox(
        skew: 5.5,
        width: 48,
        height: 24,
        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 3),
        fillColor: value ? activeEvaColor : RhythmPalette.evaInset,
        borderColor: value
            ? (activeEvaColor == RhythmPalette.evaGreen
                ? RhythmPalette.onEvaGreenTint
                : RhythmPalette.onEvaOrangeTint)
            : RhythmPalette.evaLine,
        tipAccentColor: value && activeEvaColor == RhythmPalette.evaGreen
            ? RhythmPalette.evaOrange
            : null,
        borderWidth: 1.3,
        glow: value,
        alignment: value ? Alignment.centerRight : Alignment.centerLeft,
        child: EvaParallelogramBox(
          skew: 4.0,
          width: 16,
          height: 16,
          padding: EdgeInsets.zero,
          borderWidth: 0,
          borderColor: Colors.transparent,
          fillColor: value ? RhythmPalette.evaCanvas : RhythmPalette.evaMuted,
          child: const SizedBox.shrink(),
        ),
      ),
    );
  }
}
