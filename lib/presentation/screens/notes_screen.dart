import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lockinapp/core/theme/app_theme.dart';
import 'package:lockinapp/data/models/category_model.dart';
import 'package:lockinapp/data/models/note_model.dart';
import 'package:lockinapp/presentation/providers/notes_provider.dart';
import 'package:lockinapp/presentation/providers/theme_provider.dart';
import 'package:lockinapp/presentation/widgets/eva_hud.dart';

class NotesScreen extends ConsumerStatefulWidget {
  const NotesScreen({super.key});

  @override
  ConsumerState<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends ConsumerState<NotesScreen> {
  static const List<String> _presetColors = [
    '#C49668',
    '#5A9987',
    '#6B93BD',
    '#C27078',
    '#5C749E',
    '#B0759A',
  ];

  bool _isSearching = false;
  bool _showCompletedSection = true;
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final themeState = ref.watch(themeProvider);
    final p = context.rhythm(style: themeState.style, accent: themeState.accent);

    final notesAsync = ref.watch(notesProvider);
    final notifier = ref.read(notesProvider.notifier);

    return SafeArea(
      bottom: false,
      child: Stack(
        children: [
          notesAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (err, _) => Center(child: Text('Error loading notes: $err')),
            data: (state) {
              final filteredNotes = state.visibleNotes.where((note) {
                if (_searchQuery.isEmpty) return true;
                final q = _searchQuery.toLowerCase();
                return note.title.toLowerCase().contains(q) ||
                    note.content.toLowerCase().contains(q);
              }).toList(growable: false);
              final activeNotes = filteredNotes
                  .where((n) => !n.isCompleted)
                  .toList(growable: false);
              final completedNotes = filteredNotes
                  .where((n) => n.isCompleted)
                  .toList(growable: false);

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Top Header
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
                    child: p.isAnime
                        ? EvaTacticalHeader(
                            telemetryPrefix: 'MAGI LOG // DIRECTIVES',
                            title: 'Notes & Tasks',
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                InkWell(
                                  onTap: () {
                                    setState(() {
                                      _isSearching = !_isSearching;
                                      if (!_isSearching) {
                                        _searchController.clear();
                                        _searchQuery = '';
                                      }
                                    });
                                  },
                                  child: Container(
                                    width: 36,
                                    height: 36,
                                    decoration: BoxDecoration(
                                      color: RhythmPalette.evaCard,
                                      border: Border.all(
                                        color: RhythmPalette.evaOrange,
                                        width: 1.5,
                                      ),
                                    ),
                                    child: Icon(
                                      _isSearching
                                          ? Icons.close_rounded
                                          : Icons.search_rounded,
                                      size: 18,
                                      color: RhythmPalette.evaOnCanvas,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                InkWell(
                                  onTap: () =>
                                      _showManageCategoriesSheet(context, p),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 8,
                                    ),
                                    decoration: BoxDecoration(
                                      color: RhythmPalette.evaOrangeTint,
                                      border: Border.all(
                                        color: RhythmPalette.evaOrange,
                                        width: 1.5,
                                      ),
                                    ),
                                    child: const Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.add_rounded,
                                          size: 15,
                                          color: RhythmPalette.onEvaOrangeTint,
                                        ),
                                        SizedBox(width: 3),
                                        Text(
                                          'Category',
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700,
                                            color:
                                                RhythmPalette.onEvaOrangeTint,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          )
                        : Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Notes & Tasks',
                                style: TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w700,
                                  color: p.onCanvas,
                                  letterSpacing: -0.25,
                                ),
                              ),
                              Row(
                                children: [
                                  InkWell(
                                    borderRadius: BorderRadius.circular(999),
                                    onTap: () {
                                      setState(() {
                                        _isSearching = !_isSearching;
                                        if (!_isSearching) {
                                          _searchController.clear();
                                          _searchQuery = '';
                                        }
                                      });
                                    },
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
                                        _isSearching
                                            ? Icons.close_rounded
                                            : Icons.search_rounded,
                                        size: 20,
                                        color: p.onCanvas,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  InkWell(
                                    borderRadius: BorderRadius.circular(999),
                                    onTap: () =>
                                        _showManageCategoriesSheet(context, p),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 8,
                                      ),
                                      decoration: BoxDecoration(
                                        color: p.periwinkleTint,
                                        borderRadius:
                                            BorderRadius.circular(999),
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
                                            'Category',
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w600,
                                              color: p.onPeriwinkleTint,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                  ),

                  if (_isSearching)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                      child: TextField(
                        controller: _searchController,
                        autofocus: true,
                        onChanged: (v) =>
                            setState(() => _searchQuery = v.trim()),
                        decoration: const InputDecoration(
                          hintText: 'Search tasks or notes...',
                          prefixIcon: Icon(Icons.search_rounded),
                        ),
                      ),
                    ),

                  // Category Filter Chips
                  SizedBox(
                    height: 42,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      children: [
                        _CategoryFilterPill(
                          label: 'All',
                          isSelected: state.selectedCategoryId == null,
                          tintBg: p.periwinkleTint,
                          tintFg: p.onPeriwinkleTint,
                          palette: p,
                          onTap: () => notifier.selectCategory(null),
                        ),
                        ...state.categories.map((cat) {
                          final (tintBg, tintFg) = _categoryTint(cat, p);
                          return _CategoryFilterPill(
                            label: cat.name,
                            isSelected: state.selectedCategoryId == cat.id,
                            tintBg: tintBg,
                            tintFg: tintFg,
                            palette: p,
                            onTap: () => notifier.selectCategory(cat.id),
                          );
                        }),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Task / Note List
                  Expanded(
                    child: filteredNotes.isEmpty
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.only(bottom: 80),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.checklist_rounded,
                                    size: 48,
                                    color: p.textMuted.withValues(alpha: 0.45),
                                  ),
                                  const SizedBox(height: 10),
                                  Text(
                                    'No tasks or notes here yet.',
                                    style: TextStyle(color: p.textMuted),
                                  ),
                                ],
                              ),
                            ),
                          )
                        : ListView(
                            padding:
                                const EdgeInsets.fromLTRB(16, 4, 16, 164),
                            children: [
                              if (activeNotes.isNotEmpty) ...[
                                Container(
                                  padding:
                                      EdgeInsets.only(bottom: p.isAnime ? 6 : 4),
                                  decoration: p.isAnime
                                      ? const BoxDecoration(
                                          border: Border(
                                            bottom: BorderSide(
                                              color: RhythmPalette.evaLine,
                                            ),
                                          ),
                                        )
                                      : null,
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Row(
                                        children: [
                                          if (!p.isAnime) ...[
                                            const Icon(
                                              Icons.check_box_rounded,
                                              size: 17,
                                              color: RhythmPalette.periwinkle,
                                            ),
                                            const SizedBox(width: 6),
                                          ],
                                          Text(
                                            p.isAnime
                                                ? '|| TASKS // DIRECTIVES ||'
                                                : 'Tasks',
                                            style: TextStyle(
                                              fontFamily: p.isAnime
                                                  ? 'monospace'
                                                  : null,
                                              fontSize: p.isAnime ? 13 : 15,
                                              fontWeight: FontWeight.w700,
                                              color: p.isAnime
                                                  ? RhythmPalette.evaOrange
                                                  : p.onCanvas,
                                            ),
                                          ),
                                        ],
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: p.periwinkleTint,
                                          borderRadius: p.borderRadius(999),
                                          border: p.isAnime
                                              ? Border.all(
                                                  color:
                                                      RhythmPalette.evaOrange,
                                                )
                                              : null,
                                        ),
                                        child: Text(
                                          p.isAnime
                                              ? '${activeNotes.length} ACTIVE'
                                              : '${activeNotes.length} Active',
                                          style: TextStyle(
                                            fontFamily:
                                                p.isAnime ? 'monospace' : null,
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                            color: p.onPeriwinkleTint,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 10),
                              ],
                              for (int i = 0; i < activeNotes.length; i++) ...[
                                _buildNoteCard(
                                  context,
                                  p: p,
                                  state: state,
                                  note: activeNotes[i],
                                  notifier: notifier,
                                ),
                                if (i < activeNotes.length - 1)
                                  const SizedBox(height: 10),
                              ],
                              if (completedNotes.isNotEmpty) ...[
                                if (activeNotes.isNotEmpty)
                                  const SizedBox(height: 20),
                                // Completed Section Header
                                Row(
                                  children: [
                                    Expanded(
                                      child: InkWell(
                                        borderRadius: BorderRadius.circular(12),
                                        onTap: () => setState(
                                          () => _showCompletedSection =
                                              !_showCompletedSection,
                                        ),
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 4,
                                          ),
                                          child: Row(
                                            children: [
                                              Icon(
                                                _showCompletedSection
                                                    ? Icons
                                                        .keyboard_arrow_down_rounded
                                                    : Icons
                                                        .keyboard_arrow_right_rounded,
                                                size: 20,
                                                color: p.textMuted,
                                              ),
                                              const SizedBox(width: 4),
                                              Flexible(
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      'Completed (${completedNotes.length})',
                                                      style: TextStyle(
                                                        fontSize: 13,
                                                        fontWeight:
                                                            FontWeight.w700,
                                                        color: p.onCanvas,
                                                      ),
                                                    ),
                                                    Text(
                                                      'Auto-deletes after 3 days',
                                                      style: TextStyle(
                                                        fontSize: 11,
                                                        color: p.textMuted,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                    TextButton.icon(
                                      onPressed: () =>
                                          _confirmClearCompleted(
                                        context,
                                        count: completedNotes.length,
                                        categoryId: state.selectedCategoryId,
                                      ),
                                      style: TextButton.styleFrom(
                                        foregroundColor: p.onCoralTint,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 6,
                                        ),
                                        minimumSize: Size.zero,
                                        tapTargetSize:
                                            MaterialTapTargetSize.shrinkWrap,
                                      ),
                                      icon: const Icon(
                                        Icons.delete_sweep_rounded,
                                        size: 16,
                                      ),
                                      label: const Text(
                                        'Clear all',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                if (_showCompletedSection) ...[
                                  const SizedBox(height: 8),
                                  for (int i = 0;
                                      i < completedNotes.length;
                                      i++) ...[
                                    _buildNoteCard(
                                      context,
                                      p: p,
                                      state: state,
                                      note: completedNotes[i],
                                      notifier: notifier,
                                    ),
                                    if (i < completedNotes.length - 1)
                                      const SizedBox(height: 10),
                                  ],
                                ],
                              ],
                            ],
                          ),
                  ),
                ],
              );
            },
          ),

          // Soft Squircle (Casual) vs Sharp Chamfered NERV FAB (Evangelion)
          notesAsync.maybeWhen(
            data: (state) {
              if (state.categories.isEmpty) return const SizedBox.shrink();
              return Positioned(
                right: 16,
                bottom: 92 + MediaQuery.of(context).padding.bottom * 0.4,
                child: p.isAnime
                    ? EvaChamferBox(
                        cut: 8,
                        borderColor: RhythmPalette.onEvaOrangeTint,
                        backgroundColor: RhythmPalette.evaOrange,
                        borderWidth: 1.2,
                        padding: const EdgeInsets.all(13),
                        onTap: () => _showNoteSheet(
                          context,
                          p,
                          categories: state.categories,
                          initialCategoryId: state.selectedCategoryId ??
                              state.categories.first.id,
                        ),
                        child: const Icon(
                          Icons.add_rounded,
                          size: 26,
                          color: RhythmPalette.onEvaOrange,
                        ),
                      )
                    : InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () => _showNoteSheet(
                          context,
                          p,
                          categories: state.categories,
                          initialCategoryId: state.selectedCategoryId ??
                              state.categories.first.id,
                        ),
                        child: Container(
                          width: 56,
                          height: 56,
                          decoration: BoxDecoration(
                            color: RhythmPalette.periwinkle,
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.25),
                                blurRadius: 16,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.add_rounded,
                            size: 28,
                            color: RhythmPalette.onPeriwinkle,
                          ),
                        ),
                      ),
              );
            },
            orElse: () => const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }

  Widget _buildNoteCard(
    BuildContext context, {
    required RhythmPalette p,
    required NotesState state,
    required NoteModel note,
    required NotesNotifier notifier,
  }) {
    final category = state.categoryById(note.categoryId);
    final (catBg, catFg) =
        category != null ? _categoryTint(category, p) : (p.skyTint, p.onSkyTint);
    final expiryText = note.expiryLabel;

    return Dismissible(
      key: ValueKey('note_${note.id}'),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color: p.coralTint,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Icon(
          Icons.delete_outline_rounded,
          color: p.onCoralTint,
        ),
      ),
      onDismissed: (_) => notifier.deleteNote(note.id),
      child: RhythmCard(
        palette: p,
        onTap: () => _showNoteSheet(
          context,
          p,
          categories: state.categories,
          initialCategoryId: note.categoryId,
          editingNote: note,
        ),
        child: Row(
          children: [
            // Chunky Rounded Square Checkbox
            InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: () => notifier.toggleNoteCompleted(note),
              child: Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color:
                      note.isCompleted ? RhythmPalette.mint : Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: note.isCompleted
                        ? RhythmPalette.mint
                        : (p.isAnime ? p.inkOutline : p.borderSubtle),
                    width: 2,
                  ),
                ),
                child: note.isCompleted
                    ? const Icon(
                        Icons.check_rounded,
                        size: 16,
                        color: RhythmPalette.onMint,
                      )
                    : null,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    note.title,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: note.isCompleted ? p.textMuted : p.onCanvas,
                      decoration:
                          note.isCompleted ? TextDecoration.lineThrough : null,
                    ),
                  ),
                  if (note.content.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(
                      note.content,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: p.textMuted,
                      ),
                    ),
                  ],
                  if (category != null ||
                      note.formattedDue != null ||
                      expiryText != null) ...[
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        if (category != null)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: catBg,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              category.name,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: catFg,
                              ),
                            ),
                          ),
                        if (note.formattedDue != null)
                          _DeadlineBadge(
                            label: note.reminderLabel != null && !note.isCompleted
                                ? '${note.formattedDue!} • 🔔'
                                : note.formattedDue!,
                            isOverdue: note.isOverdue,
                            isDueToday: note.isDueToday,
                            isCompleted: note.isCompleted,
                            palette: p,
                          ),
                        if (expiryText != null)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: p.surfaceInset,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.auto_delete_outlined,
                                  size: 12,
                                  color: p.textMuted,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  expiryText,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: p.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            if (note.isCompleted)
              IconButton(
                tooltip: 'Delete permanently',
                onPressed: () => notifier.deleteNote(note.id),
                icon: Icon(
                  Icons.delete_outline_rounded,
                  size: 20,
                  color: p.onCoralTint,
                ),
              )
            else
              IconButton(
                tooltip: note.isPinnedToPopup
                    ? 'Unpin from blocker pop-up'
                    : 'Pin to blocker pop-up',
                onPressed: () => notifier.toggleNotePinned(note),
                icon: Icon(
                  note.isPinnedToPopup
                      ? Icons.push_pin_rounded
                      : Icons.push_pin_outlined,
                  size: 20,
                  color: note.isPinnedToPopup
                      ? RhythmPalette.peach
                      : p.textMuted,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmClearCompleted(
    BuildContext context, {
    required int count,
    required int? categoryId,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Completed Tasks?'),
        content: Text(
          'Permanently delete $count completed task${count > 1 ? 's' : ''} right now?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref
          .read(notesProvider.notifier)
          .clearCompletedNotes(categoryId: categoryId);
    }
  }

  (Color, Color) _categoryTint(CategoryModel cat, RhythmPalette p) {
    final lower = cat.name.toLowerCase();
    if (lower.contains('belanja') || cat.colorHex.contains('34D399')) {
      return (p.mintTint, p.onMintTint);
    }
    if (lower.contains('ide') || cat.colorHex.contains('FB923C') || cat.colorHex.contains('FBBF24')) {
      return (p.peachTint, p.onPeachTint);
    }
    if (lower.contains('penting') || cat.colorHex.contains('F87171')) {
      return (p.coralTint, p.onCoralTint);
    }
    return (p.skyTint, p.onSkyTint);
  }

  Future<void> _showManageCategoriesSheet(
    BuildContext context,
    RhythmPalette p,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: p.surfaceContainer,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetCtx) => Consumer(
        builder: (context, sheetRef, _) {
          final notesState = sheetRef.watch(notesProvider).value;
          final categories = notesState?.categories ?? const <CategoryModel>[];
          final notes = notesState?.notes ?? const <NoteModel>[];

          return SafeArea(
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
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Manage Categories',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: p.onCanvas,
                        ),
                      ),
                      InkWell(
                        borderRadius: BorderRadius.circular(999),
                        onTap: () => _showAddCategoryDialog(context, p),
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
                                size: 15,
                                color: RhythmPalette.onPeriwinkle,
                              ),
                              SizedBox(width: 4),
                              Text(
                                'New',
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
                  const SizedBox(height: 14),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 340),
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: categories.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final cat = categories[index];
                        final activeTasksCount = notes
                            .where(
                              (n) => n.categoryId == cat.id && !n.isCompleted,
                            )
                            .length;
                        return Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: p.surfaceInset,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 14,
                                height: 14,
                                decoration: BoxDecoration(
                                  color: cat.color,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      cat.name,
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w600,
                                        color: p.onCanvas,
                                      ),
                                    ),
                                    Text(
                                      '$activeTasksCount active task${activeTasksCount == 1 ? '' : 's'}',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: p.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              InkWell(
                                borderRadius: BorderRadius.circular(999),
                                onTap: () => _showAddCategoryDialog(
                                  context,
                                  p,
                                  editingCategory: cat,
                                ),
                                child: Container(
                                  width: 34,
                                  height: 34,
                                  decoration: BoxDecoration(
                                    color: p.surfaceContainer,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    Icons.edit_rounded,
                                    size: 16,
                                    color: p.textMuted,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              InkWell(
                                borderRadius: BorderRadius.circular(999),
                                onTap: categories.length <= 1
                                    ? null
                                    : () => _confirmDeleteCategory(
                                          context,
                                          cat,
                                          activeTasksCount,
                                        ),
                                child: Container(
                                  width: 34,
                                  height: 34,
                                  decoration: BoxDecoration(
                                    color: categories.length <= 1
                                        ? p.surfaceContainer
                                        : p.coralTint,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    Icons.delete_outline_rounded,
                                    size: 16,
                                    color: categories.length <= 1
                                        ? p.textMuted.withValues(alpha: 0.4)
                                        : p.onCoralTint,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 12),
                  Center(
                    child: Text(
                      'Deleting a category will also remove tasks inside it.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12, color: p.textMuted),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _confirmDeleteCategory(
    BuildContext context,
    CategoryModel cat,
    int activeTasksCount,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: Text('Delete "${cat.name}"?'),
        content: Text(
          activeTasksCount > 0
              ? 'This will permanently delete this category and its tasks ($activeTasksCount active).'
              : 'Delete this category permanently?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogCtx).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref.read(notesProvider.notifier).deleteCategory(cat.id);
    }
  }

  Future<void> _showAddCategoryDialog(
    BuildContext context,
    RhythmPalette p, {
    CategoryModel? editingCategory,
  }) async {
    await showDialog<void>(
      context: context,
      builder: (_) => _AddCategoryDialog(
        palette: p,
        presetColors: _presetColors,
        editingCategory: editingCategory,
        onSave: (name, colorHex) async {
          final notifier = ref.read(notesProvider.notifier);
          if (editingCategory == null) {
            await notifier.addCategory(name: name, colorHex: colorHex);
          } else {
            await notifier.updateCategory(
              id: editingCategory.id,
              name: name,
              colorHex: colorHex,
            );
          }
        },
      ),
    );
  }

  Future<void> _showNoteSheet(
    BuildContext context,
    RhythmPalette p, {
    required List<CategoryModel> categories,
    required int initialCategoryId,
    NoteModel? editingNote,
  }) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: p.surfaceContainer,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => _NoteEditorSheet(
        palette: p,
        categories: categories,
        initialCategoryId: initialCategoryId,
        editingNote: editingNote,
        onSave: ({
          required int categoryId,
          required String title,
          required String content,
          required bool isPinnedToPopup,
          int? dueAt,
          int? reminderOffsetMinutes,
        }) async {
          final notifier = ref.read(notesProvider.notifier);
          if (editingNote == null) {
            await notifier.addNote(
              categoryId: categoryId,
              title: title,
              content: content,
              isPinnedToPopup: isPinnedToPopup,
              dueAt: dueAt,
              reminderOffsetMinutes: reminderOffsetMinutes,
            );
          } else {
            await notifier.updateNote(
              id: editingNote.id,
              categoryId: categoryId,
              title: title,
              content: content,
              isPinnedToPopup: isPinnedToPopup,
              dueAt: dueAt,
              reminderOffsetMinutes: reminderOffsetMinutes,
            );
          }
        },
        onDelete: editingNote == null
            ? null
            : () => ref.read(notesProvider.notifier).deleteNote(editingNote.id),
      ),
    );
  }
}

class _AddCategoryDialog extends StatefulWidget {
  const _AddCategoryDialog({
    required this.palette,
    required this.presetColors,
    required this.onSave,
    this.editingCategory,
  });

  final RhythmPalette palette;
  final List<String> presetColors;
  final CategoryModel? editingCategory;
  final Future<void> Function(String name, String colorHex) onSave;

  @override
  State<_AddCategoryDialog> createState() => _AddCategoryDialogState();
}

class _AddCategoryDialogState extends State<_AddCategoryDialog> {
  late final TextEditingController _nameController;
  late String _selectedHex;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _nameController =
        TextEditingController(text: widget.editingCategory?.name ?? '');
    _selectedHex =
        widget.editingCategory?.colorHex ?? widget.presetColors.first;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    return AlertDialog(
      title: Text(
        widget.editingCategory == null ? 'New Category' : 'Edit Category',
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _nameController,
            decoration: const InputDecoration(
              hintText: 'e.g. Study, Groceries, Ideas',
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            children: widget.presetColors.map((hex) {
              final color = CategoryModel(
                id: 0,
                name: '',
                colorHex: hex,
              ).color;
              final isSelected = _selectedHex == hex;
              return GestureDetector(
                onTap: () => setState(() => _selectedHex = hex),
                child: Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                    border: isSelected
                        ? Border.all(color: p.onCanvas, width: 2.5)
                        : null,
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.of(context).pop(),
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
                  await widget.onSave(name, _selectedHex);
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

class _NoteEditorSheet extends StatefulWidget {
  const _NoteEditorSheet({
    required this.palette,
    required this.categories,
    required this.initialCategoryId,
    required this.onSave,
    this.editingNote,
    this.onDelete,
  });

  final RhythmPalette palette;
  final List<CategoryModel> categories;
  final int initialCategoryId;
  final NoteModel? editingNote;
  final Future<void> Function({
    required int categoryId,
    required String title,
    required String content,
    required bool isPinnedToPopup,
    int? dueAt,
    int? reminderOffsetMinutes,
  }) onSave;
  final Future<void> Function()? onDelete;

  @override
  State<_NoteEditorSheet> createState() => _NoteEditorSheetState();
}

class _NoteEditorSheetState extends State<_NoteEditorSheet> {
  late final TextEditingController _titleController;
  late final TextEditingController _contentController;
  late int _selectedCategoryId;
  late bool _isPinned;
  DateTime? _selectedDeadline;
  int? _reminderOffsetMinutes;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _titleController =
        TextEditingController(text: widget.editingNote?.title ?? '');
    _contentController =
        TextEditingController(text: widget.editingNote?.content ?? '');
    final hasInitial =
        widget.categories.any((c) => c.id == widget.initialCategoryId);
    _selectedCategoryId =
        hasInitial ? widget.initialCategoryId : widget.categories.first.id;
    _isPinned = widget.editingNote?.isPinnedToPopup ?? false;
    _selectedDeadline = widget.editingNote?.dueDateTime;
    _reminderOffsetMinutes = widget.editingNote?.reminderOffsetMinutes;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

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
                color: p.borderSubtle,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                widget.editingNote == null ? 'New Task / Note' : 'Edit Task',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: p.onCanvas,
                ),
              ),
              if (widget.onDelete != null)
                IconButton(
                  onPressed: _isSaving
                      ? null
                      : () async {
                          setState(() => _isSaving = true);
                          FocusScope.of(context).unfocus();
                          await widget.onDelete!();
                          if (context.mounted) {
                            Navigator.of(context).pop();
                          }
                        },
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    color: RhythmPalette.coral,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _titleController,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              hintText: 'Task or note title',
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _contentController,
            maxLines: 2,
            decoration: const InputDecoration(
              hintText: 'Details (optional)',
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'Category',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: p.textMuted,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: widget.categories.map((cat) {
              final isSelected = _selectedCategoryId == cat.id;
              return InkWell(
                borderRadius: BorderRadius.circular(999),
                onTap: () => setState(() => _selectedCategoryId = cat.id),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? RhythmPalette.periwinkle
                        : p.surfaceInset,
                    borderRadius: BorderRadius.circular(999),
                    border: p.isAnime
                        ? Border.all(color: p.inkOutline, width: 1.4)
                        : null,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircleAvatar(
                        radius: 4,
                        backgroundColor: isSelected
                            ? RhythmPalette.onPeriwinkle
                            : cat.color,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        cat.name,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: isSelected
                              ? RhythmPalette.onPeriwinkle
                              : p.onCanvas,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Deadline & Reminder',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: p.textMuted,
                ),
              ),
              if (_selectedDeadline != null)
                InkWell(
                  borderRadius: BorderRadius.circular(999),
                  onTap: () => setState(() {
                    _selectedDeadline = null;
                    _reminderOffsetMinutes = null;
                  }),
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    child: Text(
                      'Clear',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: RhythmPalette.coral,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: p.surfaceInset,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    _DeadlineQuickChip(
                      label: 'Today',
                      icon: Icons.today_rounded,
                      palette: p,
                      onTap: () {
                        final now = DateTime.now();
                        setState(() {
                          _selectedDeadline = DateTime(
                            now.year,
                            now.month,
                            now.day,
                            _selectedDeadline?.hour ?? 23,
                            _selectedDeadline?.minute ?? 59,
                          );
                          _reminderOffsetMinutes ??= 15;
                        });
                      },
                    ),
                    _DeadlineQuickChip(
                      label: 'Tomorrow',
                      icon: Icons.wb_sunny_outlined,
                      palette: p,
                      onTap: () {
                        final tmr = DateTime.now().add(const Duration(days: 1));
                        setState(() {
                          _selectedDeadline = DateTime(
                            tmr.year,
                            tmr.month,
                            tmr.day,
                            _selectedDeadline?.hour ?? 23,
                            _selectedDeadline?.minute ?? 59,
                          );
                          _reminderOffsetMinutes ??= 15;
                        });
                      },
                    ),
                    _DeadlineQuickChip(
                      label: _selectedDeadline != null
                          ? (NoteModel.formatDeadline(_selectedDeadline) ??
                              'Pick Date')
                          : 'Pick Date',
                      icon: Icons.event_rounded,
                      highlighted: _selectedDeadline != null,
                      palette: p,
                      onTap: _pickCustomDeadline,
                    ),
                  ],
                ),
                if (_selectedDeadline != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    'Notify Me',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: p.textMuted,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final opt in const [
                        (0, 'At time'),
                        (15, '15m before'),
                        (60, '1h before'),
                        (1440, '1 day before'),
                        (null, 'None'),
                      ])
                        InkWell(
                          borderRadius: BorderRadius.circular(999),
                          onTap: () =>
                              setState(() => _reminderOffsetMinutes = opt.$1),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: _reminderOffsetMinutes == opt.$1
                                  ? p.periwinkleTint
                                  : p.surfaceContainer,
                              borderRadius: BorderRadius.circular(999),
                              border: _reminderOffsetMinutes == opt.$1
                                  ? Border.all(
                                      color: RhythmPalette.periwinkle,
                                      width: 1.2,
                                    )
                                  : null,
                            ),
                            child: Text(
                              opt.$2,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: _reminderOffsetMinutes == opt.$1
                                    ? p.onPeriwinkleTint
                                    : p.textMuted,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 10),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: _isPinned,
            onChanged: (val) => setState(() => _isPinned = val),
            title: const Text('Pin to Blocker Pop-up'),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _isSaving
                  ? null
                  : () async {
                      final title = _titleController.text.trim();
                      if (title.isEmpty) return;
                      setState(() => _isSaving = true);
                      FocusScope.of(context).unfocus();
                      await widget.onSave(
                        categoryId: _selectedCategoryId,
                        title: title,
                        content: _contentController.text,
                        isPinnedToPopup: _isPinned,
                        dueAt: _selectedDeadline?.millisecondsSinceEpoch,
                        reminderOffsetMinutes: _selectedDeadline != null
                            ? _reminderOffsetMinutes
                            : null,
                      );
                      if (context.mounted) {
                        Navigator.of(context).pop();
                      }
                    },
              child: Text(
                widget.editingNote == null ? 'Save Task' : 'Update Task',
              ),
            ),
          ),
        ],
      ),
      ),
    );
  }

  Future<void> _pickCustomDeadline() async {
    final now = DateTime.now();
    final initial = _selectedDeadline ?? now;
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: initial.isBefore(now.subtract(const Duration(days: 365)))
          ? now
          : initial,
      firstDate: now.subtract(const Duration(days: 365)),
      lastDate: now.add(const Duration(days: 365 * 5)),
    );
    if (pickedDate == null || !mounted) return;

    final pickedTime = await showTimePicker(
      context: context,
      initialTime: _selectedDeadline != null
          ? TimeOfDay.fromDateTime(_selectedDeadline!)
          : const TimeOfDay(hour: 23, minute: 59),
    );
    if (!mounted) return;

    final time = pickedTime ?? const TimeOfDay(hour: 23, minute: 59);
    setState(() {
      _selectedDeadline = DateTime(
        pickedDate.year,
        pickedDate.month,
        pickedDate.day,
        time.hour,
        time.minute,
      );
      _reminderOffsetMinutes ??= 15;
    });
  }
}

class _DeadlineBadge extends StatelessWidget {
  const _DeadlineBadge({
    required this.label,
    required this.isOverdue,
    required this.isDueToday,
    required this.isCompleted,
    required this.palette,
  });

  final String label;
  final bool isOverdue;
  final bool isDueToday;
  final bool isCompleted;
  final RhythmPalette palette;

  @override
  Widget build(BuildContext context) {
    final Color bg;
    final Color fg;
    final IconData icon;

    if (isCompleted) {
      bg = palette.surfaceInset;
      fg = palette.textMuted;
      icon = Icons.event_available_rounded;
    } else if (isOverdue) {
      bg = palette.coralTint;
      fg = palette.onCoralTint;
      icon = Icons.warning_amber_rounded;
    } else if (isDueToday) {
      bg = palette.peachTint;
      fg = palette.onPeachTint;
      icon = Icons.schedule_rounded;
    } else {
      bg = palette.periwinkleTint;
      fg = palette.onPeriwinkleTint;
      icon = Icons.event_rounded;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: fg),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: fg,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _DeadlineQuickChip extends StatelessWidget {
  const _DeadlineQuickChip({
    required this.label,
    required this.icon,
    required this.palette,
    required this.onTap,
    this.highlighted = false,
  });

  final String label;
  final IconData icon;
  final RhythmPalette palette;
  final VoidCallback onTap;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: highlighted ? palette.peachTint : palette.surfaceInset,
          borderRadius: BorderRadius.circular(999),
          border: palette.isAnime
              ? Border.all(color: palette.inkOutline, width: 1.4)
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 14,
              color: highlighted ? palette.onPeachTint : palette.textMuted,
            ),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: highlighted ? palette.onPeachTint : palette.onCanvas,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CategoryFilterPill extends StatelessWidget {
  const _CategoryFilterPill({
    required this.label,
    required this.isSelected,
    required this.tintBg,
    required this.tintFg,
    required this.palette,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final Color tintBg;
  final Color tintFg;
  final RhythmPalette palette;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: isSelected ? RhythmPalette.periwinkle : tintBg,
            borderRadius: BorderRadius.circular(999),
            border: palette.isAnime
                ? Border.all(color: palette.inkOutline, width: 1.4)
                : null,
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: isSelected ? RhythmPalette.onPeriwinkle : tintFg,
            ),
          ),
        ),
      ),
    );
  }
}
