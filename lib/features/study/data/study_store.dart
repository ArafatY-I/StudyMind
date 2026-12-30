import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../domain/study_models.dart';

/// Keeps one user's study data on this device.
class StudyStore {
  StudyStore(this.prefs, this.userId);

  final SharedPreferences prefs;
  final String userId;

  String get _key => 'study_$userId';

  StudyData load() {
    final raw = prefs.getString(_key);
    if (raw == null) return const StudyData();
    try {
      return StudyData.fromMap(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return const StudyData(); // Damaged data must not stop the app.
    }
  }

  Future<void> save(StudyData data) async {
    await prefs.setString(_key, jsonEncode(data.toMap()));
  }
}
