import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lottie/lottie.dart';

import 'package:arrava_mobile/services/auth_service.dart';
import 'package:arrava_mobile/admin/admin_shell.dart';
import 'package:arrava_mobile/screens/dashboard_screen.dart';
import 'package:arrava_mobile/parent/parent_dashboard_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Timer _timeout;
  bool _finished = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this)
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed) _openLogin();
      });
    // Fallback timeout dipercepat ke 3 detik agar pengguna tidak menunggu lama
    _timeout = Timer(const Duration(seconds: 3), _openLogin);
  }

  Future<void> _openLogin() async {
    if (!mounted || _finished) return;
    _finished = true;
    _timeout.cancel();

    String? role;
    try {
      role = await AuthService.restoreRole().timeout(
        const Duration(seconds: 3),
        onTimeout: () => null,
      );
    } catch (_) {
      // A denied session returns to login while keeping its local token.
    }
    if (!mounted) return;

    final destination = switch (role) {
      'PERAN-ADMIN' || '1' => const AdminShell(),
      'PERAN-GURU' || '2' => const AdminShell(isTeacher: true),
      'PERAN-SISWA' || '3' => const DashboardScreen(),
      'PERAN-ORTU' || '4' => const ParentDashboardScreen(),
      _ => null,
    };
    if (destination == null) {
      Navigator.of(context).pushReplacementNamed('/login');
      return;
    }
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (_, _, _) => destination,
        transitionDuration: const Duration(milliseconds: 300),
        transitionsBuilder: (_, animation, _, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    );
  }

  @override
  void dispose() {
    _timeout.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
        systemNavigationBarColor: Colors.white,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: Colors.white,
        body: SizedBox.expand(
          child: Center(
            child: Lottie.asset(
              'assets/animations/splash.json',
              controller: _controller,
              repeat: false,
              width: MediaQuery.sizeOf(context).width,
              height: MediaQuery.sizeOf(context).width * 422 / 964,
              fit: BoxFit.contain,
              onLoaded: (composition) {
                if (!mounted || _finished) return;
                _controller
                  ..duration = composition.duration
                  ..forward();
              },
              errorBuilder: (context, error, stackTrace) {
                WidgetsBinding.instance.addPostFrameCallback(
                  (_) => _openLogin(),
                );
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Image.asset(
                      'assets/icon/appIconARRAVA.png',
                      width: 100,
                      height: 100,
                      errorBuilder: (context, error, stackTrace) => const Icon(
                        Icons.school_rounded,
                        size: 80,
                        color: Color(0xFF4F46E5),
                      ),
                    ),
                    const SizedBox(height: 24),
                    const SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: Color(0xFF4F46E5),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
