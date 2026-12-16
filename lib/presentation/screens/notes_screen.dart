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

  /// Tugas dengan subtask aktif terbuka secara default kecuali ditutup manual.
  final Set<int> _collapsedTaskIds = <int>{};
  /// Tugas tanpa subtask yang dibuka manual untuk menambah subtask inline.
  final Set<int> _expandedEmptyTaskIds = <int>{};

  int? _addingSubtaskForTaskId;
  final TextEditingController _inlineSubtaskController =
      TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    _inlineSubtaskController.dispose();
    super.dispose();
  }

  bool _isTaskExpanded(NoteModel task) {
    if (_addingSubtaskForTaskId == task.id) return true;
    if (task.subtasks.isEmpty) {
      return _expandedEmptyTaskIds.contains(task.id);
    }
    if (task.isCompleted) {
      return _expandedEmptyTaskIds.contains(task.id);
    }
    return !_collapsedTaskIds.contains(task.id);
  }

  void _toggleTaskExpanded(NoteModel task) {
    setState(() {
      final currentlyExpanded = _isTaskExpanded(task);
      if (task.subtasks.isEmpty || task.isCompleted) {
        if (currentlyExpanded) {
          _expandedEmptyTaskIds.remove(task.id);
          if (_addingSubtaskForTaskId == task.id) {
            _addingSubtaskForTaskId = null;
            _inlineSubtaskController.clear();
          }
        } else {
          _expandedEmptyTaskIds.add(task.id);
        }
      } else {
        if (currentlyExpanded) {
          _collapsedTaskIds.add(task.id);
          if (_addingSubtaskForTaskId == task.id) {
            _addingSubtaskForTaskId = null;
            _inlineSubtaskController.clear();
          }
        } else {
          _collapsedTaskIds.remove(task.id);
        }
      }
    });
  }

  bool _matchesQuery(NoteModel item) {
    if (_searchQuery.isEmpty) return true;
    final q = _searchQuery.toLowerCase();
    if (item.title.toLowerCase().contains(q)) return true;
    if (item.content.toLowerCase().contains(q)) return true;
    for (final sub in item.subtasks) {
      if (sub.title.toLowerCase().contains(q)) return true;
    }
    return false;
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
            error: (err, _) =>
                Center(child: Text('Error loading notes & tasks: $err')),
            data: (state) {
              final filteredTasks = state.visibleTasks
                  .where(_matchesQuery)
                  .toList(growable: false);
              final activeTasks = filteredTasks
                  .where((t) => !t.isCompleted)
                  .toList(growable: false);
              final completedTasks = filteredTasks
                  .where((t) => t.isCompleted)
                  .toList(growable: false);

              final freeformNotes = state.visibleFreeformNotes
                  .where(_matchesQuery)
                  .toList()
                ..sort((a, b) {
                  if (a.isPinnedToPopup != b.isPinnedToPopup) {
                    return a.isPinnedToPopup ? -1 : 1;
                  }
                  return b.createdAt.compareTo(a.createdAt);
                });

              final defaultCatId = state.selectedCategoryId ??
                  (state.categories.isNotEmpty ? state.categories.first.id : 1);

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
                                EvaParallelogramBox(
                                  skew: 6.0,
                                  fillColor: RhythmPalette.evaOrangeTint,
                                  borderColor: RhythmPalette.evaOrange,
                                  borderWidth: 1.5,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                    vertical: 8,
                                  ),
                                  onTap: () =>
                                      _showManageCategoriesSheet(context, p),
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
                                          color: RhythmPalette.onEvaOrangeTint,
                                        ),
                                      ),
                                    ],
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
                        decoration: InputDecoration(
                          hintText:
                              'Search tasks, subtasks, or field notes...',
                          prefixIcon: const Icon(Icons.search_rounded),
                          border: OutlineInputBorder(
                            borderRadius: p.borderRadius(14),
                          ),
                        ),
                      ),
                    ),

                  // Category Filter Chips
                  SizedBox(
                    height: p.isAnime ? 34 : 40,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      children: [
                        _CategoryFilterPill(
                          label: 'All',
                          isSelected: state.selectedCategoryId == null,
                          tintBg: p.isAnime
                              ? RhythmPalette.evaInset
                              : p.periwinkleTint,
                          tintFg: p.isAnime
                              ? RhythmPalette.evaMuted
                              : p.onPeriwinkleTint,
                          evaBorder: RhythmPalette.evaLine,
                          palette: p,
                          onTap: () => notifier.selectCategory(null),
                        ),
                        ...state.categories.map((cat) {
                          final (tintBg, tintFg, evaBorder) =
                              _categoryColors(cat, p, forFilterChip: true);
                          return _CategoryFilterPill(
                            label: cat.name,
                            isSelected: state.selectedCategoryId == cat.id,
                            tintBg: tintBg,
                            tintFg: tintFg,
                            evaBorder: evaBorder,
                            palette: p,
                            onTap: () => notifier.selectCategory(cat.id),
                          );
                        }),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Unified Scrollable Body containing separated Section 1 (Tasks) & Section 2 (Notes)
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(16, 2, 16, 168),
                      children: [
                        // ==========================================
                        // SECTION 1: TASKS (Checklist + Subtasks)
                        // ==========================================
                        _buildTasksSectionHeader(
                          context,
                          p: p,
                          activeCount: activeTasks.length,
                          onQuickAddTask: state.categories.isEmpty
                              ? null
                              : () => _showEntryEditorSheet(
                                    context,
                                    p,
                                    categories: state.categories,
                                    initialCategoryId: defaultCatId,
                                    initialEntryType: NoteEntryType.task,
                                  ),
                        ),
                        const SizedBox(height: 10),

                        if (activeTasks.isEmpty && completedTasks.isEmpty)
                          _buildSectionEmptyCard(
                            p: p,
                            isTaskSection: true,
                            isFiltered: _searchQuery.isNotEmpty ||
                                state.selectedCategoryId != null,
                            onAdd: state.categories.isEmpty
                                ? null
                                : () => _showEntryEditorSheet(
                                      context,
                                      p,
                                      categories: state.categories,
                                      initialCategoryId: defaultCatId,
                                      initialEntryType: NoteEntryType.task,
                                    ),
                          )
                        else ...[
                          for (int i = 0; i < activeTasks.length; i++) ...[
                            _buildTaskCard(
                              context,
                              p: p,
                              state: state,
                              task: activeTasks[i],
                              notifier: notifier,
                            ),
                            if (i < activeTasks.length - 1)
                              const SizedBox(height: 10),
                          ],

                          // Completed Tasks Subsection (3-day auto-expiry + manual clear)
                          if (completedTasks.isNotEmpty) ...[
                            if (activeTasks.isNotEmpty)
                              const SizedBox(height: 14),
                            Row(
                              children: [
                                Expanded(
                                  child: InkWell(
                                    borderRadius: p.borderRadius(10),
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
                                                  p.isAnime
                                                      ? 'COMPLETED (${completedTasks.length})'
                                                      : 'Completed (${completedTasks.length})',
                                                  style: TextStyle(
                                                    fontFamily: p.isAnime
                                                        ? 'monospace'
                                                        : null,
                                                    fontSize: 12.5,
                                                    fontWeight: FontWeight.w700,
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
                                  onPressed: () => _confirmClearCompleted(
                                    context,
                                    count: completedTasks.length,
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
                                  i < completedTasks.length;
                                  i++) ...[
                                _buildTaskCard(
                                  context,
                                  p: p,
                                  state: state,
                                  task: completedTasks[i],
                                  notifier: notifier,
                                ),
                                if (i < completedTasks.length - 1)
                                  const SizedBox(height: 10),
                              ],
                            ],
                          ],
                        ],

                        const SizedBox(height: 22),

                        // ==========================================
                        // SECTION 2: NOTES (Freeform Field Data)
                        // ==========================================
                        _buildNotesSectionHeader(
                          context,
                          p: p,
                          notesCount: freeformNotes.length,
                          onQuickAddNote: state.categories.isEmpty
                              ? null
                              : () => _showEntryEditorSheet(
                                    context,
                                    p,
                                    categories: state.categories,
                                    initialCategoryId: defaultCatId,
                                    initialEntryType: NoteEntryType.note,
                                  ),
                        ),
                        const SizedBox(height: 10),

                        if (freeformNotes.isEmpty)
                          _buildSectionEmptyCard(
                            p: p,
                            isTaskSection: false,
                            isFiltered: _searchQuery.isNotEmpty ||
                                state.selectedCategoryId != null,
                            onAdd: state.categories.isEmpty
                                ? null
                                : () => _showEntryEditorSheet(
                                      context,
                                      p,
                                      categories: state.categories,
                                      initialCategoryId: defaultCatId,
                                      initialEntryType: NoteEntryType.note,
                                    ),
                          )
                        else
                          for (int i = 0; i < freeformNotes.length; i++) ...[
                            _buildFreeformNoteCard(
                              context,
                              p: p,
                              state: state,
                              note: freeformNotes[i],
                              index: i,
                              notifier: notifier,
                            ),
                            if (i < freeformNotes.length - 1)
                              const SizedBox(height: 10),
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
              final defaultCatId =
                  state.selectedCategoryId ?? state.categories.first.id;
              return Positioned(
                right: 16,
                bottom: 92 + MediaQuery.of(context).padding.bottom * 0.4,
                child: p.isAnime
                    ? Container(
                        decoration: const BoxDecoration(
                          boxShadow: [
                            BoxShadow(
                              color: Color(0x73D4773B),
                              blurRadius: 18,
                            ),
                          ],
                        ),
                        child: EvaChamferBox(
                          cut: 8,
                          borderColor: RhythmPalette.onEvaOrangeTint,
                          backgroundColor: RhythmPalette.evaOrange,
                          borderWidth: 1.2,
                          padding: const EdgeInsets.all(13),
                          onTap: () => _showEntryEditorSheet(
                            context,
                            p,
                            categories: state.categories,
                            initialCategoryId: defaultCatId,
                            initialEntryType: NoteEntryType.task,
                          ),
                          child: const Icon(
                            Icons.add_rounded,
                            size: 26,
                            color: RhythmPalette.onEvaOrange,
                          ),
                        ),
                      )
                    : InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () => _showEntryEditorSheet(
                          context,
                          p,
                          categories: state.categories,
                          initialCategoryId: defaultCatId,
                          initialEntryType: NoteEntryType.task,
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

  Widget _buildTasksSectionHeader(
    BuildContext context, {
    required RhythmPalette p,
    required int activeCount,
    required VoidCallback? onQuickAddTask,
  }) {
    return Container(
      padding: EdgeInsets.only(bottom: p.isAnime ? 6 : 2),
      decoration: p.isAnime
          ? const BoxDecoration(
              border: Border(
                bottom: BorderSide(color: RhythmPalette.evaLine),
              ),
            )
          : null,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Row(
              children: [
                if (!p.isAnime) ...[
                  const Icon(
                    Icons.check_box_rounded,
                    size: 17,
                    color: RhythmPalette.periwinkle,
                  ),
                  const SizedBox(width: 6),
                ],
                Flexible(
                  child: Text(
                    p.isAnime ? '|| TASKS // DIRECTIVES ||' : 'Tasks',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: p.isAnime ? RhythmPalette.evaOrange : p.onCanvas,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (p.isAnime)
                EvaParallelogramBox(
                  skew: 5.5,
                  fillColor: RhythmPalette.evaOrangeTint,
                  borderColor: RhythmPalette.evaOrange,
                  borderWidth: 1.2,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  child: Text(
                    '$activeCount ACTIVE',
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: RhythmPalette.onEvaOrangeTint,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                )
              else
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: p.periwinkleTint,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '$activeCount Active',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: p.onPeriwinkleTint,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              if (onQuickAddTask != null) ...[
                const SizedBox(width: 6),
                InkWell(
                  borderRadius: p.borderRadius(999),
                  onTap: onQuickAddTask,
                  child: Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color:
                          p.isAnime ? RhythmPalette.evaCard : p.surfaceContainer,
                      borderRadius: p.borderRadius(999),
                      border: Border.all(
                        color: p.isAnime
                            ? RhythmPalette.evaOrange
                            : p.borderSubtle,
                      ),
                    ),
                    child: Icon(
                      Icons.add_rounded,
                      size: 15,
                      color: p.isAnime
                          ? RhythmPalette.onEvaOrangeTint
                          : p.onPeriwinkleTint,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildNotesSectionHeader(
    BuildContext context, {
    required RhythmPalette p,
    required int notesCount,
    required VoidCallback? onQuickAddNote,
  }) {
    final labelText = p.isAnime
        ? '$notesCount ${notesCount == 1 ? 'NOTE' : 'NOTES'}'
        : '$notesCount ${notesCount == 1 ? 'Note' : 'Notes'}';

    return Container(
      padding: EdgeInsets.only(bottom: p.isAnime ? 6 : 2),
      decoration: p.isAnime
          ? const BoxDecoration(
              border: Border(
                bottom: BorderSide(color: RhythmPalette.evaLine),
              ),
            )
          : null,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Row(
              children: [
                if (!p.isAnime) ...[
                  const Icon(
                    Icons.sticky_note_2_rounded,
                    size: 17,
                    color: RhythmPalette.peach,
                  ),
                  const SizedBox(width: 6),
                ],
                Flexible(
                  child: Text(
                    p.isAnime ? '|| NOTES // FIELD DATA ||' : 'Notes',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: p.isAnime ? RhythmPalette.evaGreen : p.onCanvas,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (p.isAnime)
                EvaParallelogramBox(
                  skew: 5.5,
                  fillColor: RhythmPalette.evaGreenTint,
                  borderColor: RhythmPalette.evaGreen,
                  tipAccentColor: RhythmPalette.evaOrange,
                  borderWidth: 1.2,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  child: Text(
                    labelText,
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: RhythmPalette.onEvaGreenTint,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                )
              else
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: p.peachTint,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    labelText,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: p.onPeachTint,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              if (onQuickAddNote != null) ...[
                const SizedBox(width: 6),
                InkWell(
                  borderRadius: p.borderRadius(999),
                  onTap: onQuickAddNote,
                  child: Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color:
                          p.isAnime ? RhythmPalette.evaCard : p.surfaceContainer,
                      borderRadius: p.borderRadius(999),
                      border: Border.all(
                        color: p.isAnime
                            ? RhythmPalette.evaGreen
                            : p.borderSubtle,
                      ),
                    ),
                    child: Icon(
                      Icons.add_rounded,
                      size: 15,
                      color: p.isAnime
                          ? RhythmPalette.onEvaGreenTint
                          : p.onPeachTint,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSectionEmptyCard({
    required RhythmPalette p,
    required bool isTaskSection,
    required bool isFiltered,
    required VoidCallback? onAdd,
  }) {
    final accent = isTaskSection
        ? (p.isAnime ? RhythmPalette.evaOrange : RhythmPalette.periwinkle)
        : (p.isAnime ? RhythmPalette.evaGreen : RhythmPalette.peach);
    final title = isFiltered
        ? (isTaskSection ? 'No matching tasks' : 'No matching notes')
        : (isTaskSection
            ? 'No active tasks yet'
            : 'No freeform notes yet');
    final subtitle = isTaskSection
        ? 'Tap to create a checklist task with nested subtasks.'
        : 'Tap to capture project ideas, summaries, or field notes.';

    return RhythmCard(
      palette: p,
      borderRadius: 16,
      evaBorderColor: RhythmPalette.evaLine,
      evaLeftAccent: p.isAnime ? accent : null,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      onTap: onAdd,
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: p.isAnime
                  ? (isTaskSection
                      ? RhythmPalette.evaOrangeTint
                      : RhythmPalette.evaGreenTint)
                  : (isTaskSection ? p.periwinkleTint : p.peachTint),
              borderRadius: p.borderRadius(10),
              border: p.isAnime ? Border.all(color: accent) : null,
            ),
            child: Icon(
              isTaskSection
                  ? Icons.checklist_rounded
                  : Icons.sticky_note_2_outlined,
              size: 18,
              color: p.isAnime
                  ? (isTaskSection
                      ? RhythmPalette.onEvaOrangeTint
                      : RhythmPalette.onEvaGreenTint)
                  : (isTaskSection ? p.onPeriwinkleTint : p.onPeachTint),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: p.onCanvas,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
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
    );
  }

  Widget _buildTaskCard(
    BuildContext context, {
    required RhythmPalette p,
    required NotesState state,
    required NoteModel task,
    required NotesNotifier notifier,
  }) {
    final category = state.categoryById(task.categoryId);
    final (catBg, catFg, catBorder) = category != null
        ? _categoryColors(category, p, forFilterChip: false)
        : (p.skyTint, p.onSkyTint, RhythmPalette.evaOrange);
    final expiryText = task.expiryLabel;
    final expanded = _isTaskExpanded(task);
    final hasSubtasks = task.subtasks.isNotEmpty;
    final doneSubs = task.completedSubtasksCount;
    final totalSubs = task.subtasks.length;
    final isPartial = !task.isCompleted && doneSubs > 0;
    final highlightEvaBorder =
        !task.isCompleted && (expanded && hasSubtasks || isPartial);

    return Dismissible(
      key: ValueKey('task_${task.id}'),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color: p.coralTint,
          borderRadius: p.borderRadius(16),
          border: p.isAnime ? Border.all(color: RhythmPalette.evaRed) : null,
        ),
        child: Icon(
          Icons.delete_outline_rounded,
          color: p.onCoralTint,
        ),
      ),
      onDismissed: (_) => notifier.deleteNote(task.id),
      child: RhythmCard(
        palette: p,
        borderRadius: 16,
        evaBorderColor: highlightEvaBorder
            ? RhythmPalette.evaOrange
            : RhythmPalette.evaLine,
        padding: EdgeInsets.all(p.isAnime ? 14 : 16),
        onTap: () => _showEntryEditorSheet(
          context,
          p,
          categories: state.categories,
          initialCategoryId: task.categoryId,
          initialEntryType: NoteEntryType.task,
          editingNote: task,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Parent Task Header Row
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Parent Checkbox (Empty / Partial Square / Completed Check)
                InkWell(
                  borderRadius: p.borderRadius(6),
                  onTap: () => notifier.toggleNoteCompleted(task),
                  child: Container(
                    width: p.isAnime ? 20 : 24,
                    height: p.isAnime ? 20 : 24,
                    decoration: BoxDecoration(
                      color: task.isCompleted
                          ? (p.isAnime
                              ? RhythmPalette.evaGreen
                              : RhythmPalette.mint)
                          : (p.isAnime
                              ? RhythmPalette.evaInset
                              : Colors.transparent),
                      borderRadius: p.borderRadius(6),
                      border: task.isCompleted
                          ? null
                          : Border.all(
                              color: isPartial
                                  ? (p.isAnime
                                      ? RhythmPalette.evaOrange
                                      : RhythmPalette.periwinkle
                                          .withValues(alpha: 0.7))
                                  : (p.isAnime
                                      ? RhythmPalette.evaLine
                                      : p.borderSubtle),
                              width: p.isAnime ? 1.5 : 2,
                            ),
                    ),
                    alignment: Alignment.center,
                    child: task.isCompleted
                        ? Icon(
                            Icons.check_rounded,
                            size: p.isAnime ? 14 : 16,
                            color: p.isAnime
                                ? RhythmPalette.onEvaGreen
                                : RhythmPalette.onMint,
                          )
                        : isPartial
                            ? Container(
                                width: 10,
                                height: 10,
                                decoration: BoxDecoration(
                                  color: p.isAnime
                                      ? RhythmPalette.evaOrange
                                      : RhythmPalette.periwinkle
                                          .withValues(alpha: 0.5),
                                  borderRadius: p.borderRadius(3),
                                ),
                              )
                            : null,
                  ),
                ),
                const SizedBox(width: 12),

                // Task Title + Badges (Category, Subtask Ratio 1/3, Deadline, Expiry)
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        task.title,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: task.isCompleted ? p.textMuted : p.onCanvas,
                          decoration: task.isCompleted
                              ? TextDecoration.lineThrough
                              : null,
                        ),
                      ),
                      if (task.content.isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Text(
                          task.content,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            color: p.textMuted,
                          ),
                        ),
                      ],
                      if (category != null ||
                          hasSubtasks ||
                          task.formattedDue != null ||
                          expiryText != null) ...[
                        const SizedBox(height: 5),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            if (category != null)
                              if (p.isAnime)
                                EvaParallelogramBox(
                                  skew: 5.0,
                                  fillColor: catBg,
                                  borderColor:
                                      catBorder.withValues(alpha: 0.75),
                                  tipAccentColor:
                                      catBorder == RhythmPalette.evaGreen
                                          ? RhythmPalette.evaOrange
                                          : null,
                                  borderWidth: 1.1,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 7,
                                    vertical: 2,
                                  ),
                                  child: Text(
                                    category.name,
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                      color: catFg,
                                    ),
                                  ),
                                )
                              else
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: catBg,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    category.name,
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                      color: catFg,
                                    ),
                                  ),
                                ),
                            if (hasSubtasks)
                              if (p.isAnime)
                                EvaParallelogramBox(
                                  skew: 5.0,
                                  fillColor: doneSubs == totalSubs
                                      ? RhythmPalette.evaGreenTint
                                      : RhythmPalette.evaInset,
                                  borderColor: doneSubs == totalSubs
                                      ? RhythmPalette.evaGreen
                                      : RhythmPalette.evaLine,
                                  tipAccentColor: doneSubs == totalSubs
                                      ? RhythmPalette.evaOrange
                                      : null,
                                  borderWidth: 1.1,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 7,
                                    vertical: 2,
                                  ),
                                  child: Text(
                                    '$doneSubs/$totalSubs',
                                    style: TextStyle(
                                      fontFamily: 'monospace',
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                      color: doneSubs == totalSubs
                                          ? RhythmPalette.onEvaGreenTint
                                          : p.textMuted,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                )
                              else
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: doneSubs == totalSubs
                                        ? p.mintTint
                                        : p.surfaceInset,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    '$doneSubs/$totalSubs',
                                    style: TextStyle(
                                      fontFamily: 'monospace',
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                      color: doneSubs == totalSubs
                                          ? p.onMintTint
                                          : p.textMuted,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                ),
                            if (task.formattedDue != null)
                              _DeadlineBadge(
                                label:
                                    task.reminderLabel != null && !task.isCompleted
                                        ? '${task.formattedDue!} • 🔔'
                                        : task.formattedDue!,
                                isOverdue: task.isOverdue,
                                isDueToday: task.isDueToday,
                                isCompleted: task.isCompleted,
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
                                  borderRadius: p.borderRadius(999),
                                  border: p.isAnime
                                      ? Border.all(color: RhythmPalette.evaLine)
                                      : null,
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
                const SizedBox(width: 6),

                // Right Action Icons: Pin / Delete + Subtask Expand Toggle
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (task.isCompleted)
                      InkWell(
                        borderRadius: p.borderRadius(999),
                        onTap: () => notifier.deleteNote(task.id),
                        child: Padding(
                          padding: const EdgeInsets.all(4),
                          child: Icon(
                            Icons.delete_outline_rounded,
                            size: 19,
                            color: p.onCoralTint,
                          ),
                        ),
                      )
                    else
                      InkWell(
                        borderRadius: p.borderRadius(999),
                        onTap: () => notifier.toggleNotePinned(task),
                        child: Padding(
                          padding: const EdgeInsets.all(4),
                          child: Icon(
                            task.isPinnedToPopup
                                ? Icons.push_pin_rounded
                                : Icons.push_pin_outlined,
                            size: 19,
                            color: task.isPinnedToPopup
                                ? (p.isAnime
                                    ? RhythmPalette.evaOrange
                                    : RhythmPalette.peach)
                                : p.textMuted,
                          ),
                        ),
                      ),
                    const SizedBox(width: 4),
                    InkWell(
                      borderRadius: p.borderRadius(999),
                      onTap: () => _toggleTaskExpanded(task),
                      child: Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: p.isAnime
                              ? RhythmPalette.evaInset
                              : Colors.transparent,
                          borderRadius: p.borderRadius(999),
                          border: p.isAnime
                              ? Border.all(color: RhythmPalette.evaLine)
                              : null,
                        ),
                        alignment: Alignment.center,
                        child: Icon(
                          expanded
                              ? Icons.expand_less_rounded
                              : Icons.expand_more_rounded,
                          size: 19,
                          color: p.textMuted,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),

            // Nested Subtasks Block (with vertical left accent bar + inline Add Subtask)
            if (expanded) ...[
              const SizedBox(height: 12),
              Container(
                margin: const EdgeInsets.only(left: 8),
                padding: const EdgeInsets.only(left: 12),
                decoration: BoxDecoration(
                  border: Border(
                    left: BorderSide(
                      width: 2,
                      color: p.isAnime
                          ? RhythmPalette.evaOrange.withValues(alpha: 0.7)
                          : p.borderSubtle,
                    ),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (int s = 0; s < task.subtasks.length; s++) ...[
                      _buildSubtaskRow(
                        p: p,
                        parentTask: task,
                        subtask: task.subtasks[s],
                        notifier: notifier,
                      ),
                      if (s < task.subtasks.length - 1)
                        const SizedBox(height: 8),
                    ],
                    if (task.subtasks.isNotEmpty) const SizedBox(height: 8),

                    // Inline Add Subtask Input or "+ Add subtask" Button
                    if (_addingSubtaskForTaskId == task.id)
                      Row(
                        children: [
                          Expanded(
                            child: SizedBox(
                              height: 34,
                              child: TextField(
                                controller: _inlineSubtaskController,
                                autofocus: true,
                                style: TextStyle(
                                  fontSize: 13.5,
                                  color: p.onCanvas,
                                ),
                                textInputAction: TextInputAction.done,
                                onSubmitted: (val) =>
                                    _submitInlineSubtask(task.id, notifier),
                                decoration: InputDecoration(
                                  hintText: 'Add subtask...',
                                  hintStyle: TextStyle(
                                    fontSize: 13,
                                    color: p.textMuted,
                                  ),
                                  isDense: true,
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 7,
                                  ),
                                  filled: true,
                                  fillColor: p.surfaceInset,
                                  border: OutlineInputBorder(
                                    borderRadius: p.borderRadius(8),
                                    borderSide: BorderSide(
                                      color: p.isAnime
                                          ? RhythmPalette.evaOrange
                                          : p.borderSubtle,
                                    ),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: p.borderRadius(8),
                                    borderSide: BorderSide(
                                      color: p.isAnime
                                          ? RhythmPalette.evaOrange
                                          : p.borderSubtle,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          InkWell(
                            borderRadius: p.borderRadius(8),
                            onTap: () =>
                                _submitInlineSubtask(task.id, notifier),
                            child: Container(
                              width: 30,
                              height: 30,
                              decoration: BoxDecoration(
                                color: p.isAnime
                                    ? RhythmPalette.evaOrange
                                    : RhythmPalette.periwinkle,
                                borderRadius: p.borderRadius(8),
                              ),
                              child: Icon(
                                Icons.check_rounded,
                                size: 16,
                                color: p.isAnime
                                    ? RhythmPalette.onEvaOrange
                                    : RhythmPalette.onPeriwinkle,
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          InkWell(
                            borderRadius: p.borderRadius(8),
                            onTap: () {
                              setState(() {
                                _addingSubtaskForTaskId = null;
                                _inlineSubtaskController.clear();
                              });
                            },
                            child: Padding(
                              padding: const EdgeInsets.all(4),
                              child: Icon(
                                Icons.close_rounded,
                                size: 17,
                                color: p.textMuted,
                              ),
                            ),
                          ),
                        ],
                      )
                    else
                      InkWell(
                        borderRadius: p.borderRadius(6),
                        onTap: () {
                          setState(() {
                            _addingSubtaskForTaskId = task.id;
                            _expandedEmptyTaskIds.add(task.id);
                            _collapsedTaskIds.remove(task.id);
                            _inlineSubtaskController.clear();
                          });
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: 2,
                            horizontal: 2,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.add_rounded,
                                size: 15,
                                color: p.isAnime
                                    ? RhythmPalette.onEvaOrangeTint
                                    : p.onPeriwinkleTint,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'Add subtask',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: p.isAnime
                                      ? RhythmPalette.onEvaOrangeTint
                                      : p.onPeriwinkleTint,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _submitInlineSubtask(
    int taskId,
    NotesNotifier notifier,
  ) async {
    final text = _inlineSubtaskController.text.trim();
    if (text.isEmpty) {
      setState(() {
        _addingSubtaskForTaskId = null;
        _inlineSubtaskController.clear();
      });
      return;
    }
    _inlineSubtaskController.clear();
    await notifier.addSubtask(noteId: taskId, title: text);
    if (mounted) {
      setState(() {
        _collapsedTaskIds.remove(taskId);
      });
    }
  }

  Widget _buildSubtaskRow({
    required RhythmPalette p,
    required NoteModel parentTask,
    required SubtaskModel subtask,
    required NotesNotifier notifier,
  }) {
    return Row(
      children: [
        Expanded(
          child: InkWell(
            borderRadius: p.borderRadius(6),
            onTap: () => notifier.toggleSubtaskCompleted(
              parentTask: parentTask,
              subtask: subtask,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                children: [
                  Container(
                    width: p.isAnime ? 16 : 20,
                    height: p.isAnime ? 16 : 20,
                    decoration: BoxDecoration(
                      color: subtask.isCompleted
                          ? (p.isAnime
                              ? RhythmPalette.evaGreen
                              : RhythmPalette.mint)
                          : (p.isAnime
                              ? RhythmPalette.evaInset
                              : Colors.transparent),
                      borderRadius: p.borderRadius(5),
                      border: subtask.isCompleted
                          ? null
                          : Border.all(
                              color: p.isAnime
                                  ? RhythmPalette.evaLine
                                  : p.borderSubtle,
                              width: p.isAnime ? 1.5 : 2,
                            ),
                    ),
                    alignment: Alignment.center,
                    child: subtask.isCompleted
                        ? Icon(
                            Icons.check_rounded,
                            size: p.isAnime ? 12 : 13,
                            color: p.isAnime
                                ? RhythmPalette.onEvaGreen
                                : RhythmPalette.onMint,
                          )
                        : null,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      subtask.title,
                      style: TextStyle(
                        fontSize: 14,
                        color: subtask.isCompleted ? p.textMuted : p.onCanvas,
                        decoration: subtask.isCompleted
                            ? TextDecoration.lineThrough
                            : null,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        InkWell(
          borderRadius: p.borderRadius(999),
          onTap: () => notifier.deleteSubtask(
            noteId: parentTask.id,
            subtaskId: subtask.id,
          ),
          child: Padding(
            padding: const EdgeInsets.all(3),
            child: Icon(
              Icons.close_rounded,
              size: 15,
              color: p.textMuted.withValues(alpha: 0.65),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFreeformNoteCard(
    BuildContext context, {
    required RhythmPalette p,
    required NotesState state,
    required NoteModel note,
    required int index,
    required NotesNotifier notifier,
  }) {
    final category = state.categoryById(note.categoryId);
    final (catBg, catFg, catBorder) = category != null
        ? _categoryColors(category, p, forFilterChip: false)
        : (
            p.isAnime ? RhythmPalette.evaOrangeTint : p.peachTint,
            p.isAnime ? RhythmPalette.onEvaOrangeTint : p.onPeachTint,
            RhythmPalette.evaOrange,
          );

    // Alternating / category-matched left 4px accent bar in Evangelion HUD
    final evaLeftBarColor = category != null
        ? catBorder
        : (index.isEven ? RhythmPalette.evaOrange : RhythmPalette.evaGreen);

    return Dismissible(
      key: ValueKey('freeform_note_${note.id}'),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color: p.coralTint,
          borderRadius: p.borderRadius(16),
          border: p.isAnime ? Border.all(color: RhythmPalette.evaRed) : null,
        ),
        child: Icon(
          Icons.delete_outline_rounded,
          color: p.onCoralTint,
        ),
      ),
      onDismissed: (_) => notifier.deleteNote(note.id),
      child: RhythmCard(
        palette: p,
        borderRadius: 16,
        evaBorderColor: note.isPinnedToPopup
            ? RhythmPalette.evaGreen
            : RhythmPalette.evaLine,
        evaLeftAccent: p.isAnime ? evaLeftBarColor : null,
        padding: EdgeInsets.all(p.isAnime ? 14 : 16),
        onTap: () => _showEntryEditorSheet(
          context,
          p,
          categories: state.categories,
          initialCategoryId: note.categoryId,
          initialEntryType: NoteEntryType.note,
          editingNote: note,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    note.title,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: p.onCanvas,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                InkWell(
                  borderRadius: p.borderRadius(999),
                  onTap: () => notifier.toggleNotePinned(note),
                  child: Padding(
                    padding: const EdgeInsets.all(2),
                    child: Icon(
                      note.isPinnedToPopup
                          ? Icons.push_pin_rounded
                          : Icons.push_pin_outlined,
                      size: 18,
                      color: note.isPinnedToPopup
                          ? (p.isAnime
                              ? RhythmPalette.evaGreen
                              : RhythmPalette.peach)
                          : p.textMuted,
                    ),
                  ),
                ),
              ],
            ),
            if (note.content.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                note.content,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.5,
                  height: 1.38,
                  color: p.textMuted,
                ),
              ),
            ],
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                if (category != null)
                  Flexible(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: catBg,
                        borderRadius: p.borderRadius(999),
                        border: p.isAnime
                            ? Border.all(
                                color: catBorder.withValues(alpha: 0.6),
                              )
                            : null,
                      ),
                      child: Text(
                        category.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: catFg,
                        ),
                      ),
                    ),
                  )
                else
                  const SizedBox.shrink(),
                const SizedBox(width: 8),
                Text(
                  note.formattedTimestamp,
                  style: TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 12,
                    color: p.textMuted,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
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

  (Color, Color, Color) _categoryColors(
    CategoryModel cat,
    RhythmPalette p, {
    required bool forFilterChip,
  }) {
    final lower = cat.name.toLowerCase();
    final isMint = lower.contains('belanja') ||
        cat.colorHex.contains('34D399') ||
        cat.colorHex.contains('5A9987');
    final isIdea = lower.contains('ide') ||
        cat.colorHex.contains('FB923C') ||
        cat.colorHex.contains('FBBF24') ||
        cat.colorHex.contains('C49668');
    final isCoral = lower.contains('penting') ||
        cat.colorHex.contains('F87171') ||
        cat.colorHex.contains('C27078');

    if (p.isAnime) {
      if (isMint) {
        return (
          RhythmPalette.evaGreenTint,
          RhythmPalette.onEvaGreenTint,
          RhythmPalette.evaGreen,
        );
      }
      if (isCoral) {
        return (
          RhythmPalette.evaRedTint,
          RhythmPalette.onEvaRedTint,
          RhythmPalette.evaRed,
        );
      }
      if (isIdea && forFilterChip) {
        return (
          RhythmPalette.evaInset,
          RhythmPalette.evaMuted,
          RhythmPalette.evaLine,
        );
      }
      return (
        RhythmPalette.evaOrangeTint,
        RhythmPalette.onEvaOrangeTint,
        RhythmPalette.evaOrange,
      );
    }

    if (isMint) {
      return (p.mintTint, p.onMintTint, RhythmPalette.mint);
    }
    if (isIdea) {
      return (p.peachTint, p.onPeachTint, RhythmPalette.peach);
    }
    if (isCoral) {
      return (p.coralTint, p.onCoralTint, RhythmPalette.coral);
    }
    return (p.skyTint, p.onSkyTint, RhythmPalette.sky);
  }

  Future<void> _showManageCategoriesSheet(
    BuildContext context,
    RhythmPalette p,
  ) async {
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
                        color:
                            p.isAnime ? RhythmPalette.evaLine : p.borderSubtle,
                        borderRadius: p.borderRadius(999),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        p.isAnime
                            ? '|| MANAGE CATEGORIES ||'
                            : 'Manage Categories',
                        style: TextStyle(
                          fontFamily: p.isAnime ? 'monospace' : null,
                          fontSize: p.isAnime ? 15 : 18,
                          fontWeight: FontWeight.w700,
                          color:
                              p.isAnime ? RhythmPalette.evaOrange : p.onCanvas,
                        ),
                      ),
                      InkWell(
                        borderRadius: p.borderRadius(999),
                        onTap: () => _showAddCategoryDialog(context, p),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: p.isAnime
                                ? RhythmPalette.evaOrange
                                : RhythmPalette.periwinkle,
                            borderRadius: p.borderRadius(999),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.add_rounded,
                                size: 15,
                                color: p.isAnime
                                    ? RhythmPalette.onEvaOrange
                                    : RhythmPalette.onPeriwinkle,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'New',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: p.isAnime
                                      ? RhythmPalette.onEvaOrange
                                      : RhythmPalette.onPeriwinkle,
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
                              (n) =>
                                  n.categoryId == cat.id &&
                                  n.isTask &&
                                  !n.isCompleted,
                            )
                            .length;
                        final notesCount = notes
                            .where((n) => n.categoryId == cat.id && n.isNote)
                            .length;

                        return Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: p.surfaceInset,
                            borderRadius: p.borderRadius(16),
                            border: p.isAnime
                                ? Border.all(color: RhythmPalette.evaLine)
                                : null,
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 14,
                                height: 14,
                                decoration: BoxDecoration(
                                  color: cat.color,
                                  shape: p.isAnime
                                      ? BoxShape.rectangle
                                      : BoxShape.circle,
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
                                      '$activeTasksCount active task${activeTasksCount == 1 ? '' : 's'} • $notesCount note${notesCount == 1 ? '' : 's'}',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: p.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              InkWell(
                                borderRadius: p.borderRadius(999),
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
                                    borderRadius: p.borderRadius(999),
                                    border: p.isAnime
                                        ? Border.all(
                                            color: RhythmPalette.evaLine,
                                          )
                                        : null,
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
                                borderRadius: p.borderRadius(999),
                                onTap: categories.length <= 1
                                    ? null
                                    : () => _confirmDeleteCategory(
                                          context,
                                          cat,
                                          activeTasksCount + notesCount,
                                        ),
                                child: Container(
                                  width: 34,
                                  height: 34,
                                  decoration: BoxDecoration(
                                    color: categories.length <= 1
                                        ? p.surfaceContainer
                                        : p.coralTint,
                                    borderRadius: p.borderRadius(999),
                                    border: p.isAnime
                                        ? Border.all(
                                            color: categories.length <= 1
                                                ? RhythmPalette.evaLine
                                                : RhythmPalette.evaRed,
                                          )
                                        : null,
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
                      'Deleting a category will also remove tasks & notes inside it.',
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
    int itemsCount,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: Text('Delete "${cat.name}"?'),
        content: Text(
          itemsCount > 0
              ? 'This will permanently delete this category and its $itemsCount item(s).'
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

  Future<void> _showEntryEditorSheet(
    BuildContext context,
    RhythmPalette p, {
    required List<CategoryModel> categories,
    required int initialCategoryId,
    required NoteEntryType initialEntryType,
    NoteModel? editingNote,
  }) async {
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
      builder: (_) => _EntryEditorSheet(
        palette: p,
        categories: categories,
        initialCategoryId: initialCategoryId,
        initialEntryType: editingNote?.entryType ?? initialEntryType,
        editingNote: editingNote,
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
              hintText: 'e.g. Tugas, Belanja, Ide Proyek',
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
                    shape: p.isAnime ? BoxShape.rectangle : BoxShape.circle,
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

class _EntryEditorSheet extends ConsumerStatefulWidget {
  const _EntryEditorSheet({
    required this.palette,
    required this.categories,
    required this.initialCategoryId,
    required this.initialEntryType,
    this.editingNote,
  });

  final RhythmPalette palette;
  final List<CategoryModel> categories;
  final int initialCategoryId;
  final NoteEntryType initialEntryType;
  final NoteModel? editingNote;

  @override
  ConsumerState<_EntryEditorSheet> createState() => _EntryEditorSheetState();
}

class _EntryEditorSheetState extends ConsumerState<_EntryEditorSheet> {
  late final TextEditingController _titleController;
  late final TextEditingController _contentController;
  late final TextEditingController _newSubtaskController;
  late NoteEntryType _entryType;
  late int _selectedCategoryId;
  late bool _isPinned;
  DateTime? _selectedDeadline;
  int? _reminderOffsetMinutes;
  final List<String> _draftSubtasks = <String>[];
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _entryType = widget.initialEntryType;
    _titleController =
        TextEditingController(text: widget.editingNote?.title ?? '');
    _contentController =
        TextEditingController(text: widget.editingNote?.content ?? '');
    _newSubtaskController = TextEditingController();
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
    _newSubtaskController.dispose();
    super.dispose();
  }

  Future<void> _addSubtaskInSheet(NoteModel? liveTask) async {
    final text = _newSubtaskController.text.trim();
    if (text.isEmpty) return;
    _newSubtaskController.clear();
    if (liveTask != null) {
      await ref
          .read(notesProvider.notifier)
          .addSubtask(noteId: liveTask.id, title: text);
    } else {
      setState(() {
        _draftSubtasks.add(text);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final isTaskMode = _entryType == NoteEntryType.task;
    final notifier = ref.read(notesProvider.notifier);

    // Pantau subtask secara live saat mengedit task yang sudah ada
    NoteModel? liveEditingNote = widget.editingNote;
    if (widget.editingNote != null) {
      final liveList = ref.watch(notesProvider).value?.notes;
      if (liveList != null) {
        for (final n in liveList) {
          if (n.id == widget.editingNote!.id) {
            liveEditingNote = n;
            break;
          }
        }
      }
    }

    final activeAccent = isTaskMode
        ? (p.isAnime ? RhythmPalette.evaOrange : RhythmPalette.periwinkle)
        : (p.isAnime ? RhythmPalette.evaGreen : RhythmPalette.peach);
    final onActiveAccent = isTaskMode
        ? (p.isAnime ? RhythmPalette.onEvaOrange : RhythmPalette.onPeriwinkle)
        : (p.isAnime ? RhythmPalette.onEvaGreen : RhythmPalette.onPeach);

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

            // Header Title + Delete Action
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  widget.editingNote == null
                      ? (isTaskMode ? 'New Task' : 'New Note')
                      : (isTaskMode ? 'Edit Task' : 'Edit Note'),
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: p.onCanvas,
                  ),
                ),
                if (widget.editingNote != null)
                  IconButton(
                    onPressed: _isSaving
                        ? null
                        : () async {
                            setState(() => _isSaving = true);
                            FocusScope.of(context).unfocus();
                            await notifier.deleteNote(widget.editingNote!.id);
                            if (context.mounted) {
                              Navigator.of(context).pop();
                            }
                          },
                    icon: Icon(
                      Icons.delete_outline_rounded,
                      color: p.isAnime
                          ? RhythmPalette.evaRed
                          : RhythmPalette.coral,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),

            // Separated Mode Switcher: [ Task (Checklist + Subtasks) | Note (Field Data) ]
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: p.surfaceInset,
                borderRadius: p.borderRadius(14),
                border: p.isAnime
                    ? Border.all(color: RhythmPalette.evaLine)
                    : null,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: p.isAnime
                        ? EvaParallelogramBox(
                            skew: 6.5,
                            fillColor:
                                isTaskMode ? activeAccent : RhythmPalette.evaCard,
                            borderColor: isTaskMode
                                ? RhythmPalette.onEvaOrangeTint
                                : RhythmPalette.evaLine,
                            borderWidth: 1.3,
                            glow: isTaskMode,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 9,
                            ),
                            onTap: () =>
                                setState(() => _entryType = NoteEntryType.task),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.check_box_rounded,
                                  size: 14,
                                  color: isTaskMode
                                      ? onActiveAccent
                                      : p.textMuted,
                                ),
                                const SizedBox(width: 4),
                                Flexible(
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      'TASK // DIRECTIVE',
                                      maxLines: 1,
                                      style: TextStyle(
                                        fontFamily: 'monospace',
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: isTaskMode
                                            ? onActiveAccent
                                            : p.textMuted,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          )
                        : InkWell(
                            borderRadius: p.borderRadius(10),
                            onTap: () =>
                                setState(() => _entryType = NoteEntryType.task),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 9,
                              ),
                              decoration: BoxDecoration(
                                color: isTaskMode
                                    ? activeAccent
                                    : Colors.transparent,
                                borderRadius: p.borderRadius(10),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.check_box_rounded,
                                    size: 15,
                                    color: isTaskMode
                                        ? onActiveAccent
                                        : p.textMuted,
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    'Task',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      color: isTaskMode
                                          ? onActiveAccent
                                          : p.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: p.isAnime
                        ? EvaParallelogramBox(
                            skew: 6.5,
                            fillColor: !isTaskMode
                                ? activeAccent
                                : RhythmPalette.evaCard,
                            borderColor: !isTaskMode
                                ? RhythmPalette.onEvaGreenTint
                                : RhythmPalette.evaLine,
                            tipAccentColor:
                                !isTaskMode ? RhythmPalette.evaOrange : null,
                            borderWidth: 1.3,
                            glow: !isTaskMode,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 9,
                            ),
                            onTap: () =>
                                setState(() => _entryType = NoteEntryType.note),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.sticky_note_2_rounded,
                                  size: 14,
                                  color: !isTaskMode
                                      ? onActiveAccent
                                      : p.textMuted,
                                ),
                                const SizedBox(width: 4),
                                Flexible(
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      'NOTE // FIELD DATA',
                                      maxLines: 1,
                                      style: TextStyle(
                                        fontFamily: 'monospace',
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: !isTaskMode
                                            ? onActiveAccent
                                            : p.textMuted,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          )
                        : InkWell(
                            borderRadius: p.borderRadius(10),
                            onTap: () =>
                                setState(() => _entryType = NoteEntryType.note),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 9,
                              ),
                              decoration: BoxDecoration(
                                color: !isTaskMode
                                    ? activeAccent
                                    : Colors.transparent,
                                borderRadius: p.borderRadius(10),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.sticky_note_2_rounded,
                                    size: 15,
                                    color: !isTaskMode
                                        ? onActiveAccent
                                        : p.textMuted,
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    'Note',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      color: !isTaskMode
                                          ? onActiveAccent
                                          : p.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Title Input
            TextField(
              controller: _titleController,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                hintText: isTaskMode
                    ? 'Task title (e.g. Finish Flutter MethodChannel)'
                    : 'Note title (e.g. Offline Pomodoro widget idea)',
              ),
            ),
            const SizedBox(height: 10),

            // Content Input (Compact details for Task vs Multi-line freeform body for Note)
            TextField(
              controller: _contentController,
              minLines: isTaskMode ? 1 : 4,
              maxLines: isTaskMode ? 2 : 8,
              decoration: InputDecoration(
                hintText: isTaskMode
                    ? 'Task details (optional)'
                    : 'Write your note, project idea, or summary...',
              ),
            ),
            const SizedBox(height: 14),

            // Subtasks Editor (Only when in Task Mode)
            if (isTaskMode) ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    p.isAnime ? 'SUBTASKS // STEPS' : 'Subtasks',
                    style: TextStyle(
                      fontFamily: p.isAnime ? 'monospace' : null,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: p.isAnime ? RhythmPalette.evaOrange : p.textMuted,
                    ),
                  ),
                  Text(
                    liveEditingNote != null
                        ? '${liveEditingNote.completedSubtasksCount}/${liveEditingNote.subtasks.length}'
                        : '${_draftSubtasks.length} added',
                    style: TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 11.5,
                      color: p.textMuted,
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
                  borderRadius: p.borderRadius(14),
                  border: p.isAnime
                      ? Border.all(color: RhythmPalette.evaLine)
                      : null,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (liveEditingNote != null)
                      for (final sub in liveEditingNote.subtasks)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Row(
                            children: [
                              InkWell(
                                onTap: () => notifier.toggleSubtaskCompleted(
                                  parentTask: liveEditingNote!,
                                  subtask: sub,
                                ),
                                child: Container(
                                  width: 18,
                                  height: 18,
                                  decoration: BoxDecoration(
                                    color: sub.isCompleted
                                        ? (p.isAnime
                                            ? RhythmPalette.evaGreen
                                            : RhythmPalette.mint)
                                        : Colors.transparent,
                                    borderRadius: p.borderRadius(5),
                                    border: sub.isCompleted
                                        ? null
                                        : Border.all(
                                            color: p.isAnime
                                                ? RhythmPalette.evaLine
                                                : p.borderSubtle,
                                            width: 1.6,
                                          ),
                                  ),
                                  child: sub.isCompleted
                                      ? Icon(
                                          Icons.check_rounded,
                                          size: 13,
                                          color: p.isAnime
                                              ? RhythmPalette.onEvaGreen
                                              : RhythmPalette.onMint,
                                        )
                                      : null,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  sub.title,
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    color: sub.isCompleted
                                        ? p.textMuted
                                        : p.onCanvas,
                                    decoration: sub.isCompleted
                                        ? TextDecoration.lineThrough
                                        : null,
                                  ),
                                ),
                              ),
                              InkWell(
                                onTap: () => notifier.deleteSubtask(
                                  noteId: liveEditingNote!.id,
                                  subtaskId: sub.id,
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.all(4),
                                  child: Icon(
                                    Icons.close_rounded,
                                    size: 16,
                                    color: p.textMuted,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        )
                    else
                      for (int i = 0; i < _draftSubtasks.length; i++)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Row(
                            children: [
                              Container(
                                width: 16,
                                height: 16,
                                decoration: BoxDecoration(
                                  borderRadius: p.borderRadius(4),
                                  border: Border.all(
                                    color: p.isAnime
                                        ? RhythmPalette.evaOrange
                                        : p.borderSubtle,
                                    width: 1.5,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  _draftSubtasks[i],
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    color: p.onCanvas,
                                  ),
                                ),
                              ),
                              InkWell(
                                onTap: () => setState(
                                  () => _draftSubtasks.removeAt(i),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.all(4),
                                  child: Icon(
                                    Icons.close_rounded,
                                    size: 16,
                                    color: p.textMuted,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                    Row(
                      children: [
                        Expanded(
                          child: SizedBox(
                            height: 36,
                            child: TextField(
                              controller: _newSubtaskController,
                              textInputAction: TextInputAction.done,
                              onSubmitted: (_) =>
                                  _addSubtaskInSheet(liveEditingNote),
                              style: TextStyle(
                                fontSize: 13.5,
                                color: p.onCanvas,
                              ),
                              decoration: InputDecoration(
                                hintText: 'Add a subtask step...',
                                hintStyle: TextStyle(
                                  fontSize: 13,
                                  color: p.textMuted,
                                ),
                                isDense: true,
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 8,
                                ),
                                filled: true,
                                fillColor: p.surfaceContainer,
                                border: OutlineInputBorder(
                                  borderRadius: p.borderRadius(8),
                                  borderSide: BorderSide(
                                    color: p.isAnime
                                        ? RhythmPalette.evaLine
                                        : p.borderSubtle,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        InkWell(
                          borderRadius: p.borderRadius(8),
                          onTap: () => _addSubtaskInSheet(liveEditingNote),
                          child: Container(
                            height: 36,
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            decoration: BoxDecoration(
                              color: p.isAnime
                                  ? RhythmPalette.evaOrangeTint
                                  : p.periwinkleTint,
                              borderRadius: p.borderRadius(8),
                              border: p.isAnime
                                  ? Border.all(color: RhythmPalette.evaOrange)
                                  : null,
                            ),
                            alignment: Alignment.center,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.add_rounded,
                                  size: 15,
                                  color: p.isAnime
                                      ? RhythmPalette.onEvaOrangeTint
                                      : p.onPeriwinkleTint,
                                ),
                                const SizedBox(width: 3),
                                Text(
                                  'Add',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: p.isAnime
                                        ? RhythmPalette.onEvaOrangeTint
                                        : p.onPeriwinkleTint,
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
              const SizedBox(height: 14),
            ],

            // Category Selector
            Text(
              p.isAnime ? 'CATEGORY' : 'Category',
              style: TextStyle(
                fontFamily: p.isAnime ? 'monospace' : null,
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
                  borderRadius: p.borderRadius(999),
                  onTap: () => setState(() => _selectedCategoryId = cat.id),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected ? activeAccent : p.surfaceInset,
                      borderRadius: p.borderRadius(999),
                      border: p.isAnime
                          ? Border.all(
                              color: isSelected
                                  ? activeAccent
                                  : RhythmPalette.evaLine,
                            )
                          : null,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: isSelected ? onActiveAccent : cat.color,
                            shape: p.isAnime
                                ? BoxShape.rectangle
                                : BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          cat.name,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: isSelected ? onActiveAccent : p.onCanvas,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 14),

            // Deadline & Reminder (Task Mode only)
            if (isTaskMode) ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    p.isAnime ? 'DEADLINE & REMINDER' : 'Deadline & Reminder',
                    style: TextStyle(
                      fontFamily: p.isAnime ? 'monospace' : null,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: p.textMuted,
                    ),
                  ),
                  if (_selectedDeadline != null)
                    InkWell(
                      borderRadius: p.borderRadius(999),
                      onTap: () => setState(() {
                        _selectedDeadline = null;
                        _reminderOffsetMinutes = null;
                      }),
                      child: const Padding(
                        padding:
                            EdgeInsets.symmetric(horizontal: 6, vertical: 2),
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
                  borderRadius: p.borderRadius(16),
                  border: p.isAnime
                      ? Border.all(color: RhythmPalette.evaLine)
                      : null,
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
                            final tmr =
                                DateTime.now().add(const Duration(days: 1));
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
                              borderRadius: p.borderRadius(999),
                              onTap: () => setState(
                                () => _reminderOffsetMinutes = opt.$1,
                              ),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: _reminderOffsetMinutes == opt.$1
                                      ? (p.isAnime
                                          ? RhythmPalette.evaOrangeTint
                                          : p.periwinkleTint)
                                      : p.surfaceContainer,
                                  borderRadius: p.borderRadius(999),
                                  border: Border.all(
                                    color: _reminderOffsetMinutes == opt.$1
                                        ? (p.isAnime
                                            ? RhythmPalette.evaOrange
                                            : RhythmPalette.periwinkle)
                                        : (p.isAnime
                                            ? RhythmPalette.evaLine
                                            : Colors.transparent),
                                    width: 1.2,
                                  ),
                                ),
                                child: Text(
                                  opt.$2,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: _reminderOffsetMinutes == opt.$1
                                        ? (p.isAnime
                                            ? RhythmPalette.onEvaOrangeTint
                                            : p.onPeriwinkleTint)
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
              const SizedBox(height: 12),
            ],

            // Pin Toggle Row
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isTaskMode
                            ? 'Pin to Blocker Pop-up'
                            : 'Pin Note to Top',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: p.onCanvas,
                        ),
                      ),
                      Text(
                        isTaskMode
                            ? 'Shows on Dashboard & social media blocker overlay'
                            : 'Keeps this note pinned at the top of Notes',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: p.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                EvaAdaptiveSwitch(
                  value: _isPinned,
                  palette: p,
                  activeEvaColor: activeAccent,
                  onChanged: (val) => setState(() => _isPinned = val),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Save Button
            SizedBox(
              width: double.infinity,
              child: p.isAnime
                  ? EvaChamferButton(
                      label: widget.editingNote == null
                          ? (isTaskMode ? 'SAVE TASK' : 'SAVE NOTE')
                          : (isTaskMode ? 'UPDATE TASK' : 'UPDATE NOTE'),
                      fillColor: activeAccent,
                      textColor: onActiveAccent,
                      borderColor: isTaskMode
                          ? RhythmPalette.onEvaOrangeTint
                          : RhythmPalette.onEvaGreenTint,
                      expanded: true,
                      onTap: _isSaving ? null : () => _handleSave(notifier),
                    )
                  : FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: activeAccent,
                        foregroundColor: onActiveAccent,
                      ),
                      onPressed:
                          _isSaving ? null : () => _handleSave(notifier),
                      child: Text(
                        widget.editingNote == null
                            ? (isTaskMode ? 'Save Task' : 'Save Note')
                            : (isTaskMode ? 'Update Task' : 'Update Note'),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _handleSave(NotesNotifier notifier) async {
    final title = _titleController.text.trim();
    if (title.isEmpty) return;

    // Jika user mengetik teks subtask di kolom input namun belum menekan "Add", ikut simpan otomatis
    final pendingSub = _newSubtaskController.text.trim();
    final isTaskMode = _entryType == NoteEntryType.task;

    setState(() => _isSaving = true);
    FocusScope.of(context).unfocus();

    if (widget.editingNote == null) {
      final subtasksToCreate = <String>[
        ..._draftSubtasks,
        if (isTaskMode && pendingSub.isNotEmpty) pendingSub,
      ];
      await notifier.addNote(
        categoryId: _selectedCategoryId,
        entryType: _entryType,
        title: title,
        content: _contentController.text,
        isPinnedToPopup: _isPinned,
        dueAt: isTaskMode ? _selectedDeadline?.millisecondsSinceEpoch : null,
        reminderOffsetMinutes: (isTaskMode && _selectedDeadline != null)
            ? _reminderOffsetMinutes
            : null,
        initialSubtasks: subtasksToCreate,
      );
    } else {
      if (isTaskMode && pendingSub.isNotEmpty) {
        await notifier.addSubtask(
          noteId: widget.editingNote!.id,
          title: pendingSub,
        );
      }
      await notifier.updateNote(
        id: widget.editingNote!.id,
        categoryId: _selectedCategoryId,
        entryType: _entryType,
        title: title,
        content: _contentController.text,
        isPinnedToPopup: _isPinned,
        dueAt: isTaskMode ? _selectedDeadline?.millisecondsSinceEpoch : null,
        reminderOffsetMinutes: (isTaskMode && _selectedDeadline != null)
            ? _reminderOffsetMinutes
            : null,
      );
    }

    if (mounted) {
      Navigator.of(context).pop();
    }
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
    final Color evaBorder;
    final IconData icon;

    if (isCompleted) {
      bg = palette.surfaceInset;
      fg = palette.textMuted;
      evaBorder = RhythmPalette.evaLine;
      icon = Icons.event_available_rounded;
    } else if (isOverdue) {
      bg = palette.coralTint;
      fg = palette.onCoralTint;
      evaBorder = RhythmPalette.evaRed;
      icon = Icons.warning_amber_rounded;
    } else if (isDueToday) {
      bg = palette.peachTint;
      fg = palette.onPeachTint;
      evaBorder = RhythmPalette.evaOrange;
      icon = Icons.schedule_rounded;
    } else {
      bg = palette.periwinkleTint;
      fg = palette.onPeriwinkleTint;
      evaBorder = RhythmPalette.evaOrange;
      icon = Icons.event_rounded;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: palette.borderRadius(999),
        border: palette.isAnime ? Border.all(color: evaBorder) : null,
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
      borderRadius: palette.borderRadius(999),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: highlighted ? palette.peachTint : palette.surfaceContainer,
          borderRadius: palette.borderRadius(999),
          border: palette.isAnime
              ? Border.all(
                  color: highlighted
                      ? RhythmPalette.evaOrange
                      : RhythmPalette.evaLine,
                )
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
    required this.evaBorder,
    required this.palette,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final Color tintBg;
  final Color tintFg;
  final Color evaBorder;
  final RhythmPalette palette;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isEva = palette.isAnime;
    final bg = isSelected
        ? (isEva ? RhythmPalette.evaOrange : RhythmPalette.periwinkle)
        : tintBg;
    final fg = isSelected
        ? (isEva ? RhythmPalette.onEvaOrange : RhythmPalette.onPeriwinkle)
        : tintFg;

    if (isEva) {
      return Padding(
        padding: const EdgeInsets.only(right: 6),
        child: EvaParallelogramBox(
          skew: 6.5,
          fillColor: bg,
          borderColor:
              isSelected ? RhythmPalette.onEvaOrangeTint : evaBorder,
          tipAccentColor: !isSelected && evaBorder == RhythmPalette.evaGreen
              ? RhythmPalette.evaOrange
              : null,
          borderWidth: 1.3,
          glow: isSelected,
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 4),
          onTap: onTap,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: fg,
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(999),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: fg,
            ),
          ),
        ),
      ),
    );
  }
}
