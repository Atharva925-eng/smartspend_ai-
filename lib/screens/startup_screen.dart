import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

import '../parsers/sms_reader.dart';
import 'dashboard_screen.dart';

class StartupScreen extends StatefulWidget {
  const StartupScreen({super.key});

  @override
  State<StartupScreen> createState() => _StartupScreenState();
}

class _StartupScreenState extends State<StartupScreen> {
  static const _teal = Color(0xFF1B3A38);
  static const _lime = Color(0xFFD4FF5C);

  final SmsReader _smsReader = SmsReader();
  String _loadingMessage = 'Initializing...';
  bool _isChecking = true;

  @override
  void initState() {
    super.initState();
    // Run the startup check after the widget tree is fully mounted.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkPermissionAndSync();
    });
  }

  /// Main flow coordinator
  Future<void> _checkPermissionAndSync() async {
    setState(() {
      _isChecking = true;
      _loadingMessage = 'Checking permissions...';
    });

    final status = await Permission.sms.status;

    if (status.isGranted) {
      // Permission already granted, proceed directly to SMS synchronization.
      await _syncSmsAndNavigate();
    } else {
      // Not granted (denied, restricted, or not requested yet). Show explanation card.
      if (!mounted) return;
      setState(() {
        _isChecking = false;
      });
      _showPermissionDialog();
    }
  }

  /// Requests SMS permission and handles response
  Future<void> _requestSmsPermission() async {
    Navigator.of(context).pop(); // Close the explainer dialog.
    
    setState(() {
      _isChecking = true;
      _loadingMessage = 'Requesting SMS access...';
    });

    final status = await Permission.sms.request();

    if (status.isGranted) {
      await _syncSmsAndNavigate();
    } else {
      // User denied permission. Navigate to Dashboard directly (data won't update).
      _navigateToDashboard();
    }
  }

  /// Runs the SMS sync in the background
  Future<void> _syncSmsAndNavigate() async {
    setState(() {
      _loadingMessage = 'Syncing your transactions...';
    });

    // Run the SMS reader sync logic
    await _smsReader.printInboxMessages();

    // Navigate to Dashboard
    _navigateToDashboard();
  }

  /// Performs transition navigation to Dashboard Screen
  void _navigateToDashboard() {
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const DashboardScreen()),
      (route) => false,
    );
  }

  /// Displays a modern popup card explaining the SMS requirement
  void _showPermissionDialog() {
    showDialog(
      context: context,
      barrierDismissible: false, // User must interact with buttons.
      builder: (context) {
        return Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          backgroundColor: Colors.white,
          elevation: 10,
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: _teal.withValues(alpha: 0.08),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.sms_rounded,
                    color: _teal,
                    size: 40,
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  'SMS Access Required',
                  style: TextStyle(
                    color: _teal,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'SmartSpend AI needs access to your SMS to automatically detect and analyze your bank transactions. We only read transaction alerts and never modify or send any messages.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Color(0xFF6E7D7B),
                    fontSize: 14,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: _requestSmsPermission,
                    style: FilledButton.styleFrom(
                      backgroundColor: _teal,
                      foregroundColor: _lime,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Allow access',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: TextButton(
                    onPressed: () {
                      Navigator.of(context).pop(); // Close dialog.
                      _navigateToDashboard(); // Navigate to Dashboard.
                    },
                    style: TextButton.styleFrom(
                      foregroundColor: const Color(0xFF8B9B98),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    child: const Text(
                      'Not now',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _teal,
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Logo/Brand presentation
              Container(
                width: 90,
                height: 90,
                decoration: BoxDecoration(
                  color: _lime,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.15),
                      blurRadius: 15,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.auto_awesome,
                  color: _teal,
                  size: 42,
                ),
              ),
              const SizedBox(height: 28),
              const Text(
                'SmartSpend AI',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 26,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 32),
              // Conditional loader / status message
              if (_isChecking) ...[
                const SizedBox(
                  width: 28,
                  height: 28,
                  child: CircularProgressIndicator(
                    strokeWidth: 3,
                    valueColor: AlwaysStoppedAnimation<Color>(_lime),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  _loadingMessage,
                  style: const TextStyle(
                    color: Color(0xFFD1DCDB),
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ] else ...[
                const Text(
                  'Permissions required to sync data.',
                  style: TextStyle(
                    color: Color(0xFF8B9B98),
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
