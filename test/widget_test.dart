import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_jewelix_/navigation/main_navigation_screen.dart';
import 'package:flutter_jewelix_/welcome%20screen/welcome_screen.dart';

void main() {
  testWidgets('WelcomeScreen displays primary actions',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: WelcomeScreen()));

    expect(find.text('Welcome to CaratLens'), findsOneWidget);
    expect(find.text('Get Started'), findsOneWidget);
    expect(find.text('Already have an account? Sign In'), findsOneWidget);
  });

  testWidgets('MainNavigationScreen switches between all four tabs',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: MainNavigationScreen()));

    // Initial tab: Dashboard
    expect(find.text('Home Dashboard'), findsOneWidget);
    expect(find.text('Identify & Catalog Piece'), findsOneWidget);
    expect(find.byType(BottomNavigationBar), findsOneWidget);

    // Tap Scan tab
    await tester.tap(find.text('Scan'));
    await tester.pump();
    expect(find.text('Scan & Identify'), findsOneWidget);
    expect(find.text('Scan with Macro Camera'), findsOneWidget);

    // Tap Low Stock tab
    await tester.tap(find.text('Low Stock'));
    await tester.pump();
    expect(find.text('Low Stock Overview'), findsWidgets);

    // Tap Recent tab
    await tester.tap(find.text('Recent'));
    await tester.pump();
    expect(find.text('Recently Added Jewellery'), findsOneWidget);
    expect(find.text('Recently Added'), findsOneWidget);

    // Tap back to Dashboard tab
    await tester.tap(find.text('Dashboard'));
    await tester.pump();
    expect(find.text('Home Dashboard'), findsOneWidget);
  });
}
