import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show debugPrint, kDebugMode;
import 'package:http/http.dart' as http;

import '../../app/config.dart';

/// Why a call to the portal did not produce data.
///
/// Four cases, because the app says something different about each and nothing
/// else about any of them: `docs/design-system.md` forbids showing a student a raw error.
/// The [detail] the server sent is kept for the log and never for the screen.
sealed class PortalFailure implements Exception {
  const PortalFailure({this.detail});

  /// What the server said, if it said anything. Diagnostics only.
  final String? detail;

  @override
  String toString() => '$runtimeType(${detail ?? 'no detail'})';
}

/// Wrong username or password, or a token the portal no longer accepts.
///
/// The second case is the common one: a token quietly expires weeks into the
/// semester, and the app has to sign in again from the stored credentials
/// before it gives up and asks the student.
base class PortalUnauthorized extends PortalFailure {
  const PortalUnauthorized({super.detail});
}

/// The username does not exist.
///
/// Its own failure because the portal answers it differently from a wrong
/// password — `404 {"error": "Student not found"}` against a bare 401 — and
/// because the sign-in screen has two fields and can only put the error under
/// the right one if it is told which one is wrong. See `PortalApi.signIn` for
/// how a 404 that means something else is kept out of this.
///
/// **A [PortalUnauthorized], deliberately.** Signing in is not the only place
/// this can happen: a token renewal sends the kept password to the same call,
/// and an account that has been removed since answers it with this 404. Every
/// `on PortalUnauthorized` in the repository — the renewal, and the `sync`
/// that turns a refused renewal into an ended session — has to keep catching
/// it, or a student whose account is gone sits looking at a cached semester
/// that will never refresh and is never asked to sign in again. Only
/// `signIn` looks for this subtype, and it does so first.
final class PortalNoSuchStudent extends PortalUnauthorized {
  const PortalNoSuchStudent({super.detail});
}

/// The portal refused Unify itself, not the student — a wrong or withdrawn
/// API key. Never the student's fault, so it must never read as "wrong
/// password".
final class PortalKeyRejected extends PortalFailure {
  const PortalKeyRejected({super.detail});
}

/// No answer: no network, a timeout, or the portal is down. The app falls back
/// to the cache and says "Offline".
/// Why nothing answered.
///
/// The difference matters to exactly one reader — the student looking at a
/// sign-in that failed — and it is the difference between "check your wifi"
/// and "it is not you, try again in a minute". The client knows which it was
/// at the moment it catches the exception and used to throw that away.
enum PortalReach {
  /// This phone could not get onto the network at all: DNS never resolved.
  noNetwork,

  /// The request went out and nothing came back in time, or the connection
  /// was refused. The phone is online; the portal is not answering.
  noAnswer,
}

final class PortalUnavailable extends PortalFailure {
  const PortalUnavailable({
    super.detail,
    this.retryAfter,
    this.reach = PortalReach.noAnswer,
  });

  /// Whose side of the wire the silence is on. See [PortalReach].
  final PortalReach reach;

  /// What the portal asked to be waited, if it asked.
  ///
  /// A `Retry-After` on a 429 or a 503 is the server saying how heavily it is
  /// loaded, which is better information than any number this app could pick
  /// for itself — so it wins over the app's own backoff. See `SyncPolicy`.
  final Duration? retryAfter;
}

/// The portal has no such thing: a 404.
///
/// Not an error and not an empty answer. `photo/` 404s for an account with no
/// photograph, and `grades/` and `updates/` 404 because the portal does not
/// publish them yet (`docs/portal-api.md`) — three ordinary states that each have their
/// own honest thing to say on screen. Kept apart from [PortalBadReply] so the
/// app can also stop asking for a call that is not there.
final class PortalMissing extends PortalFailure {
  const PortalMissing({super.detail});
}

/// An answer that wasn't what was promised — not JSON, or the wrong shape.
/// Separate from [PortalUnavailable] because this one is a bug on one side or
/// the other, and the log has to be able to say which.
final class PortalBadReply extends PortalFailure {
  const PortalBadReply({super.detail});
}

/// Talks to `portal.dii.tj`.
///
/// Every call carries two things: the shared `X-API-Key` that identifies the
/// app, and — for everything but signing in — the student's bearer token. The
/// client knows nothing about schedules or grades; it turns HTTP into either
/// decoded JSON or one of the four failures above, and that is all.
class PortalClient {
  PortalClient({
    http.Client? httpClient,
    String? baseUrl,
    String? apiKey,
    this.timeout = const Duration(seconds: 15),
    this.signInTimeout = const Duration(seconds: 30),
  }) : _http = httpClient ?? http.Client(),
       _base = Uri.parse(baseUrl ?? UnifyConfig.portalBaseUrl),
       _apiKey = apiKey ?? UnifyConfig.portalApiKey;

