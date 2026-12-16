import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class WatchProgress {
  final String id;
  final String title;
  final String? poster;
  final String type; // 'movie' | 'series'
  final String? parentTitle;
  final int positionMs;
  final int durationMs;
  final DateTime updatedAt;

  WatchProgress({
    required this.id,
    required this.title,
    this.poster,
    required this.type,
    this.parentTitle,
    required this.positionMs,
    required this.durationMs,
    required this.updatedAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'poster': poster,
        'type': type,
        'parentTitle': parentTitle,
        'positionMs': positionMs,
        'durationMs': durationMs,
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory WatchProgress.fromJson(Map<String, dynamic> j) => WatchProgress(
        id: j['id'] as String,
        title: j['title'] as String,
        poster: j['poster'] as String?,
        type: j['type'] as String,
        parentTitle: j['parentTitle'] as String?,
        positionMs: j['positionMs'] as int,
        durationMs: j['durationMs'] as int,
        updatedAt: DateTime.parse(j['updatedAt'] as String),
      );

  double get percent =>
      durationMs <= 0 ? 0 : (positionMs / durationMs).clamp(0.0, 1.0);
  bool get isFinished => durationMs > 0 && percent >= 0.95;
}

class WatchProgressService {
  static const _key = 'watch_progress_v1';
  static const _maxItems = 20;

  static Future<List<WatchProgress>> getAll() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) return [];
    try {
      final list = json.decode(raw) as List;
      final items = list
          .map((e) => WatchProgress.fromJson(e as Map<String, dynamic>))
          .toList();
      items.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
      return items;
    } catch (_) {
      return [];
    }
  }

  static Future<WatchProgress?> getById(String id) async {
    for (final p in await getAll()) {
      if (p.id == id) return p;
    }
    return null;
  }

  static Future<void> save(WatchProgress progress) async {
    final all = await getAll();
    all.removeWhere((p) => p.id == progress.id);
    all.insert(0, progress);
    final trimmed = all.take(_maxItems).toList();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        _key, json.encode(trimmed.map((e) => e.toJson()).toList()));
  }

  static Future<void> remove(String id) async {
    final all = await getAll();
    all.removeWhere((p) => p.id == id);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        _key, json.encode(all.map((e) => e.toJson()).toList()));
  }
}
