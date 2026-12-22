import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lockinapp/core/theme/app_theme.dart';
import 'package:lockinapp/data/models/lockin_reminder_model.dart';
import 'package:lockinapp/presentation/providers/blocker_provider.dart';
import 'package:lockinapp/presentation/providers/permission_provider.dart';
import 'package:lockinapp/presentation/providers/reminder_provider.dart';
import 'package:lockinapp/presentation/providers/streak_provider.dart';
import 'package:lockinapp/presentation/providers/theme_provider.dart';
import 'package:lockinapp/presentation/widgets/eva_hud.dart';

class RemindersScreen extends ConsumerStatefulWidget {
  const RemindersScreen({super.key});

  @override
  ConsumerState<RemindersScreen> createState() => _RemindersScreenState();
}

class _RemindersScreenState extends ConsumerState<RemindersScreen>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.read(permissionControllerProvider.notifier).refresh();
      ref.read(reminderControllerProvider.notifier).resyncNotifications();
    }
  }

  String _formatNextOccurrence(DateTime dt) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(dt.year, dt.month, dt.day);
    final diffDays = target.difference(today).inDays;
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');

    final dayLabel = switch (diffDays) {
      0 => 'Hari ini',
      1 => 'Besok',
      _ => LockInReminderModel.dayLabels[dt.weekday] ?? '',
    };
    return '$dayLabel, $hh:$mm';
  }

  Future<void> _showReminderEditor(
    BuildContext context,
    RhythmPalette p, {
    LockInReminderModel? existing,
  }) async {
    final controller = ref.read(reminderControllerProvider.notifier);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: p.surfaceContainer,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(p.isAnime ? 0 : 28),
        ),
        side: p.isAnime
            ? const BorderSide(color: RhythmPalette.evaOrange, width: 1.5)
            : BorderSide.none,
      ),
      builder: (_) => _ReminderEditorSheet(
        palette: p,
        existing: existing,
        onSave: (reminder) async {
          if (existing == null) {
            await controller.addReminder(reminder);
          } else {
            await controller.updateReminder(reminder);
          }
        },
        onDelete: existing == null
            ? null
            : () => controller.deleteReminder(existing.id),
      ),
    );
  }

  Future<void> _pickStreakNudgeTime(
    BuildContext context,
    ReminderSettingsState settings,
  ) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: settings.streakNudgeHour,
        minute: settings.streakNudgeMinute,
      ),
    );
    if (picked == null || !mounted) return;
    await ref
        .read(reminderControllerProvider.notifier)
        .setStreakNudgeTime(picked.hour, picked.minute);
  }

  @override
  Widget build(BuildContext context) {
    final themeState = ref.watch(themeProvider);
    final p = context.rhythm(style: themeState.style, accent: themeState.accent);
    final reminderAsync = ref.watch(reminderControllerProvider);
    final controller = ref.read(reminderControllerProvider.notifier);
    final perms = ref.watch(permissionControllerProvider).value;
    final permController = ref.read(permissionControllerProvider.notifier);
    final todayStreakMet =
        ref.watch(streakProvider).value?.todayStat.isStreakMet ?? false;
    final schedulesCount = ref
            .watch(blockerControllerProvider)
            .value
            ?.schedules
            .where((s) => s.enabled)
            .length ??
        0;

    return Scaffold(
      backgroundColor: p.canvas,
      body: EvaCrtBackground(
        enabled: p.isAnime,
        child: SafeArea(
          child: reminderAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (err, _) => Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Failed to load reminders: $err',
                  style: TextStyle(color: p.onCanvas),
                ),
              ),
            ),
            data: (settings) {
              final nextUpcoming = settings.nextUpcomingReminder;
              final needsNotifPerm = perms != null && !perms.hasNotification;
              final needsExactAlarm = perms != null && !perms.hasExactAlarm;

              return ListView(
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 40),
                children: [
                  // Header
                  if (p.isAnime)
                    EvaTacticalHeader(
                      telemetryPrefix: 'MAGI ALERT // 起動通知',
                      title: 'LockIn Reminders',
                      onBack: () => Navigator.of(context).pop(),
                      trailing: EvaParallelogramBox(
                        skew: 6.0,
                        fillColor: settings.masterEnabled
                            ? RhythmPalette.evaGreenTint
                            : RhythmPalette.evaInset,
                        borderColor: settings.masterEnabled
                            ? RhythmPalette.evaGreen
                            : RhythmPalette.evaLine,
                        tipAccentColor: settings.masterEnabled
                            ? RhythmPalette.evaOrange
                            : null,
                        borderWidth: 1.4,
                        glow: settings.masterEnabled,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        child: Text(
                          settings.masterEnabled ? 'ARMED' : 'MUTED',
                          style: TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: settings.masterEnabled
                                ? RhythmPalette.onEvaGreenTint
                                : RhythmPalette.evaMuted,
                          ),
                        ),
                      ),
                    )
                  else
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Row(
                            children: [
                              InkWell(
                                borderRadius: BorderRadius.circular(999),
                                onTap: () => Navigator.of(context).pop(),
                                child: Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    color: p.surfaceContainer,
                                    shape: BoxShape.circle,
                                    border: p.cardBorder,
                                    boxShadow: p.cardShadow,
                                  ),
                                  child: Icon(
                                    Icons.arrow_back_rounded,
                                    size: 20,
                                    color: p.onCanvas,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'LockIn Reminders',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 21,
                                        fontWeight: FontWeight.w700,
                                        color: p.onCanvas,
                                        letterSpacing: -0.25,
                                      ),
                                    ),
                                    Text(
                                      'Notifikasi kapan mulai fokus',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: p.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  const SizedBox(height: 16),

                  // 1. Permission Alert Card (jika izin notifikasi atau exact alarm belum aktif)
                  if (needsNotifPerm || needsExactAlarm) ...[
                    RhythmCard(
                      palette: p,
                      evaBorderColor: RhythmPalette.evaRed,
                      evaLeftAccent: RhythmPalette.evaRed,
                      backgroundColor: p.coralTint,
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          Icon(
                            needsNotifPerm
                                ? Icons.notifications_off_rounded
                                : Icons.alarm_off_rounded,
                            size: 22,
                            color: p.onCoralTint,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  needsNotifPerm
                                      ? 'Izin Notifikasi Nonaktif'
                                      : 'Izin Exact Alarm Belum Aktif',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                    color: p.onCoralTint,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  needsNotifPerm
                                      ? 'Aktifkan notifikasi agar pengingat LockIn dapat muncul.'
                                      : 'Aktifkan Exact Alarm agar pengingat berbunyi tepat waktu.',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: p.onCoralTint.withValues(alpha: 0.9),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          InkWell(
                            borderRadius: p.borderRadius(999),
                            onTap: () async {
                              if (needsNotifPerm) {
                                await permController
                                    .requestTimerNotificationPermission();
                              } else {
                                await permController.requestExactAlarm();
                              }
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 7,
                              ),
                              decoration: BoxDecoration(
                                color: p.isAnime
                                    ? RhythmPalette.evaOrange
                                    : p.surfaceContainer,
                                borderRadius: p.borderRadius(999),
                              ),
                              child: Text(
                                p.isAnime ? 'IZINKAN' : 'Izinkan',
                                style: TextStyle(
                                  fontFamily: p.isAnime ? 'monospace' : null,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: p.isAnime
                                      ? RhythmPalette.onEvaOrange
                                      : p.onCanvas,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],

                  // 2. Master Control & Next Reminder Hero Card
                  RhythmCard(
                    palette: p,
                    evaChamfer: 14,
                    evaBorderColor: settings.masterEnabled
                        ? RhythmPalette.evaOrange
                        : RhythmPalette.evaLine,
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: settings.masterEnabled
                                    ? (p.isAnime
                                        ? RhythmPalette.evaOrangeTint
                                        : p.periwinkleTint)
                                    : p.surfaceInset,
                                borderRadius: p.borderRadius(14),
                                border: p.isAnime
                                    ? Border.all(
                                        color: settings.masterEnabled
                                            ? RhythmPalette.evaOrange
                                            : RhythmPalette.evaLine,
                                        width: 1.5,
                                      )
                                    : null,
                              ),
                              child: Icon(
                                settings.masterEnabled
                                    ? Icons.notifications_active_rounded
                                    : Icons.notifications_paused_rounded,
                                size: 22,
                                color: settings.masterEnabled
                                    ? (p.isAnime
                                        ? RhythmPalette.onEvaOrangeTint
                                        : p.onPeriwinkleTint)
                                    : p.textMuted,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    p.isAnime
                                        ? 'Pengingat Mulai LockIn'
                                        : 'LockIn Start Reminders',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 15.5,
                                      fontWeight: FontWeight.w700,
                                      color: p.onCanvas,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    !settings.masterEnabled
                                        ? 'Semua pengingat sementara dijeda'
                                        : (nextUpcoming != null
                                            ? 'Berikutnya: ${_formatNextOccurrence(nextUpcoming.nextAt)}'
                                            : (settings.dailyStreakNudgeEnabled
                                                ? 'Streak Nudge aktif pukul ${settings.formattedStreakNudgeTime}'
                                                : 'Aktifkan jadwal di bawah untuk mulai')),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontFamily: p.isAnime ? 'monospace' : null,
                                      fontSize: 12,
                                      color: nextUpcoming != null &&
                                              settings.masterEnabled
                                          ? (p.isAnime
                                              ? RhythmPalette.evaGreen
                                              : p.onMintTint)
                                          : p.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            EvaAdaptiveSwitch(
                              value: settings.masterEnabled,
                              palette: p,
                              activeEvaColor: RhythmPalette.evaGreen,
                              onChanged: controller.toggleMaster,
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: p.surfaceInset,
                                  borderRadius: p.borderRadius(12),
                                  border: p.isAnime
                                      ? Border.all(color: RhythmPalette.evaLine)
                                      : null,
                                ),
                                child: Text(
                                  '${settings.enabledReminderCount} pengingat aktif • Ketuk notif → buka Timer',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: p.textMuted,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            if (p.isAnime)
                              EvaChamferButton(
                                label: 'TEST',
                                icon: Icons.send_rounded,
                                fillColor: RhythmPalette.evaOrangeTint,
                                textColor: RhythmPalette.onEvaOrangeTint,
                                borderColor: RhythmPalette.evaOrange,
                                cut: 6,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 9,
                                ),
                                onTap: () async {
                                  await controller.sendTestNotification(
                                    isAnime: p.isAnime,
                                  );
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'Notifikasi uji coba dikirim!',
                                        ),
                                      ),
                                    );
                                  }
                                },
                              )
                            else
                              FilledButton.tonalIcon(
                                onPressed: () async {
                                  await controller.sendTestNotification(
                                    isAnime: p.isAnime,
                                  );
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'Notifikasi uji coba dikirim!',
                                        ),
                                      ),
                                    );
                                  }
                                },
                                icon: const Icon(Icons.send_rounded, size: 15),
                                label: const Text(
                                  'Test',
                                  style: TextStyle(fontSize: 12.5),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // 3. Custom Start Reminders Section
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          p.isAnime
                              ? '|| JADWAL PENGINGAT MULAI ||'
                              : 'Jadwal Pengingat Mulai LockIn',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: p.isAnime ? 'monospace' : null,
                            fontSize: p.isAnime ? 13 : 15,
                            fontWeight: FontWeight.w700,
                            color: p.isAnime
                                ? RhythmPalette.evaOrange
                                : p.onCanvas,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (p.isAnime)
                        EvaParallelogramBox(
                          skew: 6.0,
                          fillColor: RhythmPalette.evaOrange,
                          borderColor: RhythmPalette.onEvaOrangeTint,
                          borderWidth: 1.2,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          onTap: () => _showReminderEditor(context, p),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.add_rounded,
                                size: 15,
                                color: RhythmPalette.onEvaOrange,
                              ),
                              SizedBox(width: 3),
                              Text(
                                'TAMBAH',
                                style: TextStyle(
                                  fontFamily: 'monospace',
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: RhythmPalette.onEvaOrange,
                                ),
                              ),
                            ],
                          ),
                        )
                      else
                        InkWell(
                          borderRadius: BorderRadius.circular(999),
                          onTap: () => _showReminderEditor(context, p),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: RhythmPalette.periwinkle,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.add_rounded,
                                  size: 16,
                                  color: RhythmPalette.onPeriwinkle,
                                ),
                                SizedBox(width: 4),
                                Text(
                                  'Tambah',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: RhythmPalette.onPeriwinkle,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),

                  if (settings.reminders.isEmpty)
                    RhythmCard(
                      palette: p,
                      padding: const EdgeInsets.all(16),
                      onTap: () => _showReminderEditor(context, p),
                      child: Row(
                        children: [
                          Icon(
                            Icons.alarm_add_rounded,
                            size: 24,
                            color: p.textMuted,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'Belum ada pengingat khusus. Ketuk di sini untuk menambahkan jadwal mulai LockIn pertamamu.',
                              style: TextStyle(
                                fontSize: 13,
                                color: p.textMuted,
                              ),
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    for (int i = 0; i < settings.reminders.length; i++) ...[
                      _ReminderItemCard(
                        reminder: settings.reminders[i],
                        masterEnabled: settings.masterEnabled,
                        palette: p,
                        onToggle: (val) => controller.toggleReminder(
                          settings.reminders[i].id,
                          val,
                        ),
                        onEdit: () => _showReminderEditor(
                          context,
                          p,
                          existing: settings.reminders[i],
                        ),
                        onDelete: () => controller.deleteReminder(
                          settings.reminders[i].id,
                        ),
                      ),
                      if (i < settings.reminders.length - 1)
                        const SizedBox(height: 10),
                    ],
                  const SizedBox(height: 20),

                  // 4. Smart Reminders Card
                  Text(
                    p.isAnime ? '|| SMART REMINDERS ||' : 'Pengingat Pintar',
                    style: TextStyle(
                      fontFamily: p.isAnime ? 'monospace' : null,
                      fontSize: p.isAnime ? 13 : 15,
                      fontWeight: FontWeight.w700,
                      color: p.isAnime ? RhythmPalette.evaGreen : p.onCanvas,
                    ),
                  ),
                  const SizedBox(height: 10),
                  RhythmCard(
                    palette: p,
                    evaBorderColor: RhythmPalette.evaLine,
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Pre-Focus-Schedule Alert
                        Row(
                          children: [
                            Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: p.skyTint,
                                borderRadius: p.borderRadius(10),
                              ),
                              child: Icon(
                                Icons.schedule_rounded,
                                size: 19,
                                color: p.onSkyTint,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Sebelum Focus Schedule',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: p.onCanvas,
                                    ),
                                  ),
                                  Text(
                                    schedulesCount > 0
                                        ? 'Mengingatkan $schedulesCount jadwal fokus aktif'
                                        : 'Belum ada jadwal fokus aktif di App Blocker',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      color: p.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            EvaAdaptiveSwitch(
                              value: settings.notifyBeforeFocusSchedule,
                              palette: p,
                              activeEvaColor: RhythmPalette.evaOrange,
                              onChanged: controller.togglePreScheduleReminder,
                            ),
                          ],
                        ),
                        if (settings.notifyBeforeFocusSchedule) ...[
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              for (final mins in const [5, 10, 15, 30])
                                _OffsetChip(
                                  label: '${mins}m sebelumnya',
                                  selected:
                                      settings.preScheduleOffsetMinutes == mins,
                                  palette: p,
                                  onTap: () => controller
                                      .setPreScheduleOffsetMinutes(mins),
                                ),
                            ],
                          ),
                        ],
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          child: Divider(
                            height: 1,
                            color: p.isAnime
                                ? RhythmPalette.evaLine
                                : p.borderSubtle,
                          ),
                        ),
                        // Daily Streak Nudge
                        Row(
                          children: [
                            Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: p.peachTint,
                                borderRadius: p.borderRadius(10),
                              ),
                              child: Icon(
                                Icons.local_fire_department_rounded,
                                size: 19,
                                color: p.onPeachTint,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Daily Streak Nudge',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: p.onCanvas,
                                    ),
                                  ),
                                  Text(
                                    'Pengingat malam agar streak tidak putus',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      color: p.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            EvaAdaptiveSwitch(
                              value: settings.dailyStreakNudgeEnabled,
                              palette: p,
                              activeEvaColor: RhythmPalette.evaGreen,
                              onChanged: controller.toggleDailyStreakNudge,
                            ),
                          ],
                        ),
                        if (settings.dailyStreakNudgeEnabled) ...[
                          const SizedBox(height: 10),
                          InkWell(
                            borderRadius: p.borderRadius(12),
                            onTap: () => _pickStreakNudgeTime(
                              context,
                              settings,
                            ),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: p.surfaceInset,
                                borderRadius: p.borderRadius(12),
                                border: p.isAnime
                                    ? Border.all(
                                        color: RhythmPalette.evaGreen,
                                      )
                                    : null,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.access_time_rounded,
                                    size: 15,
                                    color: p.isAnime
                                        ? RhythmPalette.evaGreen
                                        : p.onCanvas,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    'Kirim setiap hari pukul ${settings.formattedStreakNudgeTime}',
                                    style: TextStyle(
                                      fontFamily: 'monospace',
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: p.onCanvas,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Icon(
                                    Icons.edit_rounded,
                                    size: 14,
                                    color: p.textMuted,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          if (todayStreakMet) ...[
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: p.isAnime
                                    ? RhythmPalette.evaGreenTint
                                    : p.mintTint,
                                borderRadius: p.borderRadius(10),
                                border: p.isAnime
                                    ? Border.all(color: RhythmPalette.evaGreen)
                                    : null,
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.check_circle_rounded,
                                    size: 15,
                                    color: p.isAnime
                                        ? RhythmPalette.evaGreen
                                        : p.onMintTint,
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      'Target hari ini tercapai — pengingat malam dilewati otomatis',
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w600,
                                        color: p.isAnime
                                            ? RhythmPalette.onEvaGreenTint
                                            : p.onMintTint,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _ReminderItemCard extends StatelessWidget {
  const _ReminderItemCard({
    required this.reminder,
    required this.masterEnabled,
    required this.palette,
    required this.onToggle,
    required this.onEdit,
    required this.onDelete,
  });

  final LockInReminderModel reminder;
  final bool masterEnabled;
  final RhythmPalette palette;
  final ValueChanged<bool> onToggle;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final active = masterEnabled && reminder.enabled;

    return RhythmCard(
      palette: p,
      evaBorderColor: active ? RhythmPalette.evaOrange : RhythmPalette.evaLine,
      evaLeftAccent: active ? RhythmPalette.evaOrange : RhythmPalette.evaLine,
      padding: const EdgeInsets.all(14),
      onTap: onEdit,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(
                          reminder.formattedTime,
                          style: TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 26,
                            fontWeight: FontWeight.w700,
                            color: active
                                ? (p.isAnime
                                    ? RhythmPalette.evaOrange
                                    : p.onCanvas)
                                : p.textMuted,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            reminder.formattedDays,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: p.textMuted,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      reminder.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                        color: active ? p.onCanvas : p.textMuted,
                      ),
                    ),
                    if (reminder.message.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        reminder.message,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: p.textMuted,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  EvaAdaptiveSwitch(
                    value: reminder.enabled,
                    palette: p,
                    activeEvaColor: RhythmPalette.evaOrange,
                    onChanged: onToggle,
                  ),
                  const SizedBox(height: 4),
                  IconButton(
                    tooltip: 'Hapus pengingat',
                    constraints: const BoxConstraints(),
                    padding: const EdgeInsets.all(6),
                    onPressed: onDelete,
                    icon: Icon(
                      Icons.delete_outline_rounded,
                      size: 18,
                      color: p.onCoralTint,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 4,
            runSpacing: 4,
            children: [
              for (int d = 1; d <= 7; d++)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: reminder.days.contains(d)
                        ? (active
                            ? (p.isAnime
                                ? RhythmPalette.evaOrangeTint
                                : p.periwinkleTint)
                            : p.surfaceInset)
                        : Colors.transparent,
                    borderRadius: p.borderRadius(999),
                    border: Border.all(
                      color: reminder.days.contains(d) && active
                          ? (p.isAnime
                              ? RhythmPalette.evaOrange
                              : RhythmPalette.periwinkle)
                          : (p.isAnime
                              ? RhythmPalette.evaLine
                              : p.borderSubtle),
                    ),
                  ),
                  child: Text(
                    LockInReminderModel.dayLabels[d] ?? '',
                    style: TextStyle(
                      fontFamily: p.isAnime ? 'monospace' : null,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: reminder.days.contains(d) && active
                          ? (p.isAnime
                              ? RhythmPalette.onEvaOrangeTint
                              : p.onPeriwinkleTint)
                          : p.textMuted,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _OffsetChip extends StatelessWidget {
  const _OffsetChip({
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
    final p = palette;
    if (p.isAnime) {
      return EvaParallelogramBox(
        skew: 5.0,
        fillColor:
            selected ? RhythmPalette.evaOrangeTint : RhythmPalette.evaInset,
        borderColor:
            selected ? RhythmPalette.evaOrange : RhythmPalette.evaLine,
        borderWidth: 1.2,
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        onTap: onTap,
        child: Text(
          label,
          style: TextStyle(
            fontFamily: 'monospace',
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: selected ? RhythmPalette.onEvaOrangeTint : p.textMuted,
          ),
        ),
      );
    }
    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? p.periwinkleTint : p.surfaceInset,
          borderRadius: BorderRadius.circular(999),
          border: selected
              ? Border.all(color: RhythmPalette.periwinkle, width: 1.2)
              : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: selected ? p.onPeriwinkleTint : p.textMuted,
          ),
        ),
      ),
    );
  }
}

class _ReminderEditorSheet extends StatefulWidget {
  const _ReminderEditorSheet({
    required this.palette,
    required this.onSave,
    this.existing,
    this.onDelete,
  });

  final RhythmPalette palette;
  final LockInReminderModel? existing;
  final Future<void> Function(LockInReminderModel reminder) onSave;
  final Future<void> Function()? onDelete;

  @override
  State<_ReminderEditorSheet> createState() => _ReminderEditorSheetState();
}

class _ReminderEditorSheetState extends State<_ReminderEditorSheet> {
  late final TextEditingController _titleController;
  late final TextEditingController _messageController;
  late int _hour;
  late int _minute;
  late Set<int> _selectedDays;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final ex = widget.existing;
    _titleController = TextEditingController(
      text: ex?.title ?? 'Waktunya Mulai LockIn!',
    );
    _messageController = TextEditingController(
      text: ex?.message ?? 'Buka LockIn dan mulai sesi fokus tanpa distraksi.',
    );
    _hour = ex?.hour ?? 8;
    _minute = ex?.minute ?? 0;
    _selectedDays = ex != null
        ? ex.days.toSet()
        : {1, 2, 3, 4, 5};
  }

  @override
  void dispose() {
    _titleController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: _hour, minute: _minute),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _hour = picked.hour;
      _minute = picked.minute;
    });
  }

  Future<void> _handleSave() async {
    final title = _titleController.text.trim();
    if (title.isEmpty || _selectedDays.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Isi judul pengingat dan pilih minimal 1 hari.'),
        ),
      );
      return;
    }

    setState(() => _isSaving = true);
    FocusScope.of(context).unfocus();

    final sortedDays = _selectedDays.toList()..sort();
    final reminder = LockInReminderModel(
      id: widget.existing?.id ??
          'rem_${DateTime.now().millisecondsSinceEpoch}',
      title: title,
      message: _messageController.text.trim().isEmpty
          ? 'Mulai sesi fokus dan kunci aplikasi distraksi.'
          : _messageController.text.trim(),
      hour: _hour,
      minute: _minute,
      days: sortedDays,
      enabled: widget.existing?.enabled ?? true,
      targetFocusMinutes: widget.existing?.targetFocusMinutes ?? 25,
    );

    await widget.onSave(reminder);
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final formattedTime =
        '${_hour.toString().padLeft(2, '0')}:${_minute.toString().padLeft(2, '0')}';

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20, 14, 20, bottomInset + 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: p.isAnime ? RhythmPalette.evaLine : p.borderSubtle,
                  borderRadius: p.borderRadius(999),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  widget.existing == null
                      ? (p.isAnime ? '|| PENGINGAT BARU ||' : 'Pengingat Baru')
                      : (p.isAnime ? '|| EDIT PENGINGAT ||' : 'Edit Pengingat'),
                  style: TextStyle(
                    fontFamily: p.isAnime ? 'monospace' : null,
                    fontSize: p.isAnime ? 15 : 18,
                    fontWeight: FontWeight.w700,
                    color: p.isAnime ? RhythmPalette.evaOrange : p.onCanvas,
                  ),
                ),
                if (widget.onDelete != null)
                  IconButton(
                    onPressed: _isSaving
                        ? null
                        : () async {
                            setState(() => _isSaving = true);
                            await widget.onDelete!();
                            if (context.mounted) {
                              Navigator.of(context).pop();
                            }
                          },
                    icon: Icon(
                      Icons.delete_outline_rounded,
                      color: p.onCoralTint,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),

            // Tappable Large Time Display
            InkWell(
              borderRadius: p.borderRadius(16),
              onTap: _pickTime,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 16),
                decoration: BoxDecoration(
                  color: p.surfaceInset,
                  borderRadius: p.borderRadius(16),
                  border: Border.all(
                    color: p.isAnime
                        ? RhythmPalette.evaOrange
                        : p.borderSubtle,
                    width: p.isAnime ? 1.5 : 1,
                  ),
                ),
                child: Column(
                  children: [
                    Text(
                      formattedTime,
                      style: TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 40,
                        fontWeight: FontWeight.w700,
                        color: p.isAnime
                            ? RhythmPalette.evaOrange
                            : p.onCanvas,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Ketuk untuk ubah jam',
                      style: TextStyle(fontSize: 12, color: p.textMuted),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),

            // Quick Time Preset Chips
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final preset in const [
                  ('07:00 Pagi', 7, 0),
                  ('13:00 Siang', 13, 0),
                  ('20:00 Malam', 20, 0),
                ])
                  _OffsetChip(
                    label: preset.$1,
                    selected: _hour == preset.$2 && _minute == preset.$3,
                    palette: p,
                    onTap: () => setState(() {
                      _hour = preset.$2;
                      _minute = preset.$3;
                    }),
                  ),
              ],
            ),
            const SizedBox(height: 14),

            TextField(
              controller: _titleController,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                hintText: 'Judul (mis. Waktunya LockIn Pagi!)',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _messageController,
              maxLines: 2,
              decoration: const InputDecoration(
                hintText: 'Pesan pengingat',
              ),
            ),
            const SizedBox(height: 14),

            SizedBox(
              width: double.infinity,
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 4,
                children: [
                  Text(
                    'Ulangi Pada Hari',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: p.textMuted,
                    ),
                  ),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      _QuickDayGroupButton(
                        label: 'Tiap hari',
                        palette: p,
                        onTap: () => setState(
                          () => _selectedDays = {1, 2, 3, 4, 5, 6, 7},
                        ),
                      ),
                      _QuickDayGroupButton(
                        label: 'Sen–Jum',
                        palette: p,
                        onTap: () =>
                            setState(() => _selectedDays = {1, 2, 3, 4, 5}),
                      ),
                      _QuickDayGroupButton(
                        label: 'Akhir pekan',
                        palette: p,
                        onTap: () => setState(() => _selectedDays = {6, 7}),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (int d = 1; d <= 7; d++)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: InkWell(
                        borderRadius: p.borderRadius(10),
                        onTap: () {
                          setState(() {
                            if (_selectedDays.contains(d)) {
                              _selectedDays.remove(d);
                            } else {
                              _selectedDays.add(d);
                            }
                          });
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 9),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: _selectedDays.contains(d)
                                ? (p.isAnime
                                    ? RhythmPalette.evaOrange
                                    : RhythmPalette.periwinkle)
                                : p.surfaceInset,
                            borderRadius: p.borderRadius(10),
                            border: p.isAnime
                                ? Border.all(
                                    color: _selectedDays.contains(d)
                                        ? RhythmPalette.onEvaOrangeTint
                                        : RhythmPalette.evaLine,
                                  )
                                : null,
                          ),
                          child: Text(
                            LockInReminderModel.dayLabels[d] ?? '',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: _selectedDays.contains(d)
                                  ? (p.isAnime
                                      ? RhythmPalette.onEvaOrange
                                      : RhythmPalette.onPeriwinkle)
                                  : p.textMuted,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 18),

            SizedBox(
              width: double.infinity,
              child: p.isAnime
                  ? EvaChamferButton(
                      label: widget.existing == null
                          ? 'SIMPAN PENGINGAT'
                          : 'UPDATE PENGINGAT',
                      expanded: true,
                      onTap: _isSaving ? null : _handleSave,
                    )
                  : FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: RhythmPalette.periwinkle,
                        foregroundColor: RhythmPalette.onPeriwinkle,
                      ),
                      onPressed: _isSaving ? null : _handleSave,
                      child: Text(
                        widget.existing == null
                            ? 'Simpan Pengingat'
                            : 'Update Pengingat',
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickDayGroupButton extends StatelessWidget {
  const _QuickDayGroupButton({
    required this.label,
    required this.palette,
    required this.onTap,
  });

  final String label;
  final RhythmPalette palette;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: palette.borderRadius(6),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: palette.isAnime
                ? RhythmPalette.evaOrange
                : RhythmPalette.periwinkle,
          ),
        ),
      ),
    );
  }
}