  final http.Client _http;
  final Uri _base;
  final String _apiKey;

  /// Whether this client has a key to identify Unify with.
  ///
  /// Empty means the build was made without `env/portal.json`, and the portal
  /// will answer 403 to everything. Worth knowing before a call rather than
  /// after, because "403" and "the network is down" produce the same shrug
  /// from a student and completely different advice to a developer.
  bool get hasApiKey => _apiKey.trim().isNotEmpty;

  /// A phone on campus wi-fi that has dropped out is the normal case, not the
  /// exceptional one, so the wait before falling back to the cache is short.
  final Duration timeout;

  /// The same, for signing in, and twice as long on purpose.
  ///
  /// Signing in is the one call with nothing behind it. Every other call has a
  /// cached semester to fall back to and "Offline · updated 2 h ago" to say so,
  /// which is what makes [timeout] short enough to be worth it: waiting longer
  /// shows a student nothing they are not already looking at. A student who has
  /// just typed their password has nothing at all, and all a short wait buys
  /// them is being told to check a connection that is working.
  ///
  /// It is also the expensive call, for a reason that has nothing to do with
  /// the portal's speed: it is the process's **first** connection, so it pays
  /// for a cold DNS lookup, a cold TCP connect and a cold TLS handshake, and on
  /// a phone the radio waking up as well. Measured against this portal: 6.5s of
  /// DNS, 1.5s of TCP and 13.8s of TLS on a first attempt — 22 seconds, over
  /// the old 15-second budget — and 0.76s for the identical request a moment
  /// later. The portal was never the problem and the connection was never down;
  /// the app was giving up on a handshake that had not finished.
  ///
  /// It is a budget, not a wait: a reply that comes in 300ms, which is the
  /// normal case, is answered in 300ms.
  final Duration signInTimeout;

  /// How many times one call may be *sent*, not how many times it may be
  /// retried: two attempts, so at most one retry.
  ///
  /// Only a connection that never answered is worth sending again — a dropped
  /// wi-fi handover, a DNS blip. A reply, of any status, is an answer: resending
  /// after a 400 would ask the same wrong question twice, and resending after a
  /// 401 would hammer the portal with a password it has already refused.
  static const int _maxAttempts = 2;

  static const Duration _betweenAttempts = Duration(milliseconds: 400);

  /// Which phone this is, for the `User-Agent`.
  ///
  /// It used to say `Android` on every request, an iPhone's included, which is
  /// the worst thing a log can say while an iOS-only problem is being chased:
  /// the traffic was there and named itself as something else. Read once —
  /// this is on every request — and a test, which runs on neither phone, says
  /// what it actually is rather than claiming to be one.
  static final String _platform = Platform.isAndroid
      ? 'Android'
      : Platform.isIOS
      ? 'iOS'
      : Platform.operatingSystem;

  /// Decoded JSON — a map for most calls, a list for some. Callers narrow it.
  Future<Object?> get(String path, {String? token}) =>
      _send('GET', path, token: token);

  /// The raw body, for the one call that answers with an image rather than
  /// JSON. Null when the portal has nothing to send.
  Future<Uint8List?> bytes(String path, {String? token}) async {
    final Object? body = await _send('GET', path, token: token, raw: true);
    return body is Uint8List && body.isNotEmpty ? body : null;
  }

  /// [timeout] overrides [PortalClient.timeout] for this one call, which is
  /// what signing in uses — see [signInTimeout].
  Future<Object?> post(
    String path,
    Map<String, Object?> body, {
    String? token,
    Duration? timeout,
  }) => _send('POST', path, token: token, body: body, timeout: timeout);

