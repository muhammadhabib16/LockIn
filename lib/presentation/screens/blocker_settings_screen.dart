import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lockinapp/core/native/blocker_bridge.dart';
import 'package:lockinapp/core/theme/app_theme.dart';
import 'package:lockinapp/data/models/blocker_config.dart';
import 'package:lockinapp/data/models/schedule_model.dart';
import 'package:lockinapp/presentation/providers/blocker_provider.dart';
import 'package:lockinapp/presentation/providers/permission_provider.dart';
import 'package:lockinapp/presentation/providers/theme_provider.dart';
import 'package:lockinapp/presentation/screens/permission_onboarding_screen.dart';
import 'package:lockinapp/presentation/widgets/eva_hud.dart';
import 'package:path/path.dart' as p_path;

class BlockerSettingsScreen extends ConsumerStatefulWidget {
  const BlockerSettingsScreen({super.key});

  @override
  ConsumerState<BlockerSettingsScreen> createState() =>
      _BlockerSettingsScreenState();
}

class _BlockerSettingsScreenState extends ConsumerState<BlockerSettingsScreen> {
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _messageController = TextEditingController();
  bool _initializedText = false;

  @override
  void dispose() {
    _titleController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final themeState = ref.watch(themeProvider);
    final p = context.rhythm(style: themeState.style, accent: themeState.accent);

    final configAsync = ref.watch(blockerControllerProvider);
    final appsAsync = ref.watch(installedAppsProvider);
    final perms = ref.watch(permissionControllerProvider).value;
    final hasUsageAccess = perms?.hasUsageAccess ?? false;
    final hasOverlay = perms?.hasOverlay ?? false;
    final isServiceReady = hasUsageAccess && hasOverlay;
    final controller = ref.read(blockerControllerProvider.notifier);

    return SafeArea(
      bottom: false,
      child: configAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text('Failed to load config: $err')),
        data: (config) {
          if (!_initializedText) {
            _titleController.text = config.customPopupTitle;
            _messageController.text = config.customPopupMessage;
            _initializedText = true;
          }

          final installedApps = appsAsync.value ?? const <InstalledApp>[];
          final appMap = {
            for (final app in installedApps) app.packageName: app.name,
          };
          final selectedList = config.blockedPackages.toList()..sort();

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 120),
            children: [
              // Header
              if (p.isAnime)
                EvaTacticalHeader(
                  telemetryPrefix: 'A.T. FIELD // 絶対恐怖領域',
                  title: 'App Blocker',
                  trailing: EvaParallelogramBox(
                    skew: 6.5,
                    fillColor: !config.isBlockerActive
                        ? RhythmPalette.evaInset
                        : (isServiceReady
                            ? RhythmPalette.evaGreenTint
                            : RhythmPalette.evaRedTint),
                    borderColor: !config.isBlockerActive
                        ? RhythmPalette.evaLine
                        : (isServiceReady
                            ? RhythmPalette.evaGreen
                            : RhythmPalette.evaRed),
                    tipAccentColor: config.isBlockerActive && isServiceReady
                        ? RhythmPalette.evaOrange
                        : null,
                    glow: config.isBlockerActive && isServiceReady,
                    borderWidth: 1.5,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 5,
                    ),
                    onTap: () {
                      if (!config.isBlockerActive && !isServiceReady) {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const PermissionOnboardingScreen(),
                          ),
                        );
                        return;
                      }
                      controller.toggleBlockerActive(!config.isBlockerActive);
                    },
                    child: Text(
                      !config.isBlockerActive
                          ? 'STANDBY'
                          : (isServiceReady ? 'ACTIVE / 稼働中' : 'SETUP REQ'),
                      style: TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: !config.isBlockerActive
                            ? RhythmPalette.evaMuted
                            : (isServiceReady
                                ? RhythmPalette.onEvaGreenTint
                                : RhythmPalette.onEvaRedTint),
                      ),
                    ),
                  ),
                )
              else
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'App Blocker',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: p.onCanvas,
                        letterSpacing: -0.25,
                      ),
                    ),
                    InkWell(
                      borderRadius: BorderRadius.circular(999),
                      onTap: () {
                        if (!config.isBlockerActive && !isServiceReady) {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) =>
                                  const PermissionOnboardingScreen(),
                            ),
                          );
                          return;
                        }
                        controller.toggleBlockerActive(!config.isBlockerActive);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: !config.isBlockerActive
                              ? p.surfaceInset
                              : (isServiceReady ? p.mintTint : p.coralTint),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          !config.isBlockerActive
                              ? 'Paused'
                              : (isServiceReady
                                  ? 'Active'
                                  : 'Needs Permission'),
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: !config.isBlockerActive
                                ? p.textMuted
                                : (isServiceReady
                                    ? p.onMintTint
                                    : p.onCoralTint),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              const SizedBox(height: 14),

              if (!isServiceReady) ...[
                RhythmCard(
                  palette: p,
                  backgroundColor: p.coralTint,
                  onTap: () {
                    if (!hasUsageAccess) {
                      ref
                          .read(permissionControllerProvider.notifier)
                          .openUsageAccessSettings();
                    } else {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const PermissionOnboardingScreen(),
                        ),
                      );
                    }
                  },
                  child: Row(
                    children: [
                      Icon(
                        Icons.warning_amber_rounded,
                        color: p.onCoralTint,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              !hasUsageAccess
                                  ? 'Usage Access is OFF'
                                  : 'Overlay Permission Needed',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: p.onCoralTint,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              !hasUsageAccess
                                  ? 'Tap here → select LockIn → Permit usage access (100% safe for banking apps).'
                                  : 'Tap here to allow Display Over Other Apps.',
                              style: TextStyle(
                                fontSize: 12,
                                color: p.onCoralTint,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        Icons.arrow_forward_ios_rounded,
                        size: 14,
                        color: p.onCoralTint,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // Section 1: Monitored Apps / Monitored Targets
              Text(
                p.isAnime ? '|| MONITORED TARGETS ||' : 'Monitored Apps',
                style: TextStyle(
                  fontFamily: p.isAnime ? 'monospace' : null,
                  fontSize: p.isAnime ? 13 : 15,
                  fontWeight: FontWeight.w700,
                  color: p.isAnime ? RhythmPalette.evaOrange : p.onCanvas,
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 76,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    ...List.generate(selectedList.length, (idx) {
                      final pkg = selectedList[idx];
                      final label = appMap[pkg] ?? _shortPackageLabel(pkg);
                      final initials = _initialsFor(label);
                      final (bg, fg) = _pastelPair(p, idx);

                      return Padding(
                        padding: const EdgeInsets.only(right: 12),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: () => _showAppPickerSheet(context, p),
                          child: SizedBox(
                            width: 60,
                            child: Column(
                              children: [
                                Container(
                                  width: 48,
                                  height: 48,
                                  decoration: BoxDecoration(
                                    color: bg,
                                    borderRadius: p.borderRadius(14),
                                    border: p.isAnime
                                        ? Border.all(
                                            color: fg,
                                            width: 1.5,
                                          )
                                        : null,
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    initials,
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                      color: fg,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: p.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }),
                    InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () => _showAppPickerSheet(context, p),
                      child: SizedBox(
                        width: 60,
                        child: Column(
                          children: [
                            CustomPaint(
                              painter: _DashedRectPainter(
                                color: p.isAnime
                                    ? RhythmPalette.evaOrange
                                    : p.textMuted,
                                radius: p.radius(14),
                              ),
                              child: Container(
                                width: 48,
                                height: 48,
                                alignment: Alignment.center,
                                child: Icon(
                                  Icons.add_rounded,
                                  color: p.isAnime
                                      ? RhythmPalette.evaOrange
                                      : p.textMuted,
                                ),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Add',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: p.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Section 2: Limits & Cooldown Card
              RhythmCard(
                palette: p,
                evaBorderColor: RhythmPalette.evaOrange,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Limits & Cooldown',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: p.onCanvas,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.all(3),
                          decoration: BoxDecoration(
                            color: p.surfaceInset,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _SmallSegmentPill(
                                label: 'Per Session',
                                selected: config.usageLimitMode ==
                                    UsageLimitMode.perSession,
                                palette: p,
                                onTap: () => controller.updateTimingSettings(
                                  usageLimitMode: UsageLimitMode.perSession,
                                ),
                              ),
                              _SmallSegmentPill(
                                label: 'Daily',
                                selected: config.usageLimitMode ==
                                    UsageLimitMode.dailyTotal,
                                palette: p,
                                onTap: () => controller.updateTimingSettings(
                                  usageLimitMode: UsageLimitMode.dailyTotal,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    _PeachSliderRow(
                      label: 'Usage Limit',
                      valueText: '${config.usageLimitMinutes} min',
                      value: config.usageLimitMinutes.toDouble().clamp(1, 60),
                      min: 1,
                      max: 60,
                      palette: p,
                      onChanged: (v) => controller.updateTimingSettings(
                        usageLimitMinutes: v.round(),
                      ),
                    ),
                    const SizedBox(height: 8),
                    _PeachSliderRow(
                      label: 'Cooldown Break',
                      valueText: '${config.cooldownDurationMinutes} min',
                      value: config.cooldownDurationMinutes
                          .toDouble()
                          .clamp(5, 60),
                      min: 5,
                      max: 60,
                      palette: p,
                      onChanged: (v) => controller.updateTimingSettings(
                        cooldownDurationMinutes: v.round(),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Divider(color: p.surfaceInset, height: 1),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Sync Lock Across Apps',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: p.onCanvas,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'When one app is blocked, all monitored apps lock together.',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: p.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        EvaAdaptiveSwitch(
                          value: config.syncBlockAcrossApps,
                          palette: p,
                          activeEvaColor: RhythmPalette.evaGreen,
                          onChanged: controller.toggleSyncBlockAcrossApps,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Section 3: Custom Pop-up Editor Card
              RhythmCard(
                palette: p,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Custom Pop-up Editor',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: p.onCanvas,
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Adaptive Media Preview Box
                    ClipRRect(
                      borderRadius: BorderRadius.circular(18),
                      child: Container(
                        width: double.infinity,
                        constraints: const BoxConstraints(
                          minHeight: 180,
                          maxHeight: 340,
                        ),
                        color: p.surfaceInset,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            _buildMediaPreview(config, p),
                            Positioned(
                              top: 10,
                              left: 10,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: p.surfaceContainer
                                      .withValues(alpha: 0.92),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  _mediaBadgeText(config),
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: p.onCanvas,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Pick Media Button
                    if (p.isAnime)
                      EvaChamferButton(
                        label: 'Pick Image / GIF / Video',
                        icon: Icons.perm_media_rounded,
                        expanded: true,
                        fillColor: RhythmPalette.evaOrangeTint,
                        textColor: RhythmPalette.onEvaOrangeTint,
                        borderColor: RhythmPalette.evaOrange,
                        onTap: () => _showMediaPickerOptions(
                          context,
                          config,
                          controller,
                          p,
                        ),
                      )
                    else
                      SizedBox(
                        width: double.infinity,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(999),
                          onTap: () => _showMediaPickerOptions(
                            context,
                            config,
                            controller,
                            p,
                          ),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            decoration: BoxDecoration(
                              color: p.periwinkleTint,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.perm_media_rounded,
                                  size: 18,
                                  color: p.onPeriwinkleTint,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  'Pick Image / GIF / Video',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: p.onPeriwinkleTint,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    const SizedBox(height: 14),

                    Text(
                      'Pop-up Title',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: p.textMuted,
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _titleController,
                      onEditingComplete: () => _savePopupCopy(controller),
                      onTapOutside: (_) => _savePopupCopy(controller),
                      decoration: const InputDecoration(
                        hintText: 'Take a Breather!',
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Friendly Reminder Message',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: p.textMuted,
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _messageController,
                      maxLines: 2,
                      onEditingComplete: () => _savePopupCopy(controller),
                      onTapOutside: (_) => _savePopupCopy(controller),
                      decoration: const InputDecoration(
                        hintText:
                            "Time's up for scrolling. Let's get back to your rhythm.",
                      ),
                    ),
                    const SizedBox(height: 10),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            'Show Pinned Tasks on Pop-up',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color: p.onCanvas,
                            ),
                          ),
                        ),
                        EvaAdaptiveSwitch(
                          value: config.showPinnedTasksOnPopup,
                          palette: p,
                          activeEvaColor: RhythmPalette.evaGreen,
                          onChanged: controller.toggleShowPinnedTasks,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // Section 4: Focus Schedules
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    p.isAnime ? '|| FOCUS SCHEDULES ||' : 'Focus Schedules',
                    style: TextStyle(
                      fontFamily: p.isAnime ? 'monospace' : null,
                      fontSize: p.isAnime ? 13 : 15,
                      fontWeight: FontWeight.w700,
                      color: p.isAnime ? RhythmPalette.evaOrange : p.onCanvas,
                    ),
                  ),
                  InkWell(
                    borderRadius: p.borderRadius(999),
                    onTap: () => _showAddScheduleDialog(context, controller),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: p.periwinkleTint,
                        borderRadius: p.borderRadius(999),
                        border: p.isAnime
                            ? Border.all(color: RhythmPalette.evaOrange)
                            : null,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.add_rounded,
                            size: 16,
                            color: p.onPeriwinkleTint,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'New Schedule',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: p.onPeriwinkleTint,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (config.schedules.isEmpty)
                RhythmCard(
                  palette: p,
                  child: Text(
                    'No focus schedules yet (e.g. Deep Work Mon–Fri, 08:00–12:00).',
                    style: TextStyle(fontSize: 13, color: p.textMuted),
                  ),
                )
              else
                ...config.schedules.map((schedule) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: RhythmCard(
                      palette: p,
                      evaLeftAccent: schedule.enabled
                          ? RhythmPalette.evaGreen
                          : RhythmPalette.evaLine,
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  schedule.name,
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: p.onCanvas,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${schedule.formattedDays}, ${schedule.formattedRange}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: p.textMuted,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          EvaAdaptiveSwitch(
                            value: schedule.enabled,
                            palette: p,
                            activeEvaColor: RhythmPalette.evaGreen,
                            onChanged: (v) =>
                                controller.toggleSchedule(schedule.id, v),
                          ),
                          IconButton(
                            tooltip: 'Delete schedule',
                            onPressed: () =>
                                controller.deleteSchedule(schedule.id),
                            icon: Icon(
                              Icons.delete_outline_rounded,
                              size: 20,
                              color: p.textMuted,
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
    );
  }

  void _savePopupCopy(BlockerController controller) {
    FocusScope.of(context).unfocus();
    controller.updatePopupText(
      title: _titleController.text,
      message: _messageController.text,
    );
  }

  Widget _buildMediaPreview(BlockerConfig config, RhythmPalette p) {
    if (config.popupMediaType == PopupMediaType.image &&
        config.popupMediaPath.isNotEmpty &&
        File(config.popupMediaPath).existsSync()) {
      return Image.file(
        File(config.popupMediaPath),
        width: double.infinity,
        fit: BoxFit.contain,
      );
    }
    if (config.popupMediaType == PopupMediaType.video &&
        config.popupMediaPath.isNotEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 42, horizontal: 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.play_circle_fill_rounded,
              size: 46,
              color: RhythmPalette.periwinkle,
            ),
            const SizedBox(height: 8),
            Text(
              p_path.basename(config.popupMediaPath),
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: p.textMuted),
            ),
            const SizedBox(height: 4),
            Text(
              'Auto-resizes to video aspect ratio on pop-up',
              style: TextStyle(fontSize: 11, color: p.textMuted),
            ),
          ],
        ),
      );
    }
    return Image.asset(
      'assets/images/onboarding_1.png',
      width: double.infinity,
      height: 210,
      fit: BoxFit.cover,
    );
  }

  String _mediaBadgeText(BlockerConfig config) {
    return switch (config.popupMediaType) {
      PopupMediaType.none => 'Default Visual',
      PopupMediaType.image => 'Image / GIF',
      PopupMediaType.video =>
        config.popupVideoMuted ? 'Video • Muted' : 'Video • Sound On',
    };
  }

  (Color, Color) _pastelPair(RhythmPalette p, int index) {
    final pairs = [
      (p.coralTint, p.onCoralTint),
      (p.skyTint, p.onSkyTint),
      (p.periwinkleTint, p.onPeriwinkleTint),
      (p.peachTint, p.onPeachTint),
      (p.mintTint, p.onMintTint),
    ];
    return pairs[index % pairs.length];
  }

  String _shortPackageLabel(String pkg) {
    final parts = pkg.split('.');
    return parts.isNotEmpty ? parts.last : pkg;
  }

  String _initialsFor(String label) {
    final trimmed = label.trim();
    if (trimmed.isEmpty) return '?';
    final words = trimmed.split(RegExp(r'\s+'));
    if (words.length >= 2) {
      return '${words[0][0]}${words[1][0]}'.toUpperCase();
    }
    return trimmed
        .substring(0, trimmed.length >= 2 ? 2 : 1)
        .toUpperCase();
  }

  Future<void> _showMediaPickerOptions(
    BuildContext context,
    BlockerConfig config,
    BlockerController controller,
    RhythmPalette p,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: p.surfaceContainer,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetCtx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: p.borderSubtle,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                const SizedBox(height: 14),
                ListTile(
                  leading: const Icon(Icons.image_rounded,
                      color: RhythmPalette.mint),
                  title: const Text('Pick Image or Animated GIF'),
                  onTap: () {
                    Navigator.of(sheetCtx).pop();
                    controller.pickPopupMedia(PopupMediaType.image);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.videocam_rounded,
                      color: RhythmPalette.periwinkle),
                  title: const Text('Pick Short Video (Looping)'),
                  onTap: () {
                    Navigator.of(sheetCtx).pop();
                    controller.pickPopupMedia(PopupMediaType.video);
                  },
                ),
                if (config.popupMediaType == PopupMediaType.video)
                  SwitchListTile(
                    secondary: const Icon(Icons.volume_off_rounded),
                    title: const Text('Mute Video by Default'),
                    value: config.popupVideoMuted,
                    onChanged: (val) {
                      controller.toggleVideoMuted(val);
                      Navigator.of(sheetCtx).pop();
                    },
                  ),
                if (config.popupMediaType != PopupMediaType.none)
                  ListTile(
                    leading: const Icon(Icons.delete_outline_rounded,
                        color: RhythmPalette.coral),
                    title: const Text('Remove Custom Media'),
                    onTap: () {
                      Navigator.of(sheetCtx).pop();
                      controller.pickPopupMedia(PopupMediaType.none);
                    },
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _showAppPickerSheet(
    BuildContext context,
    RhythmPalette p,
  ) async {
    var query = '';
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: p.surfaceContainer,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetCtx) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.78,
          maxChildSize: 0.92,
          minChildSize: 0.5,
          builder: (context, scrollController) {
            return Consumer(
              builder: (context, ref, _) {
                final appsAsync = ref.watch(installedAppsProvider);
                final cfg = ref.watch(blockerControllerProvider).value;
                final selected = cfg?.blockedPackages ?? const <String>{};

                return StatefulBuilder(
                  builder: (context, setSheetState) {
                    return Padding(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                      child: Column(
                        children: [
                          Container(
                            width: 40,
                            height: 4,
                            decoration: BoxDecoration(
                              color: p.borderSubtle,
                              borderRadius: BorderRadius.circular(999),
                            ),
                          ),
                          const SizedBox(height: 14),
                          TextField(
                            onChanged: (v) =>
                                setSheetState(() => query = v.trim()),
                            decoration: const InputDecoration(
                              hintText:
                                  'Search apps (Instagram, TikTok, YouTube...)',
                              prefixIcon: Icon(Icons.search_rounded),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Expanded(
                            child: appsAsync.when(
                              loading: () => const Center(
                                child: CircularProgressIndicator(),
                              ),
                              error: (e, _) =>
                                  Center(child: Text('Error: $e')),
                              data: (apps) {
                                final filtered = query.isEmpty
                                    ? apps
                                    : apps
                                        .where(
                                          (a) =>
                                              a.name
                                                  .toLowerCase()
                                                  .contains(
                                                      query.toLowerCase()) ||
                                              a.packageName
                                                  .toLowerCase()
                                                  .contains(
                                                      query.toLowerCase()),
                                        )
                                        .toList();

                                return ListView.builder(
                                  controller: scrollController,
                                  itemCount: filtered.length,
                                  itemBuilder: (context, idx) {
                                    final app = filtered[idx];
                                    final isChecked =
                                        selected.contains(app.packageName);
                                    final cooldownMin = cfg
                                            ?.activeCooldownRemainingMinutes(
                                                app.packageName) ??
                                        0;

                                    return CheckboxListTile(
                                      value: isChecked,
                                      onChanged: (_) => ref
                                          .read(blockerControllerProvider
                                              .notifier)
                                          .toggleBlockedPackage(
                                              app.packageName),
                                      title: Text(
                                        app.name,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      subtitle: Text(
                                        cooldownMin > 0
                                            ? '${app.packageName} • Cooldown ${cooldownMin}m'
                                            : app.packageName,
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: cooldownMin > 0
                                              ? RhythmPalette.peach
                                              : p.textMuted,
                                        ),
                                      ),
                                    );
                                  },
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            );
          },
        );
      },
    );
  }

  Future<void> _showAddScheduleDialog(
    BuildContext context,
    BlockerController controller,
  ) async {
    await showDialog<void>(
      context: context,
      builder: (_) => _AddScheduleDialog(
        onSave: controller.addSchedule,
      ),
    );
  }
}

class _AddScheduleDialog extends StatefulWidget {
  const _AddScheduleDialog({required this.onSave});

  final Future<void> Function(FocusScheduleModel schedule) onSave;

  @override
  State<_AddScheduleDialog> createState() => _AddScheduleDialogState();
}

class _AddScheduleDialogState extends State<_AddScheduleDialog> {
  late final TextEditingController _nameController;
  TimeOfDay _startTime = const TimeOfDay(hour: 8, minute: 0);
  TimeOfDay _endTime = const TimeOfDay(hour: 12, minute: 0);
  final Set<int> _selectedDays = {1, 2, 3, 4, 5};
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: 'Deep Work');
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('New Focus Schedule'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Schedule Name',
                hintText: 'Deep Work / Wind Down',
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () async {
                      final picked = await showTimePicker(
                        context: context,
                        initialTime: _startTime,
                      );
                      if (picked != null) {
                        setState(() => _startTime = picked);
                      }
                    },
                    child: Text('Start ${_startTime.format(context)}'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () async {
                      final picked = await showTimePicker(
                        context: context,
                        initialTime: _endTime,
                      );
                      if (picked != null) {
                        setState(() => _endTime = picked);
                      }
                    },
                    child: Text('End ${_endTime.format(context)}'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            const Text('Active Days'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: FocusScheduleModel.dayLabels.entries.map((e) {
                final isSelected = _selectedDays.contains(e.key);
                return FilterChip(
                  label: Text(e.value),
                  selected: isSelected,
                  onSelected: (val) {
                    setState(() {
                      if (val) {
                        _selectedDays.add(e.key);
                      } else if (_selectedDays.length > 1) {
                        _selectedDays.remove(e.key);
                      }
                    });
                  },
                );
              }).toList(),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving
              ? null
              : () {
                  FocusScope.of(context).unfocus();
                  Navigator.of(context).pop();
                },
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _isSaving
              ? null
              : () async {
                  final name = _nameController.text.trim();
                  if (name.isEmpty) return;
                  setState(() => _isSaving = true);
                  FocusScope.of(context).unfocus();
                  await widget.onSave(
                    FocusScheduleModel(
                      id: DateTime.now().millisecondsSinceEpoch.toString(),
                      name: name,
                      startHour: _startTime.hour,
                      startMinute: _startTime.minute,
                      endHour: _endTime.hour,
                      endMinute: _endTime.minute,
                      days: _selectedDays.toList()..sort(),
                      enabled: true,
                    ),
                  );
                  if (context.mounted) {
                    Navigator.of(context).pop();
                  }
                },
          child: const Text('Save'),
        ),
      ],
    );
  }
}

class _SmallSegmentPill extends StatelessWidget {
  const _SmallSegmentPill({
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
    if (palette.isAnime) {
      return EvaParallelogramBox(
        skew: 5.5,
        fillColor: selected ? RhythmPalette.evaOrange : Colors.transparent,
        borderColor: selected
            ? RhythmPalette.onEvaOrangeTint
            : RhythmPalette.evaLine,
        borderWidth: 1.2,
        glow: selected,
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        onTap: onTap,
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: selected
                ? RhythmPalette.onEvaOrange
                : RhythmPalette.evaMuted,
          ),
        ),
      );
    }

    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: selected ? RhythmPalette.peach : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: selected ? RhythmPalette.onPeach : palette.textMuted,
          ),
        ),
      ),
    );
  }
}

class _PeachSliderRow extends StatelessWidget {
  const _PeachSliderRow({
    required this.label,
    required this.valueText,
    required this.value,
    required this.min,
    required this.max,
    required this.palette,
    required this.onChanged,
  });

  final String label;
  final String valueText;
  final double value;
  final double min;
  final double max;
  final RhythmPalette palette;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: TextStyle(fontSize: 14, color: palette.onCanvas),
            ),
            Text(
              valueText,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: palette.onPeachTint,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            activeTrackColor: RhythmPalette.peach,
            inactiveTrackColor: palette.peachTint,
            thumbColor: RhythmPalette.peach,
            overlayColor: RhythmPalette.peach.withValues(alpha: 0.16),
            trackHeight: 8,
          ),
          child: Slider(
            value: value,
            min: min,
            max: max,
            divisions: (max - min).round(),
            onChanged: onChanged,
          ),
        ),
      ],
    );
  }
}

class _DashedRectPainter extends CustomPainter {
  _DashedRectPainter({
    required this.color,
    required this.radius,
  });

  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.4
      ..style = PaintingStyle.stroke;

    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    );
    final path = Path()..addRRect(rrect);
    for (final metric in path.computeMetrics()) {
      var dist = 0.0;
      while (dist < metric.length) {
        final next = (dist + 5).clamp(0.0, metric.length);
        canvas.drawPath(metric.extractPath(dist, next), paint);
        dist += 9;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedRectPainter oldDelegate) =>
      oldDelegate.color != color;
}
