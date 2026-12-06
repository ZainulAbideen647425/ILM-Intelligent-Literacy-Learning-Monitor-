import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../session_store.dart';
import 'api_client.dart';

enum SyncOutcome {
  /// Everything waiting is on the server now.
  done,

  /// The server could not be reached; sessions stay on the phone.
  offline,

  /// The sign-in expired; sign in again to upload.
  signInNeeded,

  /// Not connected to a school server (demo mode).
  notConnected,
}

/// Sends saved sessions to the school server, oldest first: the `session`
/// JSON part plus one WAV part per recording (docs/api-contract.yaml). A
/// session the server already has (same client id) counts as sent. One the
/// server refuses (for example, no consent) is kept and shown to the teacher.
class SyncService extends ChangeNotifier {
  SyncService(this.store, this._api);

  final SessionStore store;
  final ApiClient? Function() _api;

  bool _busy = false;
  bool get busy => _busy;

  SyncOutcome? lastOutcome;
  DateTime? lastSyncAt;
  int lastUploaded = 0;

  Future<SyncOutcome> syncNow() async {
    final api = _api();
    if (api == null) return lastOutcome = SyncOutcome.notConnected;
    if (_busy) return lastOutcome ?? SyncOutcome.done;
    _busy = true;
    lastUploaded = 0;
    notifyListeners();
    var outcome = SyncOutcome.done;
    try {
      for (final saved in store.waiting) {
        final capture = saved.capture;
        final files = <String, String>{
          for (final r in capture.readings)
            if (!kIsWeb && File(r.audioPath).existsSync())
              r.partName: r.audioPath,
        };
        try {
          await api.upload(
            'sessions',
            fields: {'session': jsonEncode(capture.toJson())},
            files: files,
          );
          await store.uploaded(capture.clientId);
          lastUploaded++;
        } on ApiException catch (e) {
          if (e.offline) {
            outcome = SyncOutcome.offline;
            break;
          }
          if (e.signedOut) {
            outcome = SyncOutcome.signInNeeded;
            break;
          }
          await store.refused(
            capture.clientId,
            e.message.isEmpty ? 'Refused (${e.status})' : e.message,
          );
        }
      }
    } finally {
      _busy = false;
      lastOutcome = outcome;
      lastSyncAt = DateTime.now();
      notifyListeners();
    }
    return outcome;
  }
}
