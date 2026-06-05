import 'package:flutter/material.dart';

import '../../models/app_user.dart';
import '../../theme/app_theme.dart';
import '../../widgets/action_tile.dart';
import '../../widgets/app_shell.dart';
import '../../widgets/dashboard_showcase_card.dart';
import '../../widgets/premium_card.dart';
import 'teacher_homeworks_screen.dart';
import 'teacher_submissions_screen.dart';

class TeacherDashboardScreen extends StatelessWidget {
  final AppUser user;

  const TeacherDashboardScreen({super.key, required this.user});

  void _open(BuildContext context, Widget screen) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
  }

  @override
  Widget build(BuildContext context) {
    return AppShell(
      user: user,
      title: 'Öğretmen Paneli',
      subtitle: '${user.adSoyad} • ${user.girisNumarasi}',
      child: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          DashboardShowcaseCard(
            eyebrow: 'ÖĞRETMEN AKIŞI',
            title: 'Sınıf Operasyon Alanı',
            icon: Icons.school_outlined,
            accent: AppColors.primary3,
            body: user.brans.isEmpty
                ? 'Atandığın sınıf ve derslere ödev verebilir, teslimleri kontrol edebilirsin.'
                : '${user.brans} öğretmeni olarak atandığın sınıf ve derslere ödev verebilir, teslimleri kontrol edebilirsin.',
            chips: const ['Ödev yönetimi', 'Teslim kontrolü', 'Puanlama'],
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
                  icon: Icons.add_task_outlined,
                  title: 'Ödev Yönetimi',
                  subtitle:
                      'Yeni ödev ver, verdiğin ödevleri düzenle veya sil.',
                  onTap: () =>
                      _open(context, TeacherHomeworksScreen(user: user)),
                ),
                ActionTile(
                  icon: Icons.fact_check_outlined,
                  title: 'Gelen Teslimler',
                  subtitle:
                      'Öğrenci teslimlerini incele, puan ve geri bildirim ver.',
                  onTap: () =>
                      _open(context, TeacherSubmissionsScreen(user: user)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
