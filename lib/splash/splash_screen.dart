import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_jewelix_/email%20verification/email_verification.dart';
import 'package:flutter_jewelix_/navigation/main_navigation_screen.dart';
import 'package:flutter_jewelix_/services/api_service.dart';
import 'package:flutter_jewelix_/services/session_manager.dart';
import 'package:flutter_jewelix_/welcome%20screen/welcome_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    );

    _scaleAnimation = Tween<double>(
      begin: 0.5,
      end: 1.0,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.easeOutBack,
      ),
    );

    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.easeIn,
      ),
    );

    _controller.forward();
    _bootstrapSession();
  }

  Future<void> _bootstrapSession() async {
    await SessionManager.instance.init();

    bool hasValidSession = false;
    bool isEmailVerified = true;
    String? unverifiedEmail;
    final delayFuture = Future.delayed(const Duration(seconds: 3));

    if (SessionManager.instance.isLoggedIn) {
      try {
        final data = await ApiService.instance.getMe();
        final user = data['user'] as Map<String, dynamic>?;
        hasValidSession = true;
        isEmailVerified = (user?['isEmailVerified'] as bool?) ?? true;
        unverifiedEmail = user?['email'] as String?;
      } catch (_) {
        await SessionManager.instance.clearSession();
        hasValidSession = false;
      }
    }

    await delayFuture;
    if (!mounted) return;

    Widget targetScreen;
    if (!hasValidSession) {
      targetScreen = const WelcomeScreen();
    } else if (!isEmailVerified) {
      targetScreen = EmailVerificationScreen(email: unverifiedEmail);
    } else {
      targetScreen = const MainNavigationScreen();
    }

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => targetScreen),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF191A20),
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF191A20),
              Color(0xFF101827),
              Color(0xFF191A20),
            ],
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ScaleTransition(
              scale: _scaleAnimation,
              child: FadeTransition(
                opacity: _fadeAnimation,
                child: Container(
                  height: 85,
                  width: 85,
                  decoration: BoxDecoration(
                    color: const Color(0xFF003FAD),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.blue.withValues(alpha: 0.35),
                        blurRadius: 25,
                        spreadRadius: 3,
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.diamond,
                    color: Colors.white,
                    size: 48,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 25),
            FadeTransition(
              opacity: _fadeAnimation,
              child: const Text(
                "CaratLens",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 30,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.2,
                ),
              ),
            ),
            const SizedBox(height: 7),
            const Text(
              "ASSAY VAULT",
              style: TextStyle(
                color: Colors.white70,
                fontSize: 11,
                letterSpacing: 3,
              ),
            ),
            const SizedBox(height: 45),
            const SizedBox(
              width: 100,
              child: LinearProgressIndicator(
                backgroundColor: Color(0xFF383B48),
                valueColor: AlwaysStoppedAnimation<Color>(
                  Color(0xFF477BFF),
                ),
                minHeight: 3,
              ),
            ),
            const SizedBox(height: 15),
            const Text(
              "AI JEWELLERY IDENTIFICATION",
              style: TextStyle(
                color: Colors.white54,
                fontSize: 9,
                letterSpacing: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
