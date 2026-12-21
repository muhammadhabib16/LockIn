import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lockinapp/core/services/backup_service.dart';
import 'package:lockinapp/core/theme/app_theme.dart';
import 'package:lockinapp/presentation/providers/blocker_provider.dart';
import 'package:lockinapp/presentation/providers/notes_provider.dart';
import 'package:lockinapp/presentation/providers/reminder_provider.dart';
import 'package:lockinapp/presentation/providers/streak_provider.dart';
import 'package:lockinapp/presentation/providers/theme_provider.dart';
import 'package:lockinapp/presentation/widgets/eva_hud.dart';
import 'package:path/path.dart' as p_path;

class BackupRestoreScreen extends ConsumerStatefulWidget {
  const BackupRestoreScreen({super.key});

  @override
  ConsumerState<BackupRestoreScreen> createState() =>
      _BackupRestoreScreenState();
}

class _BackupRestoreScreenState extends ConsumerState<BackupRestoreScreen> {
  Future<BackupSummary>? _summaryFuture;
  bool _isBusy = false;

  @override
  void initState() {
    super.initState();
    _reloadSummary();
  }

  void _reloadSummary() {
    _summaryFuture = ref.read(backupServiceProvider).getSummary();
  }

  @override
  Widget build(BuildContext context) {
    final themeState = ref.watch(themeProvider);
    final p = context.rhythm(style: themeState.style, accent: themeState.accent);

    return Scaffold(
      backgroundColor: p.canvas,
      body: EvaCrtBackground(
        enabled: p.isAnime,
        child: SafeArea(
        child: FutureBuilder<BackupSummary>(
          future: _summaryFuture,
          builder: (context, snapshot) {
            final summary = snapshot.data;
            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 36),
              children: [
                // Top App Bar
                if (p.isAnime)
                  EvaTacticalHeader(
                    telemetryPrefix: '記録保存 // LOCAL BACKUP',
                    title: 'Backup & Restore',
                    onBack: () => Navigator.of(context).pop(),
                  )
                else
                  Row(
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
                      Text(
                        'Backup & Restore',
                        style: TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.w700,
                          color: p.onCanvas,
                          letterSpacing: -0.25,
                        ),
                      ),
                    ],
                  ),
                const SizedBox(height: 18),

                // Privacy Info Hero Card
                RhythmCard(
                  palette: p,
                  borderRadius: 22,
                  evaLeftAccent: RhythmPalette.evaGreen,
                  backgroundColor: p.mintTint,
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: const BoxDecoration(
                          color: RhythmPalette.mint,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.verified_user_rounded,
                          size: 22,
                          color: RhythmPalette.onMint,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              p.isAnime
                                  ? '100% OFFLINE & SEALED // 封印'
                                  : '100% Offline & Private',
                              style: TextStyle(
                                fontFamily: p.isAnime ? 'monospace' : null,
                                fontSize: p.isAnime ? 13 : 16,
                                fontWeight: FontWeight.w700,
                                color: p.onMintTint,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Your notes, streaks, and schedules stay on your device. Export a backup file anytime before switching phones.',
                              style: TextStyle(
                                fontSize: 13,
                                color: p.onMintTint,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // Data Summary Card
                RhythmCard(
                  palette: p,
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Included in Backup',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: p.onCanvas,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: _BackupStatTile(
                              label: '${summary?.notesCount ?? 0} Notes & Tasks',
                              bg: p.periwinkleTint,
                              fg: p.onPeriwinkleTint,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _BackupStatTile(
                              label:
                                  '${summary?.sessionsCount ?? 0} Focus Sessions',
                              bg: p.skyTint,
                              fg: p.onSkyTint,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: _BackupStatTile(
                              label:
                                  '${summary?.currentStreak ?? 0}-Day Streak',
                              bg: p.mintTint,
                              fg: p.onMintTint,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _BackupStatTile(
                              label:
                                  '${summary?.blockerRulesCount ?? 0} Blocker Rules',
                              bg: p.peachTint,
                              fg: p.onPeachTint,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        summary?.lastBackupAtMs != null
                            ? 'Last backup: ${_formatTimestamp(summary!.lastBackupAtMs!)}'
                            : 'Last backup: Never',
                        style: TextStyle(
                          fontSize: 12,
                          color: p.textMuted,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // Export Backup Card
                RhythmCard(
                  palette: p,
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
                              color: p.periwinkleTint,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.upload_file_rounded,
                              size: 22,
                              color: p.onPeriwinkleTint,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Export Backup (.json)',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: p.onCanvas,
                                  ),
                                ),
                                Text(
                                  'Save a local copy to LockIn backups & Downloads',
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
                      const SizedBox(height: 14),
                      if (p.isAnime)
                        EvaChamferButton(
                          label: 'EXPORT NOW // 出力',
                          expanded: true,
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          onTap: _isBusy ? null : _handleExport,
                        )
                      else
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                            onPressed: _isBusy ? null : _handleExport,
                            child: const Text('Export Now'),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // Restore Backup Card
                RhythmCard(
                  palette: p,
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
                              color: p.peachTint,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.restore_rounded,
                              size: 22,
                              color: p.onPeachTint,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Restore from File',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: p.onCanvas,
                                  ),
                                ),
                                Text(
                                  'Restore data from a saved LockIn .json backup',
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
                      const SizedBox(height: 14),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton(
                          onPressed: _isBusy
                              ? null
                              : () => _showRestorePicker(
                                    context,
                                    p,
                                    summary?.savedFiles ?? const [],
                                  ),
                          child: Text(
                            p.isAnime
                                ? 'CHOOSE BACKUP FILE // 復元'
                                : 'Choose Backup File',
                          ),
                        ),
                      ),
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

  Future<void> _handleExport() async {
    setState(() => _isBusy = true);
    try {
      final result = await ref.read(backupServiceProvider).exportBackup();
      await Clipboard.setData(ClipboardData(text: result.jsonContent));
      if (!mounted) return;
      setState(() {
        _reloadSummary();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Saved ${p_path.basename(result.file.path)} & copied JSON to clipboard!',
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Export failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _showRestorePicker(
    BuildContext context,
    RhythmPalette p,
    List<File> files,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: p.surfaceContainer,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetCtx) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: p.borderSubtle,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Choose Backup Source',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: p.onCanvas,
                ),
              ),
              const SizedBox(height: 12),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: CircleAvatar(
                  backgroundColor: p.periwinkleTint,
                  child: Icon(
                    Icons.content_paste_rounded,
                    size: 18,
                    color: p.onPeriwinkleTint,
                  ),
                ),
                title: const Text('Restore from Clipboard JSON'),
                subtitle: const Text('Paste a previously exported backup'),
                onTap: () async {
                  Navigator.of(sheetCtx).pop();
                  final clip = await Clipboard.getData(Clipboard.kTextPlain);
                  final text = clip?.text?.trim() ?? '';
                  if (text.isEmpty) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Clipboard is empty.'),
                        ),
                      );
                    }
                    return;
                  }
                  if (context.mounted) {
                    await _confirmAndRestore(context, text);
                  }
                },
              ),
              if (files.isNotEmpty) ...[
                Divider(color: p.surfaceInset),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 220),
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: files.length,
                    itemBuilder: (_, idx) {
                      final f = files[idx];
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: CircleAvatar(
                          backgroundColor: p.peachTint,
                          child: Icon(
                            Icons.description_outlined,
                            size: 18,
                            color: p.onPeachTint,
                          ),
                        ),
                        title: Text(
                          p_path.basename(f.path),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        onTap: () async {
                          Navigator.of(sheetCtx).pop();
                          final text = await f.readAsString();
                          if (context.mounted) {
                            await _confirmAndRestore(context, text);
                          }
                        },
                      );
                    },
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _confirmAndRestore(BuildContext dialogParentCtx, String jsonStr) async {
    final ok = await showDialog<bool>(
      context: dialogParentCtx,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Restore Backup?'),
        content: const Text(
          'This will replace your current notes, streaks, and blocker settings with the selected backup.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogCtx).pop(true),
            child: const Text('Restore'),
          ),
        ],
      ),
    );
    if (ok != true) return;

    setState(() => _isBusy = true);
    try {
      await ref.read(backupServiceProvider).restoreFromJson(jsonStr);
      ref.invalidate(notesProvider);
      ref.invalidate(streakProvider);
      ref.invalidate(streakGoalsProvider);
      ref.invalidate(blockerControllerProvider);
      ref.invalidate(reminderControllerProvider);
      if (mounted) {
        setState(() => _reloadSummary());
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Backup restored successfully!')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Restore failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  String _formatTimestamp(int ms) {
    final dt = DateTime.fromMillisecondsSinceEpoch(ms);
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '${months[dt.month - 1]} ${dt.day}, ${dt.year} • $hh:$mm';
  }
}

class _BackupStatTile extends StatelessWidget {
  const _BackupStatTile({
    required this.label,
    required this.bg,
    required this.fg,
  });

  final String label;
  final Color bg;
  final Color fg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: fg,
        ),
      ),
    );
  }
}
