import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../../features/child_session/prompts.dart';

/// One thing the phone says to a child: a dictation word, a sound-game
/// question or a repeat-after-me word.
class VoiceClip {
  const VoiceClip({required this.id, required this.text, required this.urdu});

  /// Same id the session uses (`w-ur-ghar`, `pa-ur-1-3`).
  final String id;
  final String text;
  final bool urdu;
}

/// Every clip the screening can speak, in prompt-bank order.
List<VoiceClip> allVoiceClips() => [
  for (final p in PromptBank.all)
    if (p.task == PromptTask.dictation)
      VoiceClip(id: p.id, text: p.text, urdu: p.isUrdu)
    else if (p.task == PromptTask.phonological ||
        p.task == PromptTask.nonWordRepetition)
      for (var i = 0; i < p.items.length; i++)
        VoiceClip(id: '${p.id}-${i + 1}', text: p.items[i], urdu: p.isUrdu),
];

/// Voices recorded on this phone by a teacher who speaks the language well.
/// Children hear these instead of the phone's text-to-speech, which is hard
/// for young children to follow in Urdu.
abstract interface class VoiceLibrary {
  /// File path of the recorded clip, or null when it is not recorded.
  Future<String?> pathFor(String clip);

  /// Keeps a finished recording as the voice for [clip].
  Future<void> save(String clip, String recordedPath);

  Future<void> remove(String clip);

  /// Ids of every recorded clip.
  Future<Set<String>> recorded();
}

class DeviceVoiceLibrary implements VoiceLibrary {
  Directory? _dir;

  Future<Directory> _folder() async {
    if (_dir != null) return _dir!;
    final root = await getApplicationSupportDirectory();
    final dir = Directory('${root.path}${Platform.pathSeparator}voices');
    await dir.create(recursive: true);
    return _dir = dir;
  }

  Future<File> _file(String clip) async =>
      File('${(await _folder()).path}${Platform.pathSeparator}$clip.wav');

  @override
  Future<String?> pathFor(String clip) async {
    try {
      final file = await _file(clip);
      return await file.exists() ? file.path : null;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> save(String clip, String recordedPath) async {
    final target = await _file(clip);
    final source = File(recordedPath);
    try {
      await source.rename(target.path);
    } on FileSystemException {
      await source.copy(target.path);
      await source.delete();
    }
  }

  @override
  Future<void> remove(String clip) async {
    final file = await _file(clip);
    if (await file.exists()) await file.delete();
  }

  @override
  Future<Set<String>> recorded() async {
    try {
      return (await _folder())
          .listSync()
          .whereType<File>()
          .map((f) => f.uri.pathSegments.last)
          .where((n) => n.endsWith('.wav'))
          .map((n) => n.substring(0, n.length - 4))
          .toSet();
    } catch (_) {
      return {};
    }
  }
}

/// For tests: remembers paths only.
class MemoryVoiceLibrary implements VoiceLibrary {
  final clips = <String, String>{};

  @override
  Future<String?> pathFor(String clip) async => clips[clip];

  @override
  Future<void> save(String clip, String recordedPath) async =>
      clips[clip] = recordedPath;

  @override
  Future<void> remove(String clip) async => clips.remove(clip);

  @override
  Future<Set<String>> recorded() async => clips.keys.toSet();
}
