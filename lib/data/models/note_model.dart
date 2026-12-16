enum NoteEntryType {
  task,
  note;

  String get dbValue => this == NoteEntryType.note ? 'note' : 'task';

  static NoteEntryType fromDb(String? raw) {
    return raw == 'note' ? NoteEntryType.note : NoteEntryType.task;
  }
}

class SubtaskModel {
  const SubtaskModel({
    required this.id,
    required this.noteId,
    required this.title,
    required this.isCompleted,
    this.sortOrder = 0,
    required this.createdAt,
  });

  final int id;
  final int noteId;
  final String title;
  final bool isCompleted;
  final int sortOrder;
  final int createdAt;

  factory SubtaskModel.fromMap(Map<String, Object?> map) {
    return SubtaskModel(
      id: map['id'] as int,
      noteId: map['note_id'] as int,
      title: (map['title'] as String?) ?? '',
      isCompleted: ((map['is_completed'] as int?) ?? 0) == 1,
      sortOrder: (map['sort_order'] as int?) ?? 0,
      createdAt: (map['created_at'] as int?) ?? 0,
    );
  }

  SubtaskModel copyWith({
    int? id,
    int? noteId,
    String? title,
    bool? isCompleted,
    int? sortOrder,
    int? createdAt,
  }) {
    return SubtaskModel(
      id: id ?? this.id,
      noteId: noteId ?? this.noteId,
      title: title ?? this.title,
      isCompleted: isCompleted ?? this.isCompleted,
      sortOrder: sortOrder ?? this.sortOrder,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

class NoteModel {
  const NoteModel({
    required this.id,
    required this.categoryId,
    this.entryType = NoteEntryType.task,
    required this.title,
    required this.content,
    required this.isCompleted,
    required this.isPinnedToPopup,
    this.dueAt,
    this.reminderOffsetMinutes,
    this.completedAt,
    required this.createdAt,
    this.subtasks = const [],
  });

  static const Duration completedRetentionDuration = Duration(days: 3);

  final int id;
  final int categoryId;
  final NoteEntryType entryType;
  final String title;
  final String content;
  final bool isCompleted;
  final bool isPinnedToPopup;
  final int? dueAt;
  final int? reminderOffsetMinutes;
  final int? completedAt;
  final int createdAt;
  final List<SubtaskModel> subtasks;

  bool get isTask => entryType == NoteEntryType.task;
  bool get isNote => entryType == NoteEntryType.note;

  int get completedSubtasksCount =>
      subtasks.where((s) => s.isCompleted).length;

  bool get hasPartialSubtasks =>
      !isCompleted &&
      subtasks.isNotEmpty &&
      completedSubtasksCount > 0 &&
      completedSubtasksCount < subtasks.length;

  static const List<String> _shortMonths = [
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

  DateTime? get dueDateTime =>
      dueAt != null ? DateTime.fromMillisecondsSinceEpoch(dueAt!) : null;

  DateTime? get completedDateTime => completedAt != null
      ? DateTime.fromMillisecondsSinceEpoch(completedAt!)
      : null;

  DateTime get createdDateTime =>
      DateTime.fromMillisecondsSinceEpoch(createdAt);

  String get formattedTimestamp {
    if (createdAt <= 0) return '';
    final dt = createdDateTime;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(dt.year, dt.month, dt.day);
    final diff = today.difference(target).inDays;
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    if (diff == 0) {
      return 'Today, $hh:$mm';
    }
    if (diff == 1) {
      return 'Yesterday, $hh:$mm';
    }
    final monthStr = _shortMonths[dt.month - 1];
    if (dt.year == now.year) {
      return '$monthStr ${dt.day}';
    }
    return '$monthStr ${dt.day}, ${dt.year}';
  }

  DateTime? get expiresAt =>
      completedDateTime?.add(completedRetentionDuration);

  Duration? get remainingBeforeExpiry {
    if (!isTask || !isCompleted) return null;
    final exp = expiresAt;
    if (exp == null) return null;
    final diff = exp.difference(DateTime.now());
    return diff.isNegative ? Duration.zero : diff;
  }

  String? get expiryLabel {
    final rem = remainingBeforeExpiry;
    if (rem == null) return null;
    if (rem.inDays >= 1) {
      final days = rem.inHours > rem.inDays * 24 ? rem.inDays + 1 : rem.inDays;
      return 'Expires in ${days.clamp(1, 3)}d';
    }
    if (rem.inHours >= 1) {
      return 'Expires in ${rem.inHours}h';
    }
    if (rem.inMinutes >= 1) {
      return 'Expires in ${rem.inMinutes}m';
    }
    return 'Expiring soon';
  }

  bool get isOverdue {
    final dt = dueDateTime;
    if (!isTask || isCompleted || dt == null) return false;
    return dt.isBefore(DateTime.now());
  }

  bool get isDueToday {
    final dt = dueDateTime;
    if (dt == null) return false;
    final now = DateTime.now();
    return dt.year == now.year && dt.month == now.month && dt.day == now.day;
  }

  String? get formattedDue =>
      isTask ? formatDeadline(dueDateTime, isCompleted: isCompleted) : null;

  String? get reminderLabel =>
      isTask ? formatReminderOffset(reminderOffsetMinutes) : null;

  static String? formatReminderOffset(int? offsetMinutes) {
    if (offsetMinutes == null) return null;
    return switch (offsetMinutes) {
      0 => 'At time',
      15 => '15m before',
      60 => '1h before',
      1440 => '1 day before',
      _ => '${offsetMinutes}m before',
    };
  }

  static String? formatDeadline(DateTime? dt, {bool isCompleted = false}) {
    if (dt == null) return null;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final targetDay = DateTime(dt.year, dt.month, dt.day);
    final diffDays = targetDay.difference(today).inDays;

    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    final timeStr = '$hh:$mm';

    final dayLabel = switch (diffDays) {
      0 => 'Today',
      1 => 'Tomorrow',
      -1 => 'Yesterday',
      _ => '${dt.day} ${_shortMonths[dt.month - 1]}',
    };

    final overdue = !isCompleted && dt.isBefore(now);
    return overdue ? 'Overdue • $dayLabel, $timeStr' : '$dayLabel, $timeStr';
  }

  factory NoteModel.fromMap(
    Map<String, Object?> map, {
    List<SubtaskModel> subtasks = const [],
  }) {
    return NoteModel(
      id: map['id'] as int,
      categoryId: map['category_id'] as int,
      entryType: NoteEntryType.fromDb(map['entry_type'] as String?),
      title: (map['title'] as String?) ?? '',
      content: (map['content'] as String?) ?? '',
      isCompleted: ((map['is_completed'] as int?) ?? 0) == 1,
      isPinnedToPopup: ((map['is_pinned_to_popup'] as int?) ?? 0) == 1,
      dueAt: map['due_at'] as int?,
      reminderOffsetMinutes: map['reminder_offset_minutes'] as int?,
      completedAt: map['completed_at'] as int?,
      createdAt: (map['created_at'] as int?) ?? 0,
      subtasks: subtasks,
    );
  }

  NoteModel copyWith({
    int? id,
    int? categoryId,
    NoteEntryType? entryType,
    String? title,
    String? content,
    bool? isCompleted,
    bool? isPinnedToPopup,
    int? dueAt,
    bool clearDueAt = false,
    int? reminderOffsetMinutes,
    bool clearReminder = false,
    int? completedAt,
    bool clearCompletedAt = false,
    int? createdAt,
    List<SubtaskModel>? subtasks,
  }) {
    return NoteModel(
      id: id ?? this.id,
      categoryId: categoryId ?? this.categoryId,
      entryType: entryType ?? this.entryType,
      title: title ?? this.title,
      content: content ?? this.content,
      isCompleted: isCompleted ?? this.isCompleted,
      isPinnedToPopup: isPinnedToPopup ?? this.isPinnedToPopup,
      dueAt: clearDueAt ? null : (dueAt ?? this.dueAt),
      reminderOffsetMinutes: clearReminder
          ? null
          : (reminderOffsetMinutes ?? this.reminderOffsetMinutes),
      completedAt:
          clearCompletedAt ? null : (completedAt ?? this.completedAt),
      createdAt: createdAt ?? this.createdAt,
      subtasks: subtasks ?? this.subtasks,
    );
  }
}
