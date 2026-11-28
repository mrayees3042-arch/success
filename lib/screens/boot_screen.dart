import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:success/main.dart';
import 'package:success/providers/theme_provider.dart';
import 'package:success/screens/onboarding_screen.dart';
import 'package:success/screens/username_sync_screen.dart';
import 'package:success/services/app_open_service.dart';

class BootScreen extends StatefulWidget {
  const BootScreen({super.key});

  @override
  State<BootScreen> createState() => _BootScreenState();
}

class _BootScreenState extends State<BootScreen> {
  @override
  void initState() {
    super.initState();
    // Record app launch event without sound or loading animation
    AppOpenService.recordAppOpen();

    // Fast-path routing directly after first frame
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkRoute();
    });
  }

  Future<void> _checkRoute() async {
    final prefs = await SharedPreferences.getInstance();
    final name = prefs.getString('user_name');
    final firstBootCompleted = prefs.getBool('first_boot_completed') ?? false;
    final hasUserSavedData = (name != null && name.trim().isNotEmpty) ||
        prefs.containsKey('user_dob') ||
        prefs.containsKey('life_plan_goals') ||
        prefs.containsKey('bluetooth_last_backup_at');
    final isConfigured = firstBootCompleted || hasUserSavedData;

    if (!mounted) return;

    // If username is not set, prompt for username and cloud sync immediately
    if (name == null || name.trim().isEmpty) {
      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          pageBuilder: (_, __, ___) => const UsernameSyncScreen(isInitialSetup: true),
          transitionDuration: Duration.zero,
        ),
      );
      return;
    }

    // If configured, enter MainScreen immediately without delay
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (_, __, ___) =>
            isConfigured ? const MainScreen() : const OnboardingScreen(),
        transitionDuration: Duration.zero,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final themeNotifier = Provider.of<ThemeNotifier>(context);
    final isDark = themeNotifier.isDark;
    final bgColor = isDark ? const Color(0xFF06060F) : const Color(0xFFF5F0E8);

    return Scaffold(
      backgroundColor: bgColor,
      body: const SizedBox.shrink(),
    );
  }
}
