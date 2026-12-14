import 'dart:convert';

import '../../core/models/models.dart';
import '../../core/security/pin_service.dart';
import '../screening_repository.dart';
import 'api_client.dart';

/// The register and results from the school server. The last copy of each
/// class is kept (encrypted) so the register still opens without Wi-Fi.
class ApiScreeningRepository implements ScreeningRepository {
  ApiScreeningRepository(this.api, this._cache);

  final ApiClient api;
  final PinStore _cache;

  /// Where the last copy of a class is kept (also written at sign-in).
  static String cacheKey(String classId) => 'ilm_class_$classId';

  @override
  Future<ClassRoom> getClass(String classId) async {
    try {
      // Usually the first request after the app opens: the free server may
      // still be waking up, so wait as long as sign-in does.
      final json = await api.get('classes/$classId', ApiClient.wakeTimeout);
      await _cache.write(cacheKey(classId), jsonEncode(json));
      return ClassRoom.fromJson((json! as Map).cast<String, Object?>());
    } on ApiException catch (e) {
      if (!e.offline) rethrow;
      final cached = await _cache.read(cacheKey(classId));
      if (cached == null) rethrow;
      return ClassRoom.fromJson(
        (jsonDecode(cached) as Map).cast<String, Object?>(),
      );
    }
  }

  /// 200: the latest result; 204 (waiting for scoring) or 404: null.
  @override
  Future<ScreeningResult?> getResult(String childId) async {
    try {
      final json = await api.get('children/$childId/result');
      if (json == null) return null;
      return ScreeningResult.fromJson((json as Map).cast<String, Object?>());
    } on ApiException catch (e) {
      if (e.status == 404 || e.offline) return null;
      rethrow;
    }
  }
}
