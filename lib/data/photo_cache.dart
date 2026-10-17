import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';

/// Where the student's photo is kept between launches.
///
/// It is one small JPEG that never changes, so it is written to the app's cache
/// directory rather than into the timetable payload: a photo has nothing to do
/// with a semester, and keeping it out means a sync does not carry a few
/// kilobytes of image through every encode.
///
/// Reads are also held in memory, because Settings asks for it on every build
/// and a file read per frame would be absurd.
abstract interface class PhotoCache {
  Future<Uint8List?> read(String username);

  Future<void> write(String username, Uint8List bytes);

  Future<void> clear(String username);
}

class FilePhotoCache implements PhotoCache {
  final Map<String, Uint8List> _memory = <String, Uint8List>{};

  @override
  Future<Uint8List?> read(String username) async {
    final Uint8List? warm = _memory[username];
    if (warm != null) {
      return warm;
    }
    try {
      final File file = await _fileFor(username);
      if (!file.existsSync()) {
        return null;
      }
      final Uint8List bytes = await file.readAsBytes();
      _memory[username] = bytes;
      return bytes;
    } on Object {
      // A photo is the least important thing on the screen it appears on.
      return null;
    }
  }

  @override
  Future<void> write(String username, Uint8List bytes) async {
    _memory[username] = bytes;
    try {
      await (await _fileFor(username)).writeAsBytes(bytes, flush: true);
    } on Object {
      // Kept in memory for this launch; fetched again on the next one.
    }
  }

  @override
  Future<void> clear(String username) async {
    _memory.remove(username);
    try {
      final File file = await _fileFor(username);
      if (file.existsSync()) {
        await file.delete();
      }
    } on Object {
      // Nothing to do about it, and nothing depends on it.
    }
  }

  /// Named by a digest of the username rather than by the username itself, so
  /// a student number is not sitting in a filename.
  Future<File> _fileFor(String username) async {
    final Directory dir = await getApplicationCacheDirectory();
    return File('${dir.path}/unify-photo-${username.hashCode.abs()}.jpg');
  }
}

/// Keeps the photo in memory. Tests only.
class InMemoryPhotoCache implements PhotoCache {
  final Map<String, Uint8List> _entries = <String, Uint8List>{};

  @override
  Future<Uint8List?> read(String username) async => _entries[username];

  @override
  Future<void> write(String username, Uint8List bytes) async =>
      _entries[username] = bytes;

  @override
  Future<void> clear(String username) async => _entries.remove(username);
}
