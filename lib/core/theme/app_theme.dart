import 'package:flutter/material.dart';
import 'package:lockinapp/presentation/providers/theme_provider.dart';

/// Palet warna kontekstual (Light & Dark) sesuai Global Design System LockIn.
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

  // Brand Accents
  static const Color mint = Color(0xFF34D399);
  static const Color onMint = Color(0xFF022C22);
  static const Color peach = Color(0xFFFB923C);
  static const Color onPeach = Color(0xFF431407);
  static const Color periwinkle = Color(0xFF818CF8);
  static const Color onPeriwinkle = Color(0xFF1E1B4B);
  static const Color sky = Color(0xFF60A5FA);
  static const Color onSky = Color(0xFF0C192C);
  static const Color coral = Color(0xFFF87171);
  static const Color onCoral = Color(0xFF450A0A);
  static const Color sakura = Color(0xFFF472B6);
  static const Color onSakura = Color(0xFF500724);

  // Canvas & Surfaces
  Color get canvas => isDark ? const Color(0xFF141720) : const Color(0xFFF8F9FC);
  Color get onCanvas =>
      isDark ? const Color(0xFFF1F3F9) : const Color(0xFF1F2430);
  Color get surfaceContainer =>
      isDark ? const Color(0xFF1E222E) : const Color(0xFFFFFFFF);
  Color get surfaceInset =>
      isDark ? const Color(0xFF252A38) : const Color(0xFFF1F4F9);
  Color get borderSubtle =>
      isDark ? const Color(0xFF2B3040) : const Color(0xFFECEEF5);
  Color get textMuted =>
      isDark ? const Color(0xFF9CA3AF) : const Color(0xFF5B6270);
  Color get inkOutline =>
      isDark ? const Color(0xFF4B526E) : const Color(0xFF2D3248);

  // Pastel Tints
  Color get mintTint =>
      isDark ? const Color(0xFF064E3B) : const Color(0xFFD1FAE5);
  Color get onMintTint =>
      isDark ? const Color(0xFF6EE7B7) : const Color(0xFF065F46);

  Color get peachTint =>
      isDark ? const Color(0xFF431407) : const Color(0xFFFFEDD5);
  Color get onPeachTint =>
      isDark ? const Color(0xFFFDBA74) : const Color(0xFF9A3412);

  Color get periwinkleTint =>
      isDark ? const Color(0xFF1E1B4B) : const Color(0xFFE0E7FF);
  Color get onPeriwinkleTint =>
      isDark ? const Color(0xFFC7D2FE) : const Color(0xFF3730A3);

  Color get skyTint =>
      isDark ? const Color(0xFF172554) : const Color(0xFFDBEAFE);
  Color get onSkyTint =>
      isDark ? const Color(0xFFBFDBFE) : const Color(0xFF1E40AF);

  Color get coralTint =>
      isDark ? const Color(0xFF450A0A) : const Color(0xFFFEE2E2);
  Color get onCoralTint =>
      isDark ? const Color(0xFFFCA5A5) : const Color(0xFF991B1B);

  Color get sakuraTint =>
      isDark ? const Color(0xFF500724) : const Color(0xFFFCE7F3);
  Color get onSakuraTint =>
      isDark ? const Color(0xFFF9A8D4) : const Color(0xFF9D174D);

  Border get cardBorder => Border.all(
        color: isAnime ? inkOutline : borderSubtle,
        width: isAnime ? 2.0 : 1.0,
      );

  List<BoxShadow> get cardShadow {
    if (isAnime) {
      return [
        BoxShadow(
          color: isDark
              ? Colors.black.withValues(alpha: 0.35)
              : const Color(0xFF2D3248).withValues(alpha: 0.16),
          offset: const Offset(3, 3),
          blurRadius: 0,
        ),
      ];
    }
    return [
      if (!isDark)
        BoxShadow(
          color: const Color(0xFF1F2430).withValues(alpha: 0.04),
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
    final isDark = Theme.of(this).brightness == Brightness.dark;
    return RhythmPalette(
      isDark: isDark,
      isAnime: style == AppThemeStyle.anime,
      accent: accent.color,
      onAccent: accent.onColor,
    );
  }
}

class AppTheme {
  AppTheme._();

  // Konstanta semantik kompatibel
  static const Color primary = RhythmPalette.periwinkle;
  static const Color animeAccent = RhythmPalette.sakura;
  static const Color success = RhythmPalette.mint;
  static const Color warning = RhythmPalette.peach;
  static const Color danger = RhythmPalette.coral;

  static ThemeData lightTheme({
    AppThemeStyle style = AppThemeStyle.casual,
    AppAccentPreset accent = AppAccentPreset.periwinkle,
  }) {
    return _buildTheme(
      brightness: Brightness.light,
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
    final isDark = brightness == Brightness.dark;
    final isAnime = style == AppThemeStyle.anime;
    final p = RhythmPalette(
      isDark: isDark,
      isAnime: isAnime,
      accent: accent.color,
      onAccent: accent.onColor,
    );

    final baseScheme = ColorScheme.fromSeed(
      seedColor: accent.color,
      brightness: brightness,
      surface: p.surfaceContainer,
    ).copyWith(
      primary: accent.color,
      onPrimary: accent.onColor,
      secondary: RhythmPalette.mint,
      onSecondary: RhythmPalette.onMint,
      tertiary: RhythmPalette.peach,
      onTertiary: RhythmPalette.onPeach,
      error: RhythmPalette.coral,
      surface: p.surfaceContainer,
      onSurface: p.onCanvas,
      onSurfaceVariant: p.textMuted,
      outline: isAnime ? p.inkOutline : p.borderSubtle,
      surfaceContainerHighest: p.surfaceInset,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: baseScheme,
      scaffoldBackgroundColor: p.canvas,
      appBarTheme: AppBarTheme(
        backgroundColor: p.canvas,
        foregroundColor: p.onCanvas,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: p.surfaceContainer,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(
            color: isAnime ? p.inkOutline : p.borderSubtle,
            width: isAnime ? 2.0 : 1.0,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.surfaceInset,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: isAnime
              ? BorderSide(color: p.inkOutline, width: 1.5)
              : BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: isAnime
              ? BorderSide(color: p.inkOutline, width: 1.5)
              : BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: accent.color, width: 2),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: accent.color,
          foregroundColor: accent.onColor,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: const StadiumBorder(),
          textStyle: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 14,
          ),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return Colors.white;
          }
          return p.textMuted;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return RhythmPalette.mint;
          }
          return p.surfaceInset;
        }),
      ),
    );
  }
}

/// Kartu permukaan standar yang otomatis menyesuaikan Soft Casual vs Anime/Cartoon.
class RhythmCard extends StatelessWidget {
  const RhythmCard({
    super.key,
    required this.child,
    required this.palette,
    this.padding = const EdgeInsets.all(16),
    this.gradient,
    this.backgroundColor,
    this.borderRadius = 20,
    this.onTap,
  });

  final Widget child;
  final RhythmPalette palette;
  final EdgeInsetsGeometry padding;
  final Gradient? gradient;
  final Color? backgroundColor;
  final double borderRadius;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(borderRadius);
    final container = Container(
      decoration: BoxDecoration(
        color: gradient == null
            ? (backgroundColor ?? palette.surfaceContainer)
            : null,
        gradient: gradient,
        borderRadius: radius,
        border: palette.cardBorder,
        boxShadow: palette.cardShadow,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: radius,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: Padding(
            padding: padding,
            child: child,
          ),
        ),
      ),
    );
    return container;
  }
}
