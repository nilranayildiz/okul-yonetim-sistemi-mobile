import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../models/app_user.dart';

class HomeworkNotificationService {
  HomeworkNotificationService._();

  static final HomeworkNotificationService instance =
      HomeworkNotificationService._();

  final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();
  final Set<String> _knownHomeworkIds = {};

  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _subscription;
  bool _initialized = false;
  bool _firstSnapshotHandled = false;
  String? _listeningClassId;

  Future<void> initialize() async {
    if (_initialized) return;

    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const ios = DarwinInitializationSettings();

    await _notifications.initialize(
      settings: const InitializationSettings(android: android, iOS: ios),
    );

    if (!kIsWeb) {
      final androidPlugin = _notifications
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      await androidPlugin?.requestNotificationsPermission();

      final iosPlugin = _notifications
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >();
      await iosPlugin?.requestPermissions(
        alert: true,
        badge: true,
        sound: true,
      );
    }

    _initialized = true;
  }

  Future<void> startForStudent(AppUser user) async {
    if (!user.isStudent || user.sinifId.isEmpty) {
      await stop();
      return;
    }

    await initialize();

    if (_listeningClassId == user.sinifId && _subscription != null) {
      return;
    }

    await stop();

    _listeningClassId = user.sinifId;
    _firstSnapshotHandled = false;
    _knownHomeworkIds.clear();

    _subscription = FirebaseFirestore.instance
        .collection('homeworks')
        .where('sinif_id', isEqualTo: user.sinifId)
        .snapshots()
        .listen(_handleHomeworkSnapshot);
  }

  Future<void> stop() async {
    await _subscription?.cancel();
    _subscription = null;
    _listeningClassId = null;
    _firstSnapshotHandled = false;
    _knownHomeworkIds.clear();
  }

  Future<void> _handleHomeworkSnapshot(
    QuerySnapshot<Map<String, dynamic>> snapshot,
  ) async {
    if (!_firstSnapshotHandled) {
      _knownHomeworkIds.addAll(snapshot.docs.map((doc) => doc.id));
      _firstSnapshotHandled = true;
      return;
    }

    for (final change in snapshot.docChanges) {
      if (change.type != DocumentChangeType.added) continue;
      if (_knownHomeworkIds.contains(change.doc.id)) continue;

      _knownHomeworkIds.add(change.doc.id);
      await _showHomeworkNotification(change.doc);
    }
  }

  Future<void> _showHomeworkNotification(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) async {
    final data = doc.data();
    if (data == null) return;
    final title = (data['baslik'] ?? data['odev_baslik'] ?? 'Yeni ödev')
        .toString()
        .trim();
    final lesson = (data['ders_ad'] ?? '').toString().trim();
    final teacher = (data['ogretmen_ad'] ?? '').toString().trim();

    final bodyParts = [
      if (lesson.isNotEmpty) lesson,
      if (teacher.isNotEmpty) teacher,
    ];

    await _notifications.show(
      id: doc.id.hashCode & 0x7fffffff,
      title: 'Yeni ödev verildi',
      body: bodyParts.isEmpty ? title : '$title • ${bodyParts.join(' • ')}',
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'homework_channel',
          'Ödev Bildirimleri',
          channelDescription:
              'Öğretmen yeni ödev verdiğinde bildirim gösterir.',
          importance: Importance.max,
          priority: Priority.high,
          ticker: 'Yeni ödev',
          category: AndroidNotificationCategory.message,
        ),
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
    );
  }
}
