class FocusSessionModel {
  const FocusSessionModel({
    required this.id,
    required this.durationMinutes,
    required this.label,
    required this.completedAt,
  });

  final int id;
  final int durationMinutes;
  final String label;
  final int completedAt;

  DateTime get completedDateTime =>
      DateTime.fromMillisecondsSinceEpoch(completedAt);

  factory FocusSessionModel.fromMap(Map<String, Object?> map) {
    return FocusSessionModel(
      id: map['id'] as int,
      durationMinutes: (map['duration_minutes'] as int?) ?? 0,
      label: (map['label'] as String?) ?? '',
      completedAt: (map['completed_at'] as int?) ?? 0,
    );
  }
}
