import 'package:flutter/material.dart';

import '../models/app_user.dart';
import '../services/firebase_login_service.dart';
import '../theme/app_theme.dart';
import '../widgets/premium_background.dart';
import 'admin/admin_dashboard_screen.dart';
import 'login_screen.dart';
import 'parent/parent_dashboard_screen.dart';
import 'student/student_dashboard_screen.dart';
import 'teacher/teacher_dashboard_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _boot();
  }

  Future<void> _boot() async {
    await Future.delayed(const Duration(milliseconds: 900));

    final user = await FirebaseLoginService.instance.getSavedUser();

    if (!mounted) return;

    if (user == null) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );
      return;
    }

    _goByRole(user);
  }

  void _goByRole(AppUser user) {
    Widget screen;

    if (user.isAdmin) {
      screen = AdminDashboardScreen(user: user);
    } else if (user.isTeacher) {
      screen = TeacherDashboardScreen(user: user);
    } else if (user.isStudent) {
      screen = StudentDashboardScreen(user: user);
    } else if (user.isParent) {
      screen = ParentDashboardScreen(user: user);
    } else {
      screen = const LoginScreen();
    }

    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => screen),
    );
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: PremiumBackground(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _SplashLogo(),
              SizedBox(height: 24),
              CircularProgressIndicator(color: AppColors.primary3),
              SizedBox(height: 18),
              Text(
                'Okul Yönetim Sistemi açılıyor...',
                style: TextStyle(
                  color: AppColors.textSoft,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SplashLogo extends StatelessWidget {
  const _SplashLogo();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 92,
      height: 92,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(32),
        gradient: const LinearGradient(
          colors: [
            AppColors.primary3,
            AppColors.primary,
            AppColors.primary2,
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.35),
            blurRadius: 36,
            offset: const Offset(0, 20),
          ),
        ],
      ),
      alignment: Alignment.center,
      child: const Text(
        'OYS',
        style: TextStyle(
          fontSize: 28,
          fontWeight: FontWeight.w900,
          color: Colors.white,
          letterSpacing: 1,
        ),
      ),
    );
  }
}