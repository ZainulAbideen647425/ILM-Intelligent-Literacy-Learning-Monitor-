import 'package:url_launcher/url_launcher.dart';

/// Opens a link in another app (WhatsApp, email). Returns false when no app
/// can open it. Swapped for a fake in tests.
typedef OpenExternal = Future<bool> Function(Uri uri);

Future<bool> openInOtherApp(Uri uri) async {
  try {
    return await launchUrl(uri, mode: LaunchMode.externalApplication);
  } on Exception {
    return false;
  }
}
