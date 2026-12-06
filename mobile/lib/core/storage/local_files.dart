import 'dart:io';

import 'package:path_provider/path_provider.dart';

/// App-private files that must survive the app closing: the saved-session
/// queue, paused sessions and their recordings. Android keeps this folder
/// private to ILM and encrypted with the phone's storage encryption; it is
/// removed when the app is uninstalled.
abstract interface class LocalFiles {
  Future<String?> read(String name);
  Future<void> write(String name, String contents);

  /// Moves a recording out of the temporary folder (which Android may clear)
  /// into app storage, and returns its new path.
  Future<String> keep(String path);

  /// Deletes a kept recording (after upload, or when a child is removed).
  Future<void> remove(String path);
}

class DeviceFiles implements LocalFiles {
  Directory? _dir;

  Future<Directory> _root() async =>
      _dir ??= await getApplicationSupportDirectory();

  Future<File> _file(String name) async =>
      File('${(await _root()).path}${Platform.pathSeparator}$name');

  @override
  Future<String?> read(String name) async {
    final file = await _file(name);
    return await file.exists() ? file.readAsString() : null;
  }

  @override
  Future<void> write(String name, String contents) async {
    final file = await _file(name);
    // Write then rename, so a crash never leaves half a file.
    final tmp = File('${file.path}.tmp');
    await tmp.writeAsString(contents, flush: true);
    await tmp.rename(file.path);
  }

  @override
  Future<String> keep(String path) async {
    final source = File(path);
    final root = await _root();
    if (path.startsWith(root.path) || !await source.exists()) return path;
    final folder = Directory('${root.path}${Platform.pathSeparator}recordings');
    await folder.create(recursive: true);
    final target =
        '${folder.path}${Platform.pathSeparator}${source.uri.pathSegments.last}';
    try {
      return (await source.rename(target)).path;
    } on FileSystemException {
      // Different storage volume: copy instead.
      await source.copy(target);
      await source.delete();
      return target;
    }
  }

  @override
  Future<void> remove(String path) async {
    final file = File(path);
    if (await file.exists()) await file.delete();
  }
}

/// For tests: everything in memory.
class MemoryFiles implements LocalFiles {
  final files = <String, String>{};
  final removed = <String>[];

  @override
  Future<String?> read(String name) async => files[name];

  @override
  Future<void> write(String name, String contents) async =>
      files[name] = contents;

  @override
  Future<String> keep(String path) async => path;

  @override
  Future<void> remove(String path) async => removed.add(path);
}
