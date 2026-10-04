import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:device_info_plus/device_info_plus.dart';

/// One stable name for this phone, so the same phone counts once.
///
/// A device's anonymous auth user is created on first launch and lives in app
/// storage, so it dies with an uninstall. Reinstall and the same student comes
/// back as a stranger, leaving the old membership behind: "students in the last
/// 30 days" climbs every time anyone reinstalls, and a group of twenty can read
/// as thirty. Joining, leaving and rejoining has the same shape.
///
/// Android's `androidId` survives that. It is per app-signing-key, per user,
/// per device — a different app on the same phone gets a different value, and a
/// factory reset issues a new one — so it identifies this install of Unify on
/// this phone and nothing else about anybody.
///
/// Readme §11 allows no names, emails or phone numbers, and this adds none. The
/// value is hashed before it leaves the device, so what the database holds
/// cannot be turned back into an identifier for anything, and can only ever
/// answer one question: is this the same phone as that row.
class DeviceIdentity {
  DeviceIdentity({DeviceInfoPlugin? plugin})
    : _plugin = plugin ?? DeviceInfoPlugin();

  final DeviceInfoPlugin _plugin;

  String? _cached;

  /// A 64-character hex digest, or null if the platform will not say.
  ///
  /// Null is a normal answer, not a failure: the membership simply goes back to
  /// being counted per install, exactly as it was before.
  Future<String?> fingerprint() async {
    if (_cached != null) {
      return _cached;
    }
    try {
      final AndroidDeviceInfo android = await _plugin.androidInfo;
      final String id = android.id;
      if (id.isEmpty) {
        return null;
      }
      // Salted, so the digest is meaningless outside Unify and cannot be
      // matched against the same device id collected by anything else.
      return _cached = sha256
          .convert(utf8.encode('unify:device:$id'))
          .toString();
    } on Object {
      return null;
    }
  }

  /// What to show an admin: "Pixel 7", "SM-A525F". A model, never a serial.
  ///
  /// Hundreds of phones share one of these, so it names a kind of device and
  /// not a person. It is here so a count of devices can be read as something
  /// more useful than a number.
  Future<String?> model() async {
    try {
      final AndroidDeviceInfo android = await _plugin.androidInfo;
      final String model = android.model.trim();
      return model.isEmpty ? null : model;
    } on Object {
      return null;
    }
  }
}
