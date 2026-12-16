/// Model immutable riwayat notifikasi FCM (foreground, background, terminated).
class NotificationItem {
  const NotificationItem({
    required this.id,
    required this.title,
    required this.body,
    required this.receivedAt,
    this.reportId,
    this.severity,
    this.source = 'foreground',
  });

  final String id;
  final String title;
  final String body;
  final DateTime receivedAt;
  final String? reportId;
  final String? severity;
  final String source;

  NotificationItem copyWith({
    String? id,
    String? title,
    String? body,
    DateTime? receivedAt,
    String? reportId,
    String? severity,
    String? source,
  }) {
    return NotificationItem(
      id: id ?? this.id,
      title: title ?? this.title,
      body: body ?? this.body,
      receivedAt: receivedAt ?? this.receivedAt,
      reportId: reportId ?? this.reportId,
      severity: severity ?? this.severity,
      source: source ?? this.source,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'body': body,
    'receivedAt': receivedAt.toUtc().toIso8601String(),
    'reportId': reportId,
    'severity': severity,
    'source': source,
  };

  factory NotificationItem.fromJson(Map<String, dynamic> json) {
    return NotificationItem(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? 'Peringatan Banjir',
      body: json['body'] as String? ?? '',
      receivedAt:
          DateTime.tryParse(json['receivedAt']?.toString() ?? '') ??
          DateTime.now(),
      reportId: json['reportId'] as String?,
      severity: json['severity'] as String?,
      source: json['source'] as String? ?? 'foreground',
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is NotificationItem &&
        other.id == id &&
        other.title == title &&
        other.body == body &&
        other.receivedAt == receivedAt &&
        other.reportId == reportId &&
        other.severity == severity &&
        other.source == source;
  }

  @override
  int get hashCode =>
      Object.hash(id, title, body, receivedAt, reportId, severity, source);
}
