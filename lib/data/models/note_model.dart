class NoteModel {
  const NoteModel({
    required this.id,
    required this.categoryId,
    required this.title,
    required this.content,
    required this.isCompleted,
    required this.isPinnedToPopup,
    this.dueAt,
    required this.createdAt,
  });

  final int id;
  final int categoryId;
  final String title;
  final String content;
  final bool isCompleted;
  final bool isPinnedToPopup;
  final int? dueAt;
  final int createdAt;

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

  bool get isOverdue {
    final dt = dueDateTime;
    if (isCompleted || dt == null) return false;
    return dt.isBefore(DateTime.now());
  }

  bool get isDueToday {
    final dt = dueDateTime;
    if (dt == null) return false;
    final now = DateTime.now();
    return dt.year == now.year && dt.month == now.month && dt.day == now.day;
  }

  String? get formattedDue => formatDeadline(dueDateTime, isCompleted: isCompleted);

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

  factory NoteModel.fromMap(Map<String, Object?> map) {
    return NoteModel(
      id: map['id'] as int,
      categoryId: map['category_id'] as int,
      title: (map['title'] as String?) ?? '',
      content: (map['content'] as String?) ?? '',
      isCompleted: ((map['is_completed'] as int?) ?? 0) == 1,
      isPinnedToPopup: ((map['is_pinned_to_popup'] as int?) ?? 0) == 1,
      dueAt: map['due_at'] as int?,
      createdAt: (map['created_at'] as int?) ?? 0,
    );
  }

  NoteModel copyWith({
    int? id,
    int? categoryId,
    String? title,
    String? content,
    bool? isCompleted,
    bool? isPinnedToPopup,
    int? dueAt,
    bool clearDueAt = false,
    int? createdAt,
  }) {
    return NoteModel(
      id: id ?? this.id,
      categoryId: categoryId ?? this.categoryId,
      title: title ?? this.title,
      content: content ?? this.content,
      isCompleted: isCompleted ?? this.isCompleted,
      isPinnedToPopup: isPinnedToPopup ?? this.isPinnedToPopup,
      dueAt: clearDueAt ? null : (dueAt ?? this.dueAt),
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
