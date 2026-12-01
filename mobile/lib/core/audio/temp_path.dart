// Picks the platform implementation: app temp folder on Android/desktop,
// ignored on web (the recorder returns a blob URL there).
export 'temp_path_stub.dart' if (dart.library.io) 'temp_path_io.dart';
