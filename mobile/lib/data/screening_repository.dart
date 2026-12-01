import 'dart:convert';

import 'package:flutter/services.dart';

import '../core/models/models.dart';

/// Data access used by the UI. The frontend sprint runs on [MockScreeningRepository];
/// the real HTTP implementation follows docs/api-contract.yaml and replaces it
/// without UI changes.
abstract interface class ScreeningRepository {
  Future<ClassRoom> getClass(String classId);

  /// Latest result for a child, or null while it is still pending.
  Future<ScreeningResult?> getResult(String childId);
}

/// Serves sample data from `assets/mock/`. All names are invented sample data;
/// no real child data is ever stored in this repository.
class MockScreeningRepository implements ScreeningRepository {
  MockScreeningRepository({AssetBundle? bundle})
    : _bundle = bundle ?? rootBundle;

  final AssetBundle _bundle;

  static const Map<String, String> _classAssets = {
    'class-3b': 'assets/mock/class_3b.json',
  };

  static const String _resultsAsset = 'assets/mock/results_class_3b.json';

  Map<String, ScreeningResult>? _results;

  @override
  Future<ScreeningResult?> getResult(String childId) async {
    _results ??= parseResults(await _bundle.loadString(_resultsAsset));
    return _results![childId];
  }

  /// Parses a list of results in the API-contract shape, keyed by child.
  static Map<String, ScreeningResult> parseResults(String source) => {
    for (final r
        in (jsonDecode(source) as List<Object?>)
            .cast<Map<String, Object?>>()
            .map(ScreeningResult.fromJson))
      r.childId: r,
  };

  @override
  Future<ClassRoom> getClass(String classId) async {
    final path = _classAssets[classId];
    if (path == null) {
      throw ArgumentError.value(classId, 'classId', 'No mock data');
    }
    return parseClass(await _bundle.loadString(path));
  }

  /// Parses a class payload in the API-contract shape.
  static ClassRoom parseClass(String source) =>
      ClassRoom.fromJson(jsonDecode(source) as Map<String, Object?>);
}

/// Serves a class already held in memory. Used by widget tests (asset loading
/// is cached across tests and can hang inside the test clock) and demos.
class InMemoryScreeningRepository implements ScreeningRepository {
  InMemoryScreeningRepository(
    List<ClassRoom> classes, {
    Map<String, ScreeningResult> results = const {},
  }) : _classes = {for (final c in classes) c.id: c},
       _results = results;

  final Map<String, ClassRoom> _classes;
  final Map<String, ScreeningResult> _results;

  @override
  Future<ScreeningResult?> getResult(String childId) async =>
      _results[childId];

  @override
  Future<ClassRoom> getClass(String classId) async {
    final room = _classes[classId];
    if (room == null) {
      throw ArgumentError.value(classId, 'classId', 'No such class');
    }
    return room;
  }
}