  Future<Object?> _send(
    String method,
    String path, {
    String? token,
    Map<String, Object?>? body,
    bool raw = false,
    Duration? timeout,
  }) async {
    final Uri url = _base.resolve(path);
    final Map<String, String> headers = <String, String>{
      'X-API-Key': _apiKey,
      'Accept': raw ? 'image/jpeg, image/*' : 'application/json',
      // So the portal team can see which traffic is ours when something looks
      // wrong at their end.
      'User-Agent': 'Unify/${UnifyConfig.version} ($_platform)',
      if (token != null) 'Authorization': 'Bearer $token',
      if (body != null) 'Content-Type': 'application/json; charset=utf-8',
    };

    _trace(method, url, headers, body);

    final http.Response response = await _sendOnce(
      method,
      url,
      headers,
      body,
      timeout ?? this.timeout,
    );

    _traceReply(response, raw: raw);

    final Object? decoded = raw ? response.bodyBytes : _decode(response);

    return switch (response.statusCode) {
      >= 200 && < 300 => decoded,
      401 => throw _refused(raw ? null : decoded),
      403 => throw PortalKeyRejected(detail: _detail(raw ? null : decoded)),
      404 => throw PortalMissing(detail: _detail(raw ? null : decoded)),
      // 429 and 5xx are both "ask again later", which is what the cache is for.
      429 => throw PortalUnavailable(
        detail: _detail(raw ? null : decoded) ?? 'rate limited',
        retryAfter: _retryAfter(response),
      ),
      >= 500 => throw PortalUnavailable(
        detail: 'HTTP ${response.statusCode}',
        retryAfter: _retryAfter(response),
      ),
      _ => throw PortalBadReply(
        detail:
            'HTTP ${response.statusCode} '
                    '${_detail(raw ? null : decoded) ?? ''}'
                .trim(),
      ),
    };
  }

  /// Which of the two things a 401 means this time.
  ///
  /// **This portal never sends 403.** A key it does not accept comes back as
  /// `401 {"error": "Invalid API key"}` — measured against the live portal —
  /// and a student it does not accept comes back as a 401 as well. The status
  /// alone cannot tell them apart, so the body has to, and getting it wrong is
  /// not a cosmetic matter: it told every student on a wrongly-built app that
  /// their own password was refused, which is the one thing `docs/portal-api.md`
  /// says must never happen. [PortalKeyRejected] exists for exactly this and
  /// was unreachable while only a 403 could produce it.
  ///
  /// Anything else keeps the old reading, so an unrecognised 401 is still the
  /// student's sign-in being refused — which is what it is on every call that
  /// carries a token.
  static PortalFailure _refused(Object? decoded) {
    final String? detail = _detail(decoded);
    if (detail != null && detail.toLowerCase().contains('api key')) {
      return PortalKeyRejected(detail: detail);
    }
    return PortalUnauthorized(detail: detail);
  }

  /// How long the portal asked to be left alone, if it said.
  ///
  /// `Retry-After` is either a number of seconds or an HTTP date; both are
  /// read, and anything else is ignored. Capped at an hour, because a portal
  /// asking for a day has misconfigured something and a student who opens the
  /// app tomorrow morning should still see their timetable refresh.
  static Duration? _retryAfter(http.Response response) {
    final String? value = response.headers['retry-after']?.trim();
    if (value == null || value.isEmpty) {
      return null;
    }
    const Duration cap = Duration(hours: 1);
    final int? seconds = int.tryParse(value);
    if (seconds != null) {
      final Duration asked = Duration(seconds: seconds.clamp(0, 3600));
      return asked > cap ? cap : asked;
    }
    try {
      final Duration asked = HttpDate.parse(value).difference(DateTime.now());
      if (asked.isNegative) {
        return null;
      }
      return asked > cap ? cap : asked;
    } on FormatException {
      // Neither seconds nor a date. The app's own backoff covers it.
      return null;
    }
  }

  /// Sends it, and sends it again only if nothing answered.
  Future<http.Response> _sendOnce(
    String method,
    Uri url,
    Map<String, String> headers,
    Map<String, Object?>? body,
    Duration budget,
  ) async {
    PortalUnavailable? lastFailure;

    // A timeout is not retried, and that is the difference between a tap that
    // fails in a second and one that appears to hang.
    //
    // A refused socket comes back instantly, so sending it again costs
    // nothing and often works — a wi-fi handover, a DNS blip. A timeout has
    // already spent the whole budget waiting: trying again doubles the time a
    // student stares at a spinner to find out something the first attempt
    // had already established. With the sign-in budget that was a full minute
    // before the screen said anything at all.
    bool worthRetrying = true;

    for (int attempt = 1; attempt <= _maxAttempts && worthRetrying; attempt++) {
      try {
        final Future<http.Response> call = switch (method) {
          'POST' => _http.post(url, headers: headers, body: jsonEncode(body)),
          _ => _http.get(url, headers: headers),
        };
        return await call.timeout(budget);
      } on TimeoutException {
        lastFailure = const PortalUnavailable(detail: 'timed out');
        worthRetrying = false;
      } on SocketException catch (e) {
        // Dart writes "Failed host lookup" itself, whatever the platform
        // underneath — so this is Dart's own wording being read back, not an
        // OS message that changes with the phone. A name that will not
        // resolve means this phone is not on a network; anything else here
        // (refused, reset, unreachable) means it is, and the far end is the
        // problem.
        lastFailure = PortalUnavailable(
          detail: e.message,
          reach: e.message.contains('Failed host lookup')
              ? PortalReach.noNetwork
              : PortalReach.noAnswer,
        );
      } on http.ClientException catch (e) {
        lastFailure = PortalUnavailable(detail: e.message);
      } on HandshakeException catch (e) {
        lastFailure = PortalUnavailable(detail: e.message);
      }

      if (attempt < _maxAttempts && worthRetrying) {
        if (kDebugMode) {
          debugPrint(
            '[portal] no answer (${lastFailure.detail}) — one more try',
          );
        }
        await Future<void>.delayed(_betweenAttempts);
      }
    }

    throw lastFailure!;
  }

