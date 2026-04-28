import 'package:cloud_firestore/cloud_firestore.dart';

/// An in-app inbox message targeted to a specific user. Stored under
/// `users/{uid}/notifications/{notifId}`. Distinct from the local push
/// notifications used for workout reminders.
class NotificationMessage {
  final String id;
  final String title;
  final String body;
  final DateTime createdAt;
  final DateTime? readAt;

  const NotificationMessage({
    required this.id,
    required this.title,
    required this.body,
    required this.createdAt,
    this.readAt,
  });

  bool get isRead => readAt != null;

  factory NotificationMessage.fromMap(String id, Map<String, dynamic> data) {
    final created = data['createdAt'];
    final read = data['readAt'];
    return NotificationMessage(
      id: id,
      title: (data['title'] as String?) ?? '',
      body: (data['body'] as String?) ?? '',
      createdAt: created is Timestamp ? created.toDate() : DateTime.now(),
      readAt: read is Timestamp ? read.toDate() : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'body': body,
      'createdAt': Timestamp.fromDate(createdAt),
      if (readAt != null) 'readAt': Timestamp.fromDate(readAt!),
    };
  }

  NotificationMessage copyWith({DateTime? readAt}) {
    return NotificationMessage(
      id: id,
      title: title,
      body: body,
      createdAt: createdAt,
      readAt: readAt ?? this.readAt,
    );
  }
}
