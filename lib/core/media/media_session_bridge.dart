import 'package:flutter/foundation.dart';

class MediaSessionBridge {
  static VoidCallback? onPlay;
  static VoidCallback? onPause;
  static VoidCallback? onNext;
  static VoidCallback? onPrevious;
  static void Function(Duration position)? onSeek;
  static VoidCallback? onStop;

  static void clear() {
    onPlay = null;
    onPause = null;
    onNext = null;
    onPrevious = null;
    onSeek = null;
    onStop = null;
  }
}
