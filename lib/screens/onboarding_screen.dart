import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'dashboard_screen.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  bool _isStarting = false;

  Future<void> _getStarted() async {
    if (_isStarting) return;
    setState(() => _isStarting = true);

    final preferences = await SharedPreferences.getInstance();
    await preferences.setBool('hasSeenOnboarding', true);
    if (!mounted) return;

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const DashboardScreen()),
      (route) => false,
    );
  }

  Widget _circle(double size, Color color) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1B3A38),
      body: SafeArea(
        child: Stack(
          children: [
            // Loose overlapping circles make the decorative top collage.
            Positioned(top: -135, left: -35, child: _circle(330, const Color(0xFFD4FF5C))),
            Positioned(top: 100, left: 48, child: _circle(292, const Color(0xFFC9BFEA))),
            Positioned(top: 38, right: 38, child: _circle(92, const Color(0xFFD4FF5C))),
            Positioned(
              top: 118,
              right: 68,
              child: Transform.rotate(
                angle: math.pi / 4,
                child: Container(width: 32, height: 32, color: const Color(0xFFD4FF5C)),
              ),
            ),
            Positioned(
              left: 30,
              right: 30,
              bottom: 34,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Track every rupee,\neffortlessly',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 32,
                      height: 1.08,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.6,
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Automatic expense tracking from your SMS, powered by AI',
                    style: TextStyle(color: Color(0xFFD1DCDB), fontSize: 15, height: 1.35),
                  ),
                  const SizedBox(height: 30),
                  TextButton(
                    onPressed: _isStarting ? null : _getStarted,
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.white,
                      padding: EdgeInsets.zero,
                      minimumSize: const Size(0, 38),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _isStarting ? 'Starting...' : 'Get started',
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 7),
                        Container(width: 88, height: 3, color: const Color(0xFFD4FF5C)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
