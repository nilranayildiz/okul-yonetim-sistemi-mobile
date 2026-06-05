import 'package:flutter/material.dart';

import '../../models/app_user.dart';
import '../../theme/app_theme.dart';
import '../../widgets/action_tile.dart';
import '../../widgets/app_shell.dart';
import '../../widgets/dashboard_showcase_card.dart';
import '../../widgets/premium_card.dart';
import 'parent_homeworks_screen.dart';
import 'parent_submissions_screen.dart';

class ParentDashboardScreen extends StatelessWidget {
  final AppUser user;

  const ParentDashboardScreen({super.key, required this.user});

  void _open(BuildContext context, Widget screen) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
  }

  @override
  Widget build(BuildContext context) {
    return AppShell(
      user: user,
      title: 'Veli Paneli',
      subtitle: user.ogrenciAd.isEmpty
          ? 'Öğrenci No: ${user.ogrenciNo}'
          : 'Öğrenci: ${user.ogrenciAd}',
      child: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          const DashboardShowcaseCard(
            eyebrow: 'VELİ TAKİP AKIŞI',
            title: 'Öğrenci Durum Merkezi',
            icon: Icons.family_restroom_outlined,
            accent: AppColors.primary3,
            body:
                'Çocuğunun verilen ödevlerini, teslim durumlarını, puanlarını ve öğretmen geri bildirimlerini görüntüleyebilirsin. Müdahale edemezsin.',
            chips: ['Ödev görünümü', 'Teslim durumu', 'Notlar'],
          ),
          const SizedBox(height: 16),
          PremiumCard(
            radius: 28,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'İşlemler',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 14),
                ActionTile(
                  icon: Icons.assignment_outlined,
                  title: 'Çocuğumun Ödevleri',
                  subtitle: 'Öğretmenlerin verdiği ödevleri görüntüle.',
                  onTap: () =>
                      _open(context, ParentHomeworksScreen(user: user)),
                ),
                ActionTile(
                  icon: Icons.grade_outlined,
                  title: 'Teslimler ve Notlar',
                  subtitle:
                      'Teslim durumlarını, puanları ve geri bildirimleri gör.',
                  onTap: () =>
                      _open(context, ParentSubmissionsScreen(user: user)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
