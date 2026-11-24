import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../../app/config.dart';
import '../../domain/models/story.dart';

/// A session on the stories server.
///
/// Short-lived and thrown away freely: losing it costs one extra round trip,
/// because getting another one needs nothing the app does not already hold.
@immutable
final class StoriesSession {
  const StoriesSession({
    required this.token,
    required this.expiresAt,
    required this.code,
    required this.name,
    required this.shortName,
    required this.admin,
    required this.superadmin,
  });

  final String token;
  final DateTime expiresAt;
  final String code;
  final String name;
  final String shortName;
  final bool admin;
  final bool superadmin;

  /// Treated as spent a minute early, so a call never goes out with a token
  /// that expires mid-flight.
  bool isUsableAt(DateTime now) =>
      now.add(const Duration(minutes: 1)).isBefore(expiresAt);
}

/// A publish that did not work, with something a human can read.
@immutable
final class StoriesFailure implements Exception {
  const StoriesFailure(this.message, {this.status});
  final String message;
  final int? status;

  @override
  String toString() => 'StoriesFailure($status): $message';
}

/// Talks to the stories server, and to nothing else.
///
/// **Nothing in here may ever throw into the Today screen.** The one method
/// the timetable depends on, [fetch], answers with [Stories.unavailable] for
/// every failure there is: no server configured, DNS gone, connection
/// refused, a timeout, a 500, HTML where JSON should be. Publishing is
/// different — an admin who taps Publish is owed an explanation, so those
/// methods throw [StoriesFailure] and the composer shows it.
class StoriesClient {
  StoriesClient({http.Client? http_, String? baseUrl})
    : _http = http_ ?? http.Client(),
      _base = _normalise(baseUrl ?? UnifyConfig.storiesBaseUrl);

  final http.Client _http;
  final Uri? _base;

  StoriesSession? _session;

  static const Duration _quick = Duration(seconds: 6);
  static const Duration _upload = Duration(seconds: 60);

  /// Null when this build was given no address, which switches the feature
  /// off entirely rather than pointing it at a guess.
  static Uri? _normalise(String raw) {
    final String trimmed = raw.trim();
    if (trimmed.isEmpty) return null;
    final Uri? parsed = Uri.tryParse(
      trimmed.endsWith('/') ? trimmed : '$trimmed/',
    );
    if (parsed == null || !parsed.hasScheme || parsed.host.isEmpty) return null;
    return parsed;
  }

  bool get configured => _base != null;

  StoriesSession? get session => _session;

  Uri _url(String path) => _base!.resolve(path);

  /// Swaps the portal token the app already holds for one of ours.
  ///
  /// The portal password is never involved and never sent here. The stories
  /// server proves the token by asking `portal.dii.tj` whose it is, which is
  /// why this app can have an admin flag it did not invent for itself.
  Future<StoriesSession> signIn({
    required String studentCode,
    required String portalToken,
    required DateTime now,
  }) async {
    if (!configured) {
      throw const StoriesFailure('This build has no stories server.');
    }
    final http.Response response = await _http
        .post(
          _url('v1/auth'),
          headers: const <String, String>{'Content-Type': 'application/json'},
          body: jsonEncode(<String, String>{
            'student_code': studentCode,
            'portal_token': portalToken,
          }),
        )
        .timeout(_quick);

    final Object? body = _decode(response);
    if (response.statusCode != 200 || body is! Map<String, Object?>) {
      throw StoriesFailure(
        _messageOf(body) ?? 'The stories server refused the sign-in.',
        status: response.statusCode,
      );
    }

    final String? token = body['token'] as String?;
    final Map<String, Object?> user = body['user'] is Map<String, Object?>
        ? body['user']! as Map<String, Object?>
        : const <String, Object?>{};
    if (token == null || token.isEmpty) {
      throw const StoriesFailure('The stories server sent no token.');
    }

    final int seconds = switch (body['expires_in']) {
      final int value => value,
      final num value => value.toInt(),
      _ => 3600,
    };
    final String code = (user['code'] as String?) ?? studentCode;
    final String name = (user['name'] as String?) ?? code;

    final StoriesSession fresh = StoriesSession(
      token: token,
      expiresAt: now.add(Duration(seconds: seconds)),
      code: code,
      name: name,
      shortName: (user['short_name'] as String?) ?? name,
      admin: user['admin'] == true,
      superadmin: user['superadmin'] == true,
    );
    _session = fresh;
    return fresh;
  }

