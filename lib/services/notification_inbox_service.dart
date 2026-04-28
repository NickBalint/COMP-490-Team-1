import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../models/notification_message.dart';

/// In-app notification inbox. Loads per-user messages from
/// `users/{uid}/notifications/`, exposes an unread count for the bell badge,
/// and supports marking all as read when the user opens the inbox.
///
/// Messages are inserted manually by the team via the Firebase console.
/// This service is read-only from the client's perspective.
class NotificationInboxService extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  String? _uid;
  List<NotificationMessage> _messages = [];
  bool _isLoading = false;

  List<NotificationMessage> get messages => List.unmodifiable(_messages);
  int get unreadCount => _messages.where((m) => !m.isRead).length;
  bool get isLoading => _isLoading;
  bool get hasMessages => _messages.isNotEmpty;

  CollectionReference<Map<String, dynamic>> get _ref {
    return _firestore
        .collection('users')
        .doc(_uid)
        .collection('notifications');
  }

  /// Called when auth state changes. Loads on login, clears on logout.
  void setUser(String? uid) {
    if (_uid == uid) return;
    _uid = uid;
    if (uid != null) {
      load();
    } else {
      _messages = [];
      notifyListeners();
    }
  }

  /// Fetches up to 50 most recent notifications, newest first.
  /// Single-field orderBy uses Firestore's automatic index — no composite
  /// index required.
  Future<void> load() async {
    if (_uid == null) return;
    _isLoading = true;
    notifyListeners();
    try {
      final snap = await _ref
          .orderBy('createdAt', descending: true)
          .limit(50)
          .get();
      _messages = snap.docs
          .map((d) => NotificationMessage.fromMap(d.id, d.data()))
          .toList();
    } catch (e) {
      debugPrint('Notification inbox load failed: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Marks every currently-loaded unread message as read. Called when the
  /// user opens the inbox screen. Updates Firestore in a single batch.
  Future<void> markAllAsRead() async {
    if (_uid == null) return;
    final unread = _messages.where((m) => !m.isRead).toList();
    if (unread.isEmpty) return;

    final now = DateTime.now();
    final batch = _firestore.batch();
    for (final m in unread) {
      batch.update(_ref.doc(m.id), {'readAt': Timestamp.fromDate(now)});
    }
    try {
      await batch.commit();
      _messages = _messages
          .map((m) => m.isRead ? m : m.copyWith(readAt: now))
          .toList();
      notifyListeners();
    } catch (e) {
      debugPrint('Mark all as read failed: $e');
    }
  }
}
