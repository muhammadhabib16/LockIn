import 'package:flutter/material.dart';
import 'package:lockinapp/presentation/providers/theme_provider.dart';
import 'package:lockinapp/presentation/widgets/eva_hud.dart';

/// Palet warna kontekstual:
/// - Soft Casual (Light & Dark muted slate-luxe dari docs/UI Aplikasi baru)
/// - Evangelion HUD (NERV / MAGI CRT Tactical Terminal saat isAnime == true)
class RhythmPalette {
  const RhythmPalette({
    required this.isDark,
    required this.isAnime,
    required this.accent,
    required this.onAccent,
  });

  final bool isDark;
  final bool isAnime;
  final Color accent;
  final Color onAccent;

  // Casual Brand Accents (docs/UI Aplikasi baru)
  static const Color mint = Color(0xFF5A9987);
  static const Color onMint = Color(0xFF071D17);
  static const Color peach = Color(0xFFC49668);
  static const Color onPeach = Color(0xFF1F1205);
  static const Color periwinkle = Color(0xFF5C749E);
  static const Color onPeriwinkle = Color(0xFFF7FAFD);
  static const Color sky = Color(0xFF6B93BD);
  static const Color onSky = Color(0xFF091624);
  static const Color coral = Color(0xFFC27078);
  static const Color onCoral = Color(0xFF21080B);
  static const Color sakura = Color(0xFFB0759A);
  static const Color onSakura = Color(0xFF1F0817);

  // Evangelion MAGI / NERV CRT Tokens
  static const Color evaCanvas = Color(0xFF08090B);
  static const Color evaOnCanvas = Color(0xFFEFE4D4);
  static const Color evaCard = Color(0xFF111317);
  static const Color evaInset = Color(0xFF181B21);
  static const Color evaLine = Color(0xFF523624);
  static const Color evaMuted = Color(0xFFB5A08B);
  static const Color evaOrange = Color(0xFFD4773B);
  static const Color onEvaOrange = Color(0xFF120903);
  static const Color evaOrangeTint = Color(0xFF24170E);
  static const Color onEvaOrangeTint = Color(0xFFE09B6B);
  static const Color evaGreen = Color(0xFF54B878);
  static const Color onEvaGreen = Color(0xFF06140B);
  static const Color evaGreenTint = Color(0xFF0F2116);
  static const Color onEvaGreenTint = Color(0xFF7CCB98);
  static const Color evaRed = Color(0xFFC95B55);
  static const Color onEvaRed = Color(0xFF1A0605);
  static const Color evaRedTint = Color(0xFF261211);
  static const Color onEvaRedTint = Color(0xFFDC8B86);

  /// Mengembalikan 0.0 saat Evangelion HUD aktif (semua sudut tajam 90 derajat).
  double radius(double casualRadius) => isAnime ? 0.0 : casualRadius;

  BorderRadius borderRadius(double casualRadius) =>
      BorderRadius.circular(radius(casualRadius));

  // Canvas & Surfaces
  Color get canvas => isAnime
      ? evaCanvas
      : (isDark ? const Color(0xFF0F131A) : const Color(0xFFF4F5F8));
  Color get onCanvas => isAnime
      ? evaOnCanvas
      : (isDark ? const Color(0xFFE2E6F0) : const Color(0xFF1A1E28));
  Color get surfaceContainer => isAnime
      ? evaCard
      : (isDark ? const Color(0xFF161B24) : const Color(0xFFFFFFFF));
  Color get surfaceInset => isAnime
      ? evaInset
      : (isDark ? const Color(0xFF1E2430) : const Color(0xFFEBEEF4));
  Color get borderSubtle => isAnime
      ? evaLine
      : (isDark ? const Color(0xFF232936) : const Color(0xFFE2E5EC));
  Color get textMuted => isAnime
      ? evaMuted
      : (isDark ? const Color(0xFF8D95A5) : const Color(0xFF5A6272));
  Color get inkOutline => isAnime
      ? evaOrange
      : (isDark ? const Color(0xFF3C4456) : const Color(0xFF3E4556));

  // Contextual Tints (Evangelion HUD vs Soft Casual)
  Color get mintTint => isAnime
      ? evaGreenTint
      : (isDark ? const Color(0xFF142923) : const Color(0xFFE4F1ED));
  Color get onMintTint => isAnime
      ? onEvaGreenTint
      : (isDark ? const Color(0xFF88C5B2) : const Color(0xFF174B3D));

  Color get peachTint => isAnime
      ? evaOrangeTint
      : (isDark ? const Color(0xFF2A2016) : const Color(0xFFF5ECE3));
  Color get onPeachTint => isAnime
      ? onEvaOrangeTint
      : (isDark ? const Color(0xFFD8B088) : const Color(0xFF6B421A));

  Color get periwinkleTint => isAnime
      ? evaOrangeTint
      : (isDark ? const Color(0xFF1A2233) : const Color(0xFFE7ECF5));
  Color get onPeriwinkleTint => isAnime
      ? onEvaOrangeTint
      : (isDark ? const Color(0xFFA8BCE0) : const Color(0xFF2A3F66));

