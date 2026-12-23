import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:workmanager/workmanager.dart';

import '../../../services/xtream_service.dart';
import 'epg_models.dart';
import 'epg_xml_parser.dart';

export 'epg_models.dart';

class EpgXmlRepository {
  static String _normalizeChannelName(String name) {
    return name
        .toLowerCase()
        .trim()
        .replaceAll(
          RegExp(r'\s+(fhd|uhd|hd|sd|4k)$'),
          '',
        )
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  static const Duration refreshInterval = Duration(minutes: 15);
  static const String backgroundTaskName = 'refresh-full-xmltv';
  static const String _backgroundTaskUniqueName = 'full-xmltv-refresh';
  static const String _cacheFileName = 'xmltv_cache.xml';

  static Map<String, List<EpgProgramItem>>? _cacheEpg;
  static Map<String, String> _channelMap = {};
  static DateTime? _lastSuccessfulRefresh;
  static DateTime? _lastRefreshAttempt;
  static DateTime? _cacheFileModified;
  static Timer? _refreshTimer;
  static Future<bool>? _activeRefresh;
  static bool _periodicCheckInProgress = false;
  static final StreamController<void> _updates =
      StreamController<void>.broadcast();

  static void clearCache() {
    _cacheEpg = null;
    _channelMap = {};
  }

  Stream<void> get updates => _updates.stream;

  static Future<void> initializeBackgroundRefresh() async {
    await Workmanager().initialize(epgBackgroundCallbackDispatcher);
    await Workmanager().registerPeriodicTask(
      _backgroundTaskUniqueName,
      backgroundTaskName,
      frequency: refreshInterval,
      initialDelay: refreshInterval,
      constraints: Constraints(networkType: NetworkType.connected),
    );
  }

  Future<bool> loadEpg({bool forceRefresh = false}) async {
    await _loadPersistedCacheIfNewer();
    _startRefreshTimer();

    final hasCache = _cacheEpg?.isNotEmpty ?? false;
    if (!forceRefresh && hasCache && !_isRefreshDue()) {
      return true;
    }

    final refreshed = await refreshEpg();
    return refreshed || (!forceRefresh && hasCache);
  }

  static Future<bool> refreshEpg() {
    final activeRefresh = _activeRefresh;
    if (activeRefresh != null) return activeRefresh;

    final refresh = _downloadAndCacheEpg();
    _activeRefresh = refresh;
    return refresh.whenComplete(() {
      _activeRefresh = null;
    });
  }

  static Future<bool> _downloadAndCacheEpg() async {
    _lastRefreshAttempt = DateTime.now();
    try {
      final prefs = await SharedPreferences.getInstance();
      final server = prefs.getString('server') ?? prefs.getString('url') ?? '';
      final username = prefs.getString('username') ?? '';
      final password = prefs.getString('password') ?? '';
      if (server.isEmpty || username.isEmpty || password.isEmpty) {
        throw StateError('Xtream credentials are not configured');
      }

      final xml = await XtreamService.getFullXmltv(
        server: server,
        username: username,
        password: password,
      );
      final parsed = EpgXmlParser.parse(xml);
      if (parsed.epgByChannelName.isEmpty ||
          parsed.epgByChannelName.values
              .every((programs) => programs.isEmpty)) {
        throw const FormatException('XMLTV response contains no programmes');
      }

      _cacheFileModified = await _writeCache(xml);
      _cacheEpg = parsed.epgByChannelName;
      _channelMap = parsed.channelNameById;
      _lastSuccessfulRefresh = _cacheFileModified ?? DateTime.now();
      _updates.add(null);
      return true;
    } catch (error, stackTrace) {
      debugPrint('Failed to refresh XMLTV: $error\n$stackTrace');
      return false;
    }
  }

  static Future<DateTime?> _writeCache(String xml) async {
    if (kIsWeb) return null;
    final cacheFile = await _cacheFile();
    final temporaryFile = File(
      '${cacheFile.path}.${DateTime.now().microsecondsSinceEpoch}.tmp',
    );
    await temporaryFile.writeAsString(xml, flush: true);
    await temporaryFile.rename(cacheFile.path);
    return cacheFile.lastModified();
  }

  static Future<File> _cacheFile() async {
    final directory = await getApplicationSupportDirectory();
    return File(
      '${directory.path}${Platform.pathSeparator}$_cacheFileName',
    );
  }

  static Future<bool> _loadPersistedCacheIfNewer() async {
    if (kIsWeb) return false;
    try {
      final cacheFile = await _cacheFile();
      if (!await cacheFile.exists()) return false;

      final modified = await cacheFile.lastModified();
      if (_cacheFileModified != null &&
          !modified.isAfter(_cacheFileModified!)) {
        return false;
      }

      final xml = await cacheFile.readAsString();
      final parsed = EpgXmlParser.parse(xml);
      if (parsed.epgByChannelName.isEmpty ||
          parsed.epgByChannelName.values
              .every((programs) => programs.isEmpty)) {
        throw const FormatException('Cached XMLTV contains no programmes');
      }

      _cacheEpg = parsed.epgByChannelName;
      _channelMap = parsed.channelNameById;
      _cacheFileModified = modified;
      _lastSuccessfulRefresh = modified;
      _updates.add(null);
      return true;
    } catch (error, stackTrace) {
      debugPrint('Failed to load cached XMLTV: $error\n$stackTrace');
      return false;
    }
  }

  static bool _isRefreshDue() {
    final lastAttempt = _lastRefreshAttempt;
    final lastRefresh = _lastSuccessfulRefresh;
    final lastActivity = lastRefresh == null ||
            (lastAttempt != null && lastAttempt.isAfter(lastRefresh))
        ? lastAttempt
        : lastRefresh;
    return lastActivity == null ||
        DateTime.now().difference(lastActivity) >= refreshInterval;
  }

  static void _startRefreshTimer() {
    _refreshTimer ??= Timer.periodic(
      const Duration(minutes: 1),
      (_) => _checkForRefresh(),
    );
  }

  static Future<void> _checkForRefresh() async {
    if (_periodicCheckInProgress) return;
    _periodicCheckInProgress = true;
    try {
      await _loadPersistedCacheIfNewer();
      if (_isRefreshDue()) {
        await refreshEpg();
      }
    } finally {
      _periodicCheckInProgress = false;
    }
  }

  List<EpgProgramItem> getProgramsForChannel({
    String? epgChannelId,
    String? channelName,
  }) {
    if (_cacheEpg == null) return [];

    if (epgChannelId != null && epgChannelId.isNotEmpty) {
      final key = _channelMap[epgChannelId.toLowerCase()];
      if (key != null && _cacheEpg!.containsKey(key)) {
        return _cacheEpg![key]!;
      }
    }

    if (channelName != null && channelName.trim().isNotEmpty) {
      final key = channelName.toLowerCase().trim();

      // Primeiro tenta correspondência exata.
      if (_cacheEpg!.containsKey(key)) {
        return _cacheEpg![key]!;
      }

      // Depois tenta correspondência normalizada.
      final normalizedName = _normalizeChannelName(channelName);

      final matches = _cacheEpg!.entries.where((entry) {
        return _normalizeChannelName(entry.key) == normalizedName;
      }).toList();

      // Evita associar programação ao canal errado.
      if (matches.length == 1) {
        return matches.first.value;
      }
    }

    return [];
  }

  EpgProgramItem? getCurrentProgram({
    String? epgChannelId,
    String? channelName,
  }) {
    final programs = getProgramsForChannel(
      epgChannelId: epgChannelId,
      channelName: channelName,
    );
    if (programs.isEmpty) return null;

    for (final program in programs) {
      if (program.isCurrent) return program;
    }
    return null;
  }
}

@pragma('vm:entry-point')
void epgBackgroundCallbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    if (task != EpgXmlRepository.backgroundTaskName) return false;
    return EpgXmlRepository.refreshEpg();
  });
}
