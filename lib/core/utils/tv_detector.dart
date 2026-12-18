import 'dart:io';
import 'package:device_info_plus/device_info_plus.dart';

class TvDetector {
  static bool? _cached;
  static Future<bool> detect() async {
    if (_cached != null) return _cached!;
    if (!Platform.isAndroid) {
      _cached = false;
      return false;
    }
    try {
      final info = await DeviceInfoPlugin().androidInfo;
      final features = info.systemFeatures;
      final hasLeanback = features.contains('android.software.leanback');
      final hasTouch = features.contains('android.hardware.touchscreen');
      _cached = hasLeanback || !hasTouch;
    } catch (_) {
      _cached = false;
    }
    return _cached!;
  }

  static bool get isTv => _cached ?? false;
}
