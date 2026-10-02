import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import '../../domain/dates.dart';

/// What a push was about, as the app understands it.
///
/// Readme §9: every push carries data (type, courseId, date) so the app can
/// refresh and open the right screen rather than just showing a banner.
@immutable
class PushMessage {
  const PushMessage({
    required this.title,
    required this.body,
    this.courseId,
    this.date,
  });

  final String title;
  final String body;
  final String? courseId;

  /// The date a timetable change applies to, when it is about one.
  final DateTime? date;

  static PushMessage? fromRemote(RemoteMessage message) {
    final Map<String, dynamic> data = message.data;
    final String title =
        message.notification?.title ?? data['title']?.toString() ?? '';
    final String body =
        message.notification?.body ?? data['body']?.toString() ?? '';
    if (title.isEmpty && body.isEmpty) {
      return null;
    }

    final String? dateText = data['date']?.toString();
    final DateTime? parsed = dateText == null
        ? null
        : DateTime.tryParse(dateText);

    return PushMessage(
      title: title,
      body: body,
      courseId: data['courseId']?.toString(),
      date: parsed == null ? null : Dates.only(parsed),
    );
  }
}

/// Firebase Cloud Messaging, and a shrug when it is not configured.
///
/// Readme §9: "the app must work fully without Firebase configured; push is
/// simply off. This matters for demo mode and first tests." Every method here
/// returns quietly when there is no Firebase app, so no caller needs to ask.
class PushService {
  bool _available = false;

  /// True once Firebase is up. False in demo mode, and on any build without
  /// `google-services.json`.
  bool get isAvailable => _available;

  /// Called with each message that arrives while the app is running.
  void Function(PushMessage message)? onMessage;

  /// Starts Firebase if it is configured. Never throws.
  Future<void> initialise() async {
    try {
      await Firebase.initializeApp();
      _available = true;
    } on Object {
      // No google-services.json, or a build without Firebase at all. This is a
      // supported state, not an error.
      _available = false;
      return;
    }

    try {
      await FirebaseMessaging.instance.requestPermission();
      FirebaseMessaging.onMessage.listen(_handle);
      FirebaseMessaging.onMessageOpenedApp.listen(_handle);
    } on Object {
      _available = false;
    }
  }

  void _handle(RemoteMessage message) {
    final PushMessage? parsed = PushMessage.fromRemote(message);
    if (parsed != null) {
      onMessage?.call(parsed);
    }
  }

  /// After joining, a device listens to its own course and to everyone.
  ///
  /// Topics rather than tokens: there is no account to attach a token to, and
  /// nothing about the device is stored anywhere.
  Future<void> subscribe(String courseId) async {
    if (!_available) {
      return;
    }
    try {
      await FirebaseMessaging.instance.subscribeToTopic(topicFor(courseId));
      await FirebaseMessaging.instance.subscribeToTopic(everyoneTopic);
    } on Object {
      // Subscribing is best-effort; the next app start tries again.
    }
  }

  /// Leaving a course stops the messages with it.
  Future<void> unsubscribe(String courseId) async {
    if (!_available) {
      return;
    }
    try {
      await FirebaseMessaging.instance.unsubscribeFromTopic(topicFor(courseId));
    } on Object {
      // Nothing to do: the server will stop sending when the membership goes.
    }
  }

  /// FCM topic names allow only `[a-zA-Z0-9-_.~%]`, and a Supabase course id is
  /// a UUID, so this is safe — but it is normalised anyway, because a topic that
  /// silently fails to subscribe is very hard to notice.
  static String topicFor(String courseId) =>
      'course_${courseId.replaceAll(RegExp('[^a-zA-Z0-9-_.~%]'), '_')}';

  static const String everyoneTopic = 'all';
}