  /// What went out, and what came back, in a debug build only.
  ///
  /// `kDebugMode` is a compile-time constant, so a release build has none of
  /// this in it — there is no switch to leave on by accident. The password is
  /// replaced by its length and the token by its first few characters: enough
  /// to tell "it is there" from "it is empty", and not enough to be worth
  /// anything to anyone reading a log.
  void _trace(
    String method,
    Uri url,
    Map<String, String> headers,
    Map<String, Object?>? body,
  ) {
    if (!kDebugMode) {
      return;
    }
    debugPrint('[portal] $method $url');
    headers.forEach((String name, String value) {
      debugPrint('[portal]   $name: ${_safeHeader(name, value)}');
    });
    if (body != null) {
      final Map<String, Object?> masked = <String, Object?>{
        for (final MapEntry<String, Object?> field in body.entries)
          field.key: field.key.toLowerCase().contains('password')
              ? '<${field.value.toString().length} characters>'
              : field.value,
      };
      debugPrint('[portal]   body: ${jsonEncode(masked)}');
    }
  }

  void _traceReply(http.Response response, {required bool raw}) {
    if (!kDebugMode) {
      return;
    }
    debugPrint(
      '[portal] <- ${response.statusCode} '
      '${response.headers['content-type'] ?? 'no content-type'} '
      '${response.bodyBytes.length} bytes',
    );
    if (raw || response.bodyBytes.isEmpty) {
      return;
    }
    // Trimmed, and with anything token-shaped shortened: the point is to see
    // the *shape* of the reply — which keys it has — not to copy a token out
    // of a terminal.
    final String body = utf8.decode(response.bodyBytes, allowMalformed: true);
    debugPrint(
      '[portal]   ${_shortenSecrets(body.length > 600 ? '${body.substring(0, 600)}…' : body)}',
    );
  }

  static String _safeHeader(String name, String value) {
    if (name.toLowerCase() != 'authorization') {
      return value;
    }
    // "Bearer abcd…" — enough to see that a token is attached.
    return value.length > 14 ? '${value.substring(0, 14)}…' : value;
  }

  /// Shortens anything that looks like a long opaque string, so a token in a
  /// reply is visible as a key with a value rather than as a value.
  static String _shortenSecrets(String body) => body.replaceAllMapped(
    RegExp(r'"([A-Za-z0-9._\-]{24,})"'),
    (Match m) =>
        '"${m.group(1)!.substring(0, 8)}…(${m.group(1)!.length} chars)"',
  );

  /// An empty body is valid JSON-less success (a 204), and a body that isn't
  /// JSON at all is usually an HTML error page from in front of the portal —
  /// both are nothing to read, not something to crash on.
  Object? _decode(http.Response response) {
    if (response.bodyBytes.isEmpty) {
      return null;
    }
    try {
      return jsonDecode(utf8.decode(response.bodyBytes, allowMalformed: true));
    } on FormatException {
      return null;
    }
  }

  /// The one line a JSON API puts its complaint in. Several spellings, because
  /// Django, DRF and hand-written views each pick a different one.
  static String? _detail(Object? json) {
    if (json is! Map<String, Object?>) {
      return null;
    }
    for (final String key in <String>[
      'detail',
      'error',
      'message',
      'non_field_errors',
    ]) {
      final Object? value = json[key];
      if (value is String && value.trim().isNotEmpty) {
        return value.trim();
      }
      if (value is List && value.isNotEmpty) {
        return value.first.toString();
      }
    }
    return null;
  }

  void close() => _http.close();
}
