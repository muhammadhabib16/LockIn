class NoteModel {
  const NoteModel({
    required this.id,
    required this.categoryId,
    required this.title,
    required this.content,
    required this.isCompleted,
    required this.isPinnedToPopup,
    required this.createdAt,
  });

  final int id;
  final int categoryId;
  final String title;
  final String content;
  final bool isCompleted;
  final bool isPinnedToPopup;
  final int createdAt;

  factory NoteModel.fromMap(Map<String, Object?> map) {
    return NoteModel(
      id: map['id'] as int,
      categoryId: map['category_id'] as int,
      title: (map['title'] as String?) ?? '',
      content: (map['content'] as String?) ?? '',
      isCompleted: ((map['is_completed'] as int?) ?? 0) == 1,
      isPinnedToPopup: ((map['is_pinned_to_popup'] as int?) ?? 0) == 1,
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
    int? createdAt,
  }) {
    return NoteModel(
      id: id ?? this.id,
      categoryId: categoryId ?? this.categoryId,
      title: title ?? this.title,
      content: content ?? this.content,
      isCompleted: isCompleted ?? this.isCompleted,
      isPinnedToPopup: isPinnedToPopup ?? this.isPinnedToPopup,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