  Color get skyTint => isAnime
      ? evaOrangeTint
      : (isDark ? const Color(0xFF162230) : const Color(0xFFE6EEF7));
  Color get onSkyTint => isAnime
      ? onEvaOrangeTint
      : (isDark ? const Color(0xFF9BBCE0) : const Color(0xFF1D4269));

  Color get coralTint => isAnime
      ? evaRedTint
      : (isDark ? const Color(0xFF2B191D) : const Color(0xFFF6E8EA));
  Color get onCoralTint => isAnime
      ? onEvaRedTint
      : (isDark ? const Color(0xFFDDA0A6) : const Color(0xFF732830));

  Color get sakuraTint => isAnime
      ? evaOrangeTint
      : (isDark ? const Color(0xFF281B25) : const Color(0xFFF3EAF0));
  Color get onSakuraTint => isAnime
      ? onEvaOrangeTint
      : (isDark ? const Color(0xFFCFA3C4) : const Color(0xFF662A4F));

  Border get cardBorder => Border.all(
        color: isAnime ? evaLine : borderSubtle,
        width: isAnime ? 1.5 : 1.0,
      );

  List<BoxShadow> get cardShadow {
    if (isAnime) {
      return [
        BoxShadow(
          color: const Color(0xFFFF6A00).withValues(alpha: 0.08),
          blurRadius: 10,
        ),
      ];
    }
    return [
      if (!isDark)
        BoxShadow(
          color: const Color(0xFF1A1E28).withValues(alpha: 0.04),
          offset: const Offset(0, 4),
          blurRadius: 14,
        ),
    ];
  }
}

extension RhythmThemeExtension on BuildContext {
  RhythmPalette rhythm({
    AppThemeStyle style = AppThemeStyle.casual,
    AppAccentPreset accent = AppAccentPreset.periwinkle,
  }) {
    final isAnime = style == AppThemeStyle.anime;
    final isDark = isAnime || Theme.of(this).brightness == Brightness.dark;
    final effectiveAccent = isAnime ? accent.evaColor : accent.color;
    final effectiveOnAccent = isAnime ? accent.onEvaColor : accent.onColor;
    return RhythmPalette(
      isDark: isDark,
      isAnime: isAnime,
      accent: effectiveAccent,
      onAccent: effectiveOnAccent,
    );
  }
}

class AppTheme {
  AppTheme._();

  static const Color primary = RhythmPalette.periwinkle;
  static const Color animeAccent = RhythmPalette.evaOrange;
  static const Color success = RhythmPalette.mint;
  static const Color warning = RhythmPalette.peach;
  static const Color danger = RhythmPalette.coral;

  static ThemeData lightTheme({
    AppThemeStyle style = AppThemeStyle.casual,
    AppAccentPreset accent = AppAccentPreset.periwinkle,
  }) {
    return _buildTheme(
      brightness: style == AppThemeStyle.anime
          ? Brightness.dark
          : Brightness.light,
      style: style,
      accent: accent,
    );
  }

  static ThemeData darkTheme({
    AppThemeStyle style = AppThemeStyle.casual,
    AppAccentPreset accent = AppAccentPreset.periwinkle,
  }) {
    return _buildTheme(
      brightness: Brightness.dark,
      style: style,
      accent: accent,
    );
  }