  /// The one call the Today screen makes. It cannot fail loudly.
  Future<Stories> fetch({
    required String studentCode,
    required String portalToken,
    required DateTime now,
  }) async {
    if (!configured) return Stories.unavailable;
    try {
      StoriesSession active =
          _session ?? await _reauth(studentCode, portalToken, now);
      if (!active.isUsableAt(now)) {
        active = await _reauth(studentCode, portalToken, now);
      }

      http.Response response = await _get(active.token);
      if (response.statusCode == 401) {
        // The secret was rotated, or the server restarted with a new one.
        active = await _reauth(studentCode, portalToken, now);
        response = await _get(active.token);
      }

      final Object? body = _decode(response);
      if (response.statusCode != 200 || body is! Map<String, Object?>) {
        return Stories.unavailable;
      }

      final List<Story> items = <Story>[
        for (final Object? raw
            in (body['stories'] as List<Object?>? ?? const <Object?>[]))
          if (Story.fromJson(raw) case final Story story) story,
      ];
      final Object? serverMillis = body['server_time'];
      return Stories(
        items: items,
        serverTime: serverMillis is int
            ? DateTime.fromMillisecondsSinceEpoch(serverMillis)
            : null,
        canPublish: active.admin,
      );
    } on Object catch (failure) {
      // Every failure is the same failure here, on purpose: a timetable does
      // not get to break because a story server did. A debug build still says
      // which one it was, because silence is impossible to debug.
      if (kDebugMode) {
        debugPrint('[stories] $_base unreachable: $failure');
      }
      return Stories.unavailable;
    }
  }

  Future<http.Response> _get(String token) => _http
      .get(
        _url('v1/stories'),
        headers: <String, String>{
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
        },
      )
      .timeout(_quick);

  Future<StoriesSession> _reauth(String code, String token, DateTime now) =>
      signIn(studentCode: code, portalToken: token, now: now);

  /// Publishes. Throws [StoriesFailure] with the server's own wording, which
  /// is written to be shown to the person who tapped the button.
  Future<Story> publish({
    required String text,
    required StoryStyle style,
    required int durationHours,
    Uint8List? photo,
    String? photoFilename,
  }) async {
    final StoriesSession? active = _session;
    if (!configured || active == null) {
      throw const StoriesFailure('Not signed in to the stories server.');
    }

    final http.MultipartRequest request =
        http.MultipartRequest('POST', _url('v1/stories'))
          ..headers['Authorization'] = 'Bearer ${active.token}'
          ..fields['text'] = text
          ..fields['text_size'] = style.size.wire
          ..fields['text_color'] = style.colour.wire
          ..fields['text_font'] = style.font.wire
          ..fields['text_align'] = style.align.wire
          ..fields['duration_hours'] = '$durationHours';

    if (photo != null && photo.isNotEmpty) {
      request.files.add(
        http.MultipartFile.fromBytes(
          'photo',
          photo,
          filename: photoFilename ?? 'story.jpg',
        ),
      );
    }

    final http.Response response = await http.Response.fromStream(
      await _http.send(request).timeout(_upload),
    );
    final Object? body = _decode(response);
    if (response.statusCode != 201 || body is! Map<String, Object?>) {
      throw StoriesFailure(
        _messageOf(body) ?? 'The story could not be published.',
        status: response.statusCode,
      );
    }
    final Story? story = Story.fromJson(body);
    if (story == null) {
      throw const StoriesFailure('The stories server sent back nonsense.');
    }
    return story;
  }

  /// Takes a story down. Its author may; so may a superadmin.
  Future<void> takeDown(String id) async {
    final StoriesSession? active = _session;
    if (!configured || active == null) {
      throw const StoriesFailure('Not signed in to the stories server.');
    }
    final http.Response response = await _http
        .delete(
          _url('v1/stories/$id'),
          headers: <String, String>{'Authorization': 'Bearer ${active.token}'},
        )
        .timeout(_quick);
    if (response.statusCode != 204 && response.statusCode != 404) {
      throw StoriesFailure(
        _messageOf(_decode(response)) ?? 'The story could not be taken down.',
        status: response.statusCode,
      );
    }
  }

  void forgetSession() => _session = null;

  static Object? _decode(http.Response response) {
    if (response.bodyBytes.isEmpty) return null;
    try {
      return jsonDecode(utf8.decode(response.bodyBytes));
    } on Object {
      return null;
    }
  }

  static String? _messageOf(Object? body) {
    if (body is Map<String, Object?> && body['message'] is String) {
      final String message = (body['message']! as String).trim();
      return message.isEmpty ? null : message;
    }
    return null;
  }
}
