import 'package:flutter/material.dart';
import 'package:flutter_jewelix_/login/login.dart';
import 'package:flutter_jewelix_/navigation/main_navigation_screen.dart';
import 'package:flutter_jewelix_/register/register.dart';
import 'package:flutter_jewelix_/services/session_manager.dart';
import 'package:flutter_jewelix_/splash/splash_screen.dart';
import 'package:flutter_jewelix_/welcome%20screen/welcome_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SessionManager.instance.init();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: const SplashScreen(),
      debugShowCheckedModeBanner: false,
      routes: {
        '/welcome': (_) => const WelcomeScreen(),
        '/login': (_) => const LoginScreen(),
        '/register': (_) => const RegistrationScreen(),
        '/main': (_) => const MainNavigationScreen(),
      },
    );
  }
}
