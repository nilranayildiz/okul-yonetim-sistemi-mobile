import 'package:flutter/material.dart';

import '../models/app_user.dart';
import '../screens/login_screen.dart';
import '../services/firebase_login_service.dart';
import '../services/homework_notification_service.dart';
import '../theme/app_theme.dart';
import 'premium_background.dart';

class AppShell extends StatelessWidget {
  final AppUser user;
  final String title;
  final String subtitle;
  final Widget child;
  final List<Widget> actions;
  final bool showLogout;

  const AppShell({
    super.key,
    required this.user,
    required this.title,
    required this.subtitle,
    required this.child,
    this.actions = const [],
    this.showLogout = true,
  });

  Future<void> _logout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.logout, color: AppColors.primary3),
              SizedBox(width: 10),
              Expanded(child: Text('Çıkış yapılsın mı?')),
            ],
          ),
          content: const Text(
            'Oturum kapatılacak ve giriş ekranına döneceksin.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Vazgeç'),
            ),
            FilledButton.icon(
              onPressed: () => Navigator.pop(context, true),
              icon: const Icon(Icons.check),
              label: const Text('Çıkış yap'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) return;

    await HomeworkNotificationService.instance.stop();
    await FirebaseLoginService.instance.logout();

    if (!context.mounted) return;

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  IconData get _roleIcon {
    switch (user.rol) {
      case 'ADMIN':
        return Icons.admin_panel_settings_outlined;
      case 'OGRETMEN':
        return Icons.school_outlined;
      case 'OGRENCI':
        return Icons.auto_stories_outlined;
      case 'VELI':
        return Icons.family_restroom_outlined;
      default:
        return Icons.person_outline;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: PremiumBackground(
        child: SafeArea(
          child: Column(
            children: [
              _ShellHeader(
                title: title,
                subtitle: subtitle,
                roleLabel: user.rolYazisi,
                roleIcon: _roleIcon,
                actions: [
                  ...actions,
                  if (showLogout)
                    IconButton(
                      tooltip: 'Çıkış yap',
                      onPressed: () => _logout(context),
                      icon: const Icon(Icons.logout),
                    ),
                ],
              ),
              Expanded(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border(
                      top: BorderSide(
                        color: Colors.white.withValues(alpha: 0.045),
                      ),
                    ),
                  ),
                  child: child,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ShellHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  final String roleLabel;
  final IconData roleIcon;
  final List<Widget> actions;

  const _ShellHeader({
    required this.title,
    required this.subtitle,
    required this.roleLabel,
    required this.roleIcon,
    required this.actions,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(14, 12, 14, 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.primary2.withValues(alpha: 0.30),
            AppColors.card2.withValues(alpha: 0.96),
            AppColors.surface.withValues(alpha: 0.90),
          ],
        ),
        border: Border.all(color: AppColors.primary3.withValues(alpha: 0.22)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.30),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.14),
            blurRadius: 28,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            child: Container(
              height: 2,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(999),
                gradient: LinearGradient(
                  colors: [
                    Colors.transparent,
                    AppColors.primary3.withValues(alpha: 0.78),
                    AppColors.accent.withValues(alpha: 0.38),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          Row(
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      AppColors.primary3,
                      AppColors.primary,
                      AppColors.primary2,
                    ],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.30),
                      blurRadius: 22,
                      offset: const Offset(0, 12),
                    ),
                  ],
                ),
                alignment: Alignment.center,
                child: Icon(roleIcon, color: Colors.white, size: 25),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: 21,
                        height: 1.05,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.13),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: AppColors.primary3.withValues(alpha: 0.20),
                          ),
                        ),
                        child: Text(
                          roleLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.primary3,
                            fontWeight: FontWeight.w900,
                            fontSize: 11,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Wrap(spacing: 8, children: actions),
            ],
          ),
        ],
      ),
    );
  }
}
