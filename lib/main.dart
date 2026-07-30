import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'parsers/sms_reader.dart';
import 'screens/dashboard_screen.dart';
import 'screens/onboarding_screen.dart';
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
            ? const DashboardScreen()
            : const OnboardingScreen(),
      ),
    );
  }
}

class SmsPermissionScreen extends StatefulWidget {
  const SmsPermissionScreen({super.key});

  @override
  State<SmsPermissionScreen> createState() =>
      _SmsPermissionScreenState();
}

class _SmsPermissionScreenState extends State<SmsPermissionScreen> {
  final SmsReader smsReader = SmsReader();

  String permissionStatus = 'SMS permission not requested yet';

  // --------------------------------------------------
  // REQUEST SMS PERMISSION
  // --------------------------------------------------

  Future<void> requestSmsPermission() async {
    PermissionStatus status = await Permission.sms.request();

    if (status.isGranted) {
      debugPrint('SMS Permission: GRANTED');

      setState(() {
        permissionStatus = 'SMS Permission Granted ✅';
      });
    } else if (status.isDenied) {
      debugPrint('SMS Permission: DENIED');

      setState(() {
        permissionStatus = 'SMS Permission Denied ❌';
      });
    } else if (status.isPermanentlyDenied) {
      debugPrint('SMS Permission: PERMANENTLY DENIED');

      setState(() {
        permissionStatus = 'SMS Permission Permanently Denied ❌';
      });
    } else {
      debugPrint('SMS Permission Status: $status');

      setState(() {
        permissionStatus = 'SMS Permission Status: $status';
      });
    }
  }

  // --------------------------------------------------
  // USER INTERFACE
  // --------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('SmartSpend AI'),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.sms_outlined,
                size: 80,
              ),

              const SizedBox(height: 24),

              const Text(
                'SMS Permission Test',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 16),

              Text(
                permissionStatus,
                textAlign: TextAlign.center,
              ),

              const SizedBox(height: 30),

              // Permission button
              ElevatedButton(
                onPressed: requestSmsPermission,
                child: const Text(
                  'Request SMS Permission',
                ),
              ),

              const SizedBox(height: 16),

              // SMS inbox button -> reads, parses, categorizes, saves to SQLite
              ElevatedButton(
                onPressed: () async {
                  await smsReader.printInboxMessages();
                },
                child: const Text(
                  'Read SMS & Save to SQLite',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