  static ThemeData _buildTheme({
    required Brightness brightness,
    required AppThemeStyle style,
    required AppAccentPreset accent,
  }) {
    final isAnime = style == AppThemeStyle.anime;
    final isDark = isAnime || brightness == Brightness.dark;
    final primaryColor = isAnime ? accent.evaColor : accent.color;
    final onPrimaryColor = isAnime ? accent.onEvaColor : accent.onColor;

    final p = RhythmPalette(
      isDark: isDark,
      isAnime: isAnime,
      accent: primaryColor,
      onAccent: onPrimaryColor,
    );

    final baseScheme = ColorScheme.fromSeed(
      seedColor: primaryColor,
      brightness: isDark ? Brightness.dark : Brightness.light,
      surface: p.surfaceContainer,
    ).copyWith(
      primary: primaryColor,
      onPrimary: onPrimaryColor,
      secondary: isAnime ? RhythmPalette.evaGreen : RhythmPalette.mint,
      onSecondary: isAnime ? RhythmPalette.onEvaGreen : RhythmPalette.onMint,
      tertiary: isAnime ? RhythmPalette.evaOrange : RhythmPalette.peach,
      onTertiary: isAnime ? RhythmPalette.onEvaOrange : RhythmPalette.onPeach,
      error: isAnime ? RhythmPalette.evaRed : RhythmPalette.coral,
      surface: p.surfaceContainer,
      onSurface: p.onCanvas,
      onSurfaceVariant: p.textMuted,
      outline: p.borderSubtle,
      surfaceContainerHighest: p.surfaceInset,
    );

    final fieldRadius = BorderRadius.circular(isAnime ? 0 : 14);

    return ThemeData(
      useMaterial3: true,
      brightness: isDark ? Brightness.dark : Brightness.light,
      colorScheme: baseScheme,
      scaffoldBackgroundColor: p.canvas,
      appBarTheme: AppBarTheme(
        backgroundColor: p.canvas,
        foregroundColor: p.onCanvas,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: p.surfaceContainer,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(isAnime ? 0 : 22),
          side: BorderSide(
            color: isAnime ? RhythmPalette.evaOrange : p.borderSubtle,
            width: isAnime ? 1.5 : 1.0,
          ),
        ),
      ),
      cardTheme: CardThemeData(
        color: p.surfaceContainer,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(isAnime ? 0 : 16),
          side: BorderSide(
            color: p.borderSubtle,
            width: isAnime ? 1.5 : 1.0,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.surfaceInset,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: fieldRadius,
          borderSide: isAnime
              ? const BorderSide(color: RhythmPalette.evaLine, width: 1.5)
              : BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: fieldRadius,
          borderSide: isAnime
              ? const BorderSide(color: RhythmPalette.evaLine, width: 1.5)
              : BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: fieldRadius,
          borderSide: BorderSide(
            color: isAnime ? RhythmPalette.evaOrange : primaryColor,
            width: 2,
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: primaryColor,
          foregroundColor: onPrimaryColor,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 13),
          shape: isAnime
              ? const RoundedRectangleBorder(borderRadius: BorderRadius.zero)
              : const StadiumBorder(),
          textStyle: const TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 14,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: p.onCanvas,
          side: BorderSide(
            color: isAnime ? RhythmPalette.evaLine : p.borderSubtle,
            width: isAnime ? 1.5 : 1.0,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
          shape: isAnime
              ? const RoundedRectangleBorder(borderRadius: BorderRadius.zero)
              : const StadiumBorder(),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return isAnime ? RhythmPalette.evaCanvas : Colors.white;
          }
          return p.textMuted;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return isAnime ? RhythmPalette.evaOrange : RhythmPalette.mint;
          }
          return p.surfaceInset;
        }),
      ),
    );
  }
}

/// Kartu permukaan standar yang otomatis beralih antara Soft Casual (rounded 16/22px)
/// dan Evangelion HUD (sharp 0px, chamfered, atau pilar aksen kiri/kanan).
class RhythmCard extends StatelessWidget {
  const RhythmCard({
    super.key,
    required this.child,
    required this.palette,
    this.padding = const EdgeInsets.all(16),
    this.gradient,
    this.backgroundColor,
    this.borderRadius = 16,
    this.evaBorderColor,
    this.evaLeftAccent,
    this.evaRightAccent,
    this.evaChamfer,
    this.onTap,
  });

  final Widget child;
  final RhythmPalette palette;
  final EdgeInsetsGeometry padding;
  final Gradient? gradient;
  final Color? backgroundColor;
  final double borderRadius;
  final Color? evaBorderColor;
  final Color? evaLeftAccent;
  final Color? evaRightAccent;
  final double? evaChamfer;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    if (palette.isAnime && evaChamfer != null && evaChamfer! > 0) {
      return EvaChamferBox(
        cut: evaChamfer!,
        borderColor: evaBorderColor ?? RhythmPalette.evaOrange,
        backgroundColor: backgroundColor ?? palette.surfaceContainer,
        padding: padding,
        onTap: onTap,
        child: child,
      );
    }

    final effectiveRadius = palette.borderRadius(borderRadius);
    final baseBorderColor = palette.isAnime
        ? (evaBorderColor ?? RhythmPalette.evaLine)
        : palette.borderSubtle;
    final border = palette.isAnime &&
            (evaLeftAccent != null || evaRightAccent != null)
        ? Border(
            top: BorderSide(color: baseBorderColor, width: 1.5),
            bottom: BorderSide(color: baseBorderColor, width: 1.5),
            left: BorderSide(
              color: evaLeftAccent ?? baseBorderColor,
              width: evaLeftAccent != null ? 4.0 : 1.5,
            ),
            right: BorderSide(
              color: evaRightAccent ?? baseBorderColor,
              width: evaRightAccent != null ? 4.0 : 1.5,
            ),
          )
        : Border.all(
            color: baseBorderColor,
            width: palette.isAnime ? 1.5 : 1.0,
          );

    return Container(
      decoration: BoxDecoration(
        color: gradient == null
            ? (backgroundColor ?? palette.surfaceContainer)
            : null,
        gradient: gradient,
        borderRadius: palette.isAnime ? null : effectiveRadius,
        border: border,
        boxShadow: palette.cardShadow,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: effectiveRadius,
        child: InkWell(
          onTap: onTap,
          borderRadius: effectiveRadius,
          child: Padding(
            padding: padding,
            child: child,
          ),
        ),
      ),
    );
  }
}
