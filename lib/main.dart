import 'package:flutter/material.dart';
import 'package:flutter_jewelix_/login/login.dart';
import 'package:flutter_jewelix_/navigation/main_navigation_screen.dart';
import 'package:flutter_jewelix_/providers/auth_provider.dart';
import 'package:flutter_jewelix_/providers/dashboard_provider.dart';
import 'package:flutter_jewelix_/providers/jewellery_provider.dart';
import 'package:flutter_jewelix_/providers/profile_provider.dart';
import 'package:flutter_jewelix_/providers/scan_provider.dart';
import 'package:flutter_jewelix_/providers/stock_provider.dart';
import 'package:flutter_jewelix_/register/register.dart';
import 'package:flutter_jewelix_/services/session_manager.dart';
import 'package:flutter_jewelix_/splash/splash_screen.dart';
import 'package:flutter_jewelix_/theme/app_theme.dart';
import 'package:flutter_jewelix_/welcome%20screen/welcome_screen.dart';
import 'package:provider/provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SessionManager.instance.init();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => DashboardProvider()),
        ChangeNotifierProvider(create: (_) => JewelleryProvider()),
        ChangeNotifierProvider(create: (_) => StockProvider()),
        ChangeNotifierProvider(create: (_) => ProfileProvider()),
        ChangeNotifierProvider(create: (_) => ScanProvider()),
      ],
      child: MaterialApp(
        title: 'CaratLens',
        theme: AppTheme.buildTheme(),
        home: const SplashScreen(),
        debugShowCheckedModeBanner: false,
        routes: {
          '/welcome': (_) => const WelcomeScreen(),
          '/login': (_) => const LoginScreen(),
          '/register': (_) => const RegistrationScreen(),
          '/main': (_) => const MainNavigationScreen(),
        },
      ),
    );
  }
}
