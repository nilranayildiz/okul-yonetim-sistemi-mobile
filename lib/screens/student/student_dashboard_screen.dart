import 'package:flutter/material.dart';

import '../../models/app_user.dart';
import '../../services/homework_notification_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/action_tile.dart';
import '../../widgets/app_shell.dart';
import '../../widgets/dashboard_showcase_card.dart';
import '../../widgets/premium_card.dart';
import 'student_homeworks_screen.dart';
import 'student_submissions_screen.dart';

class StudentDashboardScreen extends StatefulWidget {
  final AppUser user;

  const StudentDashboardScreen({super.key, required this.user});

  @override
  State<StudentDashboardScreen> createState() => _StudentDashboardScreenState();
}

class _StudentDashboardScreenState extends State<StudentDashboardScreen> {
  @override
  void initState() {
    super.initState();
    HomeworkNotificationService.instance.startForStudent(widget.user);
  }

  void _open(BuildContext context, Widget screen) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
  }

  @override
  Widget build(BuildContext context) {
    final subtitle =
        '${widget.user.adSoyad} • ${widget.user.sinifAd.isEmpty ? widget.user.girisNumarasi : widget.user.sinifAd}';

    return AppShell(
      user: widget.user,
      title: 'Öğrenci Paneli',
      subtitle: subtitle,
      child: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          const DashboardShowcaseCard(
            eyebrow: 'BİLDİRİM AKTİF',
            title: 'Ödev Takip Alanı',
            icon: Icons.notifications_active_outlined,
            accent: AppColors.accent,
            body:
                'Öğretmen yeni ödev verdiğinde telefonun üstünden bildirim gelir. Ödevleri görüntüleyebilir, teslim gönderebilir ve notlarını takip edebilirsin.',
            chips: ['Ödevlerim', 'Teslimler', 'Not takibi'],
          ),
          const SizedBox(height: 16),
          PremiumCard(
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
                  title: 'Ödevlerim',
                  subtitle: 'Sınıfına verilen ödevleri gör ve teslim et.',
                  onTap: () =>
                      _open(context, StudentHomeworksScreen(user: widget.user)),
                ),
                ActionTile(
                  icon: Icons.grade_outlined,
                  title: 'Teslimlerim ve Notlarım',
                  subtitle:
                      'Gönderdiğin ödevleri, puanları ve öğretmen yorumlarını gör.',
                  onTap: () => _open(
                    context,
                    StudentSubmissionsScreen(user: widget.user),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
