import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'screens/onboarding_screen.dart';
import 'screens/startup_screen.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final preferences = await SharedPreferences.getInstance();
  final hasSeenOnboarding = preferences.getBool('hasSeenOnboarding') ?? false;
  runApp(SmartSpendApp(hasSeenOnboarding: hasSeenOnboarding));
}

class SmartSpendApp extends StatelessWidget {
  const SmartSpendApp({super.key, required this.hasSeenOnboarding});

  final bool hasSeenOnboarding;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: AppThemeMode.mode,
      builder: (context, mode, child) => MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'SmartSpend AI',
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode: mode,
        home: hasSeenOnboarding
            ? const StartupScreen()
            : const OnboardingScreen(),
      ),
    );
  }
}
