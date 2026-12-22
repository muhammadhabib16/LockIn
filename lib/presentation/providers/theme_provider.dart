import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lockinapp/core/native/blocker_bridge.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum AppThemeStyle {
  casual('casual'),
  anime('anime');

  const AppThemeStyle(this.storageValue);
  final String storageValue;

  static AppThemeStyle fromStorage(String? value) {
    return AppThemeStyle.values.firstWhere(
      (style) => style.storageValue == value,
      orElse: () => AppThemeStyle.casual,
    );
  }
}

enum AppAccentPreset {
  periwinkle(
    'periwinkle',
    Color(0xFF5C749E),
    Color(0xFFF7FAFD),
    Color(0xFFD4773B),
    Color(0xFF120903),
  ),
  mint(
    'mint',
    Color(0xFF5A9987),
    Color(0xFF071D17),
    Color(0xFF54B878),
    Color(0xFF06140B),
  ),
  peach(
    'peach',
    Color(0xFFC49668),
    Color(0xFF1F1205),
    Color(0xFFD4773B),
    Color(0xFF120903),
  ),
  sakura(
    'sakura',
    Color(0xFFB0759A),
    Color(0xFF1F0817),
    Color(0xFFC95B55),
    Color(0xFF1A0605),
  );

  const AppAccentPreset(
    this.storageValue,
    this.color,
    this.onColor,
    this.evaColor,
    this.onEvaColor,
  );
  final String storageValue;
  final Color color;
  final Color onColor;
  final Color evaColor;
  final Color onEvaColor;

  static AppAccentPreset fromStorage(String? value) {
    return AppAccentPreset.values.firstWhere(
      (accent) => accent.storageValue == value,
      orElse: () => AppAccentPreset.periwinkle,
    );
  }
}

class AppThemeState {
  const AppThemeState({
    this.themeMode = ThemeMode.dark,
    this.style = AppThemeStyle.casual,
    this.accent = AppAccentPreset.periwinkle,
    this.hasCompletedOnboarding = false,
    this.isLoaded = false,
  });

  final ThemeMode themeMode;
  final AppThemeStyle style;
  final AppAccentPreset accent;
  final bool hasCompletedOnboarding;
  final bool isLoaded;

  bool get isAnime => style == AppThemeStyle.anime;

  AppThemeState copyWith({
    ThemeMode? themeMode,
    AppThemeStyle? style,
    AppAccentPreset? accent,
    bool? hasCompletedOnboarding,
    bool? isLoaded,
  }) {
    return AppThemeState(
      themeMode: themeMode ?? this.themeMode,
      style: style ?? this.style,
      accent: accent ?? this.accent,
      hasCompletedOnboarding:
          hasCompletedOnboarding ?? this.hasCompletedOnboarding,
      isLoaded: isLoaded ?? this.isLoaded,
    );
  }
}

class ThemeNotifier extends Notifier<AppThemeState> {
  static const String keyThemeMode = 'app_theme_mode';
  static const String keyThemeStyle = 'app_theme_style';
  static const String keyAccentPreset = 'app_accent_preset';
  static const String keyCompletedOnboarding = 'has_completed_onboarding';

  @override
  AppThemeState build() {
    _loadSavedPreferences();
    return const AppThemeState();
  }

  Future<void> _loadSavedPreferences() async {
    final prefs = await SharedPreferences.getInstance();
    final modeStr = prefs.getString(keyThemeMode);
    final styleStr = prefs.getString(keyThemeStyle);
    final accentStr = prefs.getString(keyAccentPreset);
    final onboarded = prefs.getBool(keyCompletedOnboarding) ?? false;

    state = AppThemeState(
      themeMode: _parseThemeMode(modeStr),
      style: AppThemeStyle.fromStorage(styleStr),
      accent: AppAccentPreset.fromStorage(accentStr),
      hasCompletedOnboarding: onboarded,
      isLoaded: true,
    );
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    state = state.copyWith(themeMode: mode);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(keyThemeMode, _serializeThemeMode(mode));
    await const BlockerBridge().refreshHomeWidgets();
  }

  Future<void> setThemeStyle(AppThemeStyle style) async {
    final nextAccent = style == AppThemeStyle.anime
        ? AppAccentPreset.peach
        : state.accent;
    state = state.copyWith(style: style, accent: nextAccent);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(keyThemeStyle, style.storageValue);
    await prefs.setString(keyAccentPreset, nextAccent.storageValue);
    await const BlockerBridge().refreshHomeWidgets();
  }

  Future<void> setAccent(AppAccentPreset accent) async {
    state = state.copyWith(accent: accent);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(keyAccentPreset, accent.storageValue);
  }

  Future<void> completeOnboarding() async {
    state = state.copyWith(hasCompletedOnboarding: true);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(keyCompletedOnboarding, true);
  }

  Future<void> cycleThemeMode() async {
    final next = switch (state.themeMode) {
      ThemeMode.dark => ThemeMode.light,
      ThemeMode.light => ThemeMode.system,
      ThemeMode.system => ThemeMode.dark,
    };
    await setThemeMode(next);
  }

  static ThemeMode _parseThemeMode(String? value) {
    return switch (value) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      'system' => ThemeMode.system,
      _ => ThemeMode.dark,
    };
  }

  static String _serializeThemeMode(ThemeMode mode) {
    return switch (mode) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
    };
  }
}

final themeProvider = NotifierProvider<ThemeNotifier, AppThemeState>(
  ThemeNotifier.new,
);
