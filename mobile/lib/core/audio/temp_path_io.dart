import 'dart:io';

/// The app's private temporary folder (no extra plugin needed, keeps the
/// app's minimum Android version at 6.0).
String tempFilePath(String fileName) =>
    '${Directory.systemTemp.path}${Platform.pathSeparator}$fileName';
