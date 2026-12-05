import 'package:flutter/material.dart';
import 'package:iptv_player/features/auth/screens/login_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(seconds: 3), () {
      if (mounted) {
        Navigator.pushReplacement(
            context, MaterialPageRoute(builder: (_) => const HomeScreen()));
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      body: Center(
        child: TweenAnimationBuilder(
          tween: Tween<double>(begin: 0.0, end: 1.0),
          duration: const Duration(seconds: 3),
          builder: (context, double value, child) {
            return Opacity(
              opacity: value,
              child: Container(
                decoration: BoxDecoration(boxShadow: [
                  BoxShadow(
                    color: Colors.deepOrange.withOpacity(value),
                    blurRadius: 40 * value,
                    spreadRadius: 10 * value,
                  )
                ]),
                child: const Text(
                  'SMP IPTV',
                  style: TextStyle(
                    fontSize: 60,
                    fontWeight: FontWeight.w900,
                    color: Colors.deepOrange,
                    letterSpacing: 4,
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
