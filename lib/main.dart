import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kDebugMode, kIsWeb, TargetPlatform;
import 'package:dpad/dpad.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:media_kit/media_kit.dart';
import 'package:iptv_player/features/splash/splash_screen.dart';
import 'package:iptv_player/features/epg/data/epg_xml_repository.dart';
import 'package:iptv_player/core/utils/tv_detector.dart';
import 'package:iptv_player/core/media/media_session_handler.dart';

late final AudioHandler audioHandler;

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(fileName: ".env");
  MediaKit.ensureInitialized();
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    await EpgXmlRepository.initializeBackgroundRefresh();
  }
  await TvDetector.detect();
  if (kDebugMode) {
    debugPrint('[TvDetector] isTv=${TvDetector.isTv}');
  }
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    try {
      audioHandler = await AudioService.init(
        builder: () => MediaSessionHandler(),
        config: const AudioServiceConfig(
          androidNotificationChannelId: 'com.smptv.iptv.audio',
          androidNotificationChannelName: 'SMP IPTV',
          androidNotificationOngoing: false,
          androidStopForegroundOnPause: false,
        ),
      );
    } catch (error, stackTrace) {
      debugPrint('AudioService initialization failed: $error');
      debugPrintStack(stackTrace: stackTrace);
      audioHandler = MediaSessionHandler();
    }
  } else {
    audioHandler = MediaSessionHandler();
  }
  runApp(const IPTVPlayerApp());
}

class IPTVPlayerApp extends StatelessWidget {
  const IPTVPlayerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Dpad(
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'SMP IPTV',
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFFFF6D1A),
            brightness: Brightness.dark,
          ).copyWith(
            primary: const Color(0xFFFF6D1A),
            secondary: const Color(0xFFFF8A00),
            surface: const Color(0xFF16110D),
            onSurface: const Color(0xFFF5F1EA),
            onSurfaceVariant: const Color(0xFFB9A995),
            outline: const Color(0xFF2A211C),
            primaryContainer: const Color(0xFF211A15),
            onPrimaryContainer: const Color(0xFFF5F1EA),
          ),
          scaffoldBackgroundColor: const Color(0xFF070503),
          appBarTheme: const AppBarTheme(
            backgroundColor: Color(0xFF16110D),
            elevation: 0,
            centerTitle: true,
            foregroundColor: Color(0xFFF5F1EA),
            iconTheme: IconThemeData(color: Color(0xFFFF8A00)),
            titleTextStyle: TextStyle(
              color: Color(0xFFF5F1EA),
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          bottomNavigationBarTheme: const BottomNavigationBarThemeData(
            backgroundColor: Color(0xFF16110D),
            selectedItemColor: Color(0xFFFF6D1A),
            unselectedItemColor: Color(0xFF7C6E61),
            type: BottomNavigationBarType.fixed,
          ),
          inputDecorationTheme: const InputDecorationTheme(
            filled: true,
            fillColor: Color(0xFF211A15),
            hintStyle: TextStyle(color: Color(0xFF7C6E61)),
            labelStyle: TextStyle(color: Color(0xFFB9A995)),
            enabledBorder: OutlineInputBorder(
              borderSide: BorderSide(color: Color(0xFF2A211C)),
            ),
            focusedBorder: OutlineInputBorder(
              borderSide: BorderSide(color: Color(0xFFFF8A00)),
            ),
          ),
          dividerColor: const Color(0xFF2A211C),
          cardTheme: CardThemeData(
            color: const Color(0xFF16110D),
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: const BorderSide(color: Color(0xFF2A211C), width: 1),
            ),
          ),
        ),
        home: const SplashScreen(),
      ),
    );
  }
}
