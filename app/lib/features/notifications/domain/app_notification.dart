/// Something waiting under the bell. For now: the end-of-day summary.
class AppNotification {
  const AppNotification({
    required this.id,
    required this.day,
    required this.body,
    required this.tips,
    required this.byAi,
    required this.createdAt,
    this.read = false,
  });

  factory AppNotification.fromJson(Map<String, dynamic> json) =>
      AppNotification(
        id: json['id'] as String,
        day: DateTime.parse(json['day'] as String),
        body: json['body'] as String,
        tips: (json['tips'] as List? ?? const []).cast<String>(),
        byAi: json['by_ai'] as bool? ?? false,
        createdAt: DateTime.parse(json['created_at'] as String),
        read: json['read'] as bool? ?? false,
      );

  /// `summary-2026-10-30`: one daily summary per day.
  final String id;

  /// The day it's about (midnight, local).
  final DateTime day;
  final String body;
  final List<String> tips;
  final bool byAi;
  final DateTime createdAt;
  final bool read;

  static String summaryId(DateTime day) =>
      'summary-${day.year}-${_two(day.month)}-${_two(day.day)}';

  static String _two(int n) => n.toString().padLeft(2, '0');

  AppNotification markedRead() => AppNotification(
    id: id,
    day: day,
    body: body,
    tips: tips,
    byAi: byAi,
    createdAt: createdAt,
    read: true,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'day': day.toIso8601String(),
    'body': body,
    'tips': tips,
    'by_ai': byAi,
    'created_at': createdAt.toIso8601String(),
    'read': read,
  };
}
