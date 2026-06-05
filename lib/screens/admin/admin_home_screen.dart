import 'package:flutter/material.dart';

import '../../models/app_user.dart';
import '../../services/firestore_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_shell.dart';
import '../../widgets/premium_card.dart';
import 'admin_assignments_screen.dart';
import 'admin_classes_screen.dart';
import 'admin_lessons_screen.dart';
import 'admin_password_requests_screen.dart';
import 'admin_reports_screen.dart';
import 'admin_users_screen.dart';

class AdminHomeScreen extends StatefulWidget {
  final AppUser user;

  const AdminHomeScreen({super.key, required this.user});

  @override
  State<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends State<AdminHomeScreen> {
  final _service = FirestoreService.instance;
  final _pageController = PageController();

  bool _loading = true;
  int _index = 0;

  int users = 0;
  int classes = 0;
  int lessons = 0;
  int assignments = 0;
  int homeworks = 0;
  int submissions = 0;
  int passwordRequests = 0;

  int get _totalRecords =>
      users +
      classes +
      lessons +
      assignments +
      homeworks +
      submissions +
      passwordRequests;

  @override
  void initState() {
    super.initState();
    _loadCounts();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _loadCounts() async {
    setState(() => _loading = true);

    try {
      final result = await Future.wait([
        _service.getAll('users'),
        _service.getAll('classes'),
        _service.getAll('lessons'),
        _service.getAll('teacher_assignments'),
        _service.getAll('homeworks'),
        _service.getAll('submissions'),
        _service.getAll('password_requests'),
      ]);

      if (!mounted) return;

      final userDocs = result[0].where((doc) {
        return (doc.data()['rol'] ?? '').toString() != 'ADMIN';
      }).toList();

      setState(() {
        users = userDocs.length;
        classes = result[1].length;
        lessons = result[2].length;
        assignments = result[3].length;
        homeworks = result[4].length;
        submissions = result[5].length;
        passwordRequests = result[6].length;
      });
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  void _goTo(int index) {
    final target = index.clamp(0, 6);

    setState(() => _index = target);

    if (!_pageController.hasClients) return;

    _pageController.animateToPage(
      target,
      duration: const Duration(milliseconds: 360),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      _dashboardPage(),
      AdminUsersScreen(user: widget.user, showBack: false, showLogout: true),
      AdminClassesScreen(user: widget.user, showBack: false, showLogout: true),
      AdminLessonsScreen(user: widget.user, showBack: false, showLogout: true),
      AdminAssignmentsScreen(
        user: widget.user,
        showBack: false,
        showLogout: true,
      ),
      AdminReportsScreen(user: widget.user, showBack: false, showLogout: true),
      AdminPasswordRequestsScreen(
        user: widget.user,
        showBack: false,
        showLogout: true,
      ),
    ];

    return PopScope(
      canPop: _index == 0,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && _index != 0) {
          _goTo(0);
        }
      },
      child: Scaffold(
        body: PageView(
          controller: _pageController,
          onPageChanged: (value) {
            setState(() => _index = value);
            if (value == 0) {
              _loadCounts();
            }
          },
          children: pages,
        ),
        bottomNavigationBar: Container(
          decoration: BoxDecoration(
            color: AppColors.card.withValues(alpha: 0.98),
            border: Border(
              top: BorderSide(
                color: AppColors.primary3.withValues(alpha: 0.14),
              ),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.42),
                blurRadius: 26,
                offset: const Offset(0, -12),
              ),
            ],
          ),
          child: NavigationBar(
            selectedIndex: _index,
            onDestinationSelected: _goTo,
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.dashboard_outlined),
                selectedIcon: Icon(Icons.dashboard),
                label: 'Panel',
              ),
              NavigationDestination(
                icon: Icon(Icons.people_alt_outlined),
                selectedIcon: Icon(Icons.people_alt),
                label: 'Kullanıcı',
              ),
              NavigationDestination(
                icon: Icon(Icons.school_outlined),
                selectedIcon: Icon(Icons.school),
                label: 'Sınıf',
              ),
              NavigationDestination(
                icon: Icon(Icons.menu_book_outlined),
                selectedIcon: Icon(Icons.menu_book),
                label: 'Ders',
              ),
              NavigationDestination(
                icon: Icon(Icons.assignment_ind_outlined),
                selectedIcon: Icon(Icons.assignment_ind),
                label: 'Atama',
              ),
              NavigationDestination(
                icon: Icon(Icons.analytics_outlined),
                selectedIcon: Icon(Icons.analytics),
                label: 'Rapor',
              ),
              NavigationDestination(
                icon: Icon(Icons.key_outlined),
                selectedIcon: Icon(Icons.key),
                label: 'Sifre',
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _dashboardPage() {
    return AppShell(
      user: widget.user,
      title: 'Admin Paneli',
      subtitle: '${widget.user.adSoyad} • Yönetim merkezi',
      child: RefreshIndicator(
        color: AppColors.primary3,
        onRefresh: _loadCounts,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 18),
          children: [
            _HeroCard(
              name: widget.user.adSoyad,
              totalRecords: _totalRecords,
              activeFlows: assignments + homeworks + submissions,
              loading: _loading,
            ),
            const SizedBox(height: 14),
            _SectionHeader(
              title: 'Sistem Nabzı',
              subtitle: 'Kayıt, ders ve teslim akışı',
              icon: Icons.monitor_heart_outlined,
              accent: AppColors.primary3,
            ),
            const SizedBox(height: 10),
            _loading
                ? const _DashboardLoading()
                : _MetricGrid(items: _metrics()),
            const SizedBox(height: 14),
            _OpsSummaryCard(
              totalRecords: _totalRecords,
              activeFlows: assignments + homeworks + submissions,
              users: users,
              loading: _loading,
            ),
            const SizedBox(height: 14),
            _ModuleGrid(items: _modules()),
          ],
        ),
      ),
    );
  }

  List<_MetricData> _metrics() {
    return [
      _MetricData(
        title: 'Kullanıcı',
        value: users.toString(),
        subtitle: 'aktif hesap havuzu',
        icon: Icons.people_alt_outlined,
        accent: AppColors.primary3,
      ),
      _MetricData(
        title: 'Sınıf',
        value: classes.toString(),
        subtitle: 'tanımlı sınıf',
        icon: Icons.school_outlined,
        accent: AppColors.accent,
      ),
      _MetricData(
        title: 'Ders',
        value: lessons.toString(),
        subtitle: 'müfredat kaydı',
        icon: Icons.menu_book_outlined,
        accent: AppColors.success,
      ),
      _MetricData(
        title: 'Atama',
        value: assignments.toString(),
        subtitle: 'öğretmen eşleşmesi',
        icon: Icons.assignment_ind_outlined,
        accent: AppColors.warning,
      ),
      _MetricData(
        title: 'Ödev',
        value: homeworks.toString(),
        subtitle: 'yayında görev',
        icon: Icons.task_alt_outlined,
        accent: AppColors.primary,
      ),
      _MetricData(
        title: 'Teslim',
        value: submissions.toString(),
        subtitle: 'öğrenci gönderimi',
        icon: Icons.upload_file_outlined,
        accent: AppColors.danger,
      ),
      _MetricData(
        title: 'Sifre',
        value: passwordRequests.toString(),
        subtitle: 'yenileme talebi',
        icon: Icons.key_outlined,
        accent: AppColors.primary3,
      ),
    ];
  }

  List<_ModuleData> _modules() {
    return [
      _ModuleData(
        title: 'Kullanıcı Yönetimi',
        subtitle: 'Admin, öğretmen, öğrenci ve veli hesaplarını düzenle.',
        icon: Icons.people_alt_outlined,
        accent: AppColors.primary3,
        onTap: () => _goTo(1),
      ),
      _ModuleData(
        title: 'Sınıf Organizasyonu',
        subtitle: 'Sınıfları ekle, durumlarını takip et ve güncelle.',
        icon: Icons.school_outlined,
        accent: AppColors.accent,
        onTap: () => _goTo(2),
      ),
      _ModuleData(
        title: 'Ders Kataloğu',
        subtitle: 'Ders kayıtlarını temiz ve düzenli şekilde yönet.',
        icon: Icons.menu_book_outlined,
        accent: AppColors.success,
        onTap: () => _goTo(3),
      ),
      _ModuleData(
        title: 'Ders Atamaları',
        subtitle: 'Öğretmen, sınıf ve ders bağlantılarını kur.',
        icon: Icons.assignment_ind_outlined,
        accent: AppColors.warning,
        onTap: () => _goTo(4),
      ),
      _ModuleData(
        title: 'Rapor Merkezi',
        subtitle: 'Teslim, puan ve genel performans özetlerini incele.',
        icon: Icons.analytics_outlined,
        accent: AppColors.primary,
        onTap: () => _goTo(5),
      ),
      _ModuleData(
        title: 'Sifre Talepleri',
        subtitle: 'Sifre yenileme kodlarini onayla, reddet ve takip et.',
        icon: Icons.key_outlined,
        accent: AppColors.primary3,
        onTap: () => _goTo(6),
      ),
    ];
  }
}

class _HeroCard extends StatelessWidget {
  final String name;
  final int totalRecords;
  final int activeFlows;
  final bool loading;

  const _HeroCard({
    required this.name,
    required this.totalRecords,
    required this.activeFlows,
    required this.loading,
  });

  @override
  Widget build(BuildContext context) {
    return PremiumCard(
      selected: true,
      padding: const EdgeInsets.all(20),
      child: Stack(
        children: [
          Positioned(
            right: -34,
            top: -36,
            child: Icon(
              Icons.radar_outlined,
              size: 176,
              color: Colors.white.withValues(alpha: 0.045),
            ),
          ),
          Positioned(
            right: 12,
            bottom: 10,
            child: Container(
              width: 84,
              height: 84,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: AppColors.primary3.withValues(alpha: 0.14),
                ),
              ),
              child: Center(
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.primary.withValues(alpha: 0.18),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: 0.26),
                        blurRadius: 24,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const _SignalChip(
                    label: 'CANLI YÖNETİM',
                    icon: Icons.bolt_outlined,
                    accent: AppColors.accent,
                  ),
                  const Spacer(),
                  _SignalChip(
                    label: loading ? 'SENKRON' : 'HAZIR',
                    icon: loading ? Icons.sync : Icons.verified_outlined,
                    accent: loading ? AppColors.warning : AppColors.success,
                  ),
                ],
              ),
              const SizedBox(height: 18),
              const Text(
                'Mobil Komuta Merkezi',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 32,
                  fontWeight: FontWeight.w900,
                  height: 1.05,
                ),
              ),
              const SizedBox(height: 9),
              Text(
                '${name.isEmpty ? 'Admin' : name}, okul operasyonunun tüm temel kayıtları tek panelde hazır.',
                style: TextStyle(
                  color: AppColors.textSoft.withValues(alpha: 0.84),
                  height: 1.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: _HeroStat(
                      label: 'Toplam',
                      value: loading ? '...' : totalRecords.toString(),
                      icon: Icons.dataset_outlined,
                      accent: AppColors.primary3,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _HeroStat(
                      label: 'Akış',
                      value: loading ? '...' : activeFlows.toString(),
                      icon: Icons.hub_outlined,
                      accent: AppColors.accent,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SignalChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color accent;

  const _SignalChip({
    required this.label,
    required this.icon,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: accent.withValues(alpha: 0.24)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: accent, size: 16),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: accent,
              fontWeight: FontWeight.w900,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color accent;

  const _SectionHeader({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: accent.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: accent.withValues(alpha: 0.22)),
          ),
          child: Icon(icon, color: accent, size: 21),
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
                  fontSize: 20,
                ),
              ),
              const SizedBox(height: 2),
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
            ],
          ),
        ),
      ],
    );
  }
}

class _HeroStat extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color accent;

  const _HeroStat({
    required this.label,
    required this.value,
    required this.icon,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.055),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: accent.withValues(alpha: 0.20)),
      ),
      child: Row(
        children: [
          Icon(icon, color: accent, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 18,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.muted,
                    fontWeight: FontWeight.w700,
                    fontSize: 11,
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

class _OpsSummaryCard extends StatelessWidget {
  final int totalRecords;
  final int activeFlows;
  final int users;
  final bool loading;

  const _OpsSummaryCard({
    required this.totalRecords,
    required this.activeFlows,
    required this.users,
    required this.loading,
  });

  @override
  Widget build(BuildContext context) {
    final total = loading ? '...' : totalRecords.toString();
    final flows = loading ? '...' : activeFlows.toString();
    final userText = loading ? '...' : users.toString();

    return PremiumCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _SectionHeader(
            title: 'Operasyon Özeti',
            subtitle: 'Panelin en yoğun alanları',
            icon: Icons.insights_outlined,
            accent: AppColors.accent,
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _SummaryBar(
                  label: 'Kayıt Gücü',
                  value: total,
                  percent: 0.92,
                  icon: Icons.storage_outlined,
                  accent: AppColors.primary3,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _SummaryBar(
                  label: 'Akış',
                  value: flows,
                  percent: 0.76,
                  icon: Icons.route_outlined,
                  accent: AppColors.accent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _SummaryStrip(
            icon: Icons.people_alt_outlined,
            label: 'Aktif hesap havuzu',
            value: userText,
          ),
        ],
      ),
    );
  }
}

class _SummaryBar extends StatelessWidget {
  final String label;
  final String value;
  final double percent;
  final IconData icon;
  final Color accent;

  const _SummaryBar({
    required this.label,
    required this.value,
    required this.percent,
    required this.icon,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.052),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: accent.withValues(alpha: 0.18)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: accent, size: 19),
              const Spacer(),
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: 18,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: percent,
              minHeight: 7,
              backgroundColor: Colors.white.withValues(alpha: 0.07),
              valueColor: AlwaysStoppedAnimation<Color>(accent),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.muted,
              fontWeight: FontWeight.w800,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryStrip extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _SummaryStrip({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.primary3.withValues(alpha: 0.14)),
      ),
      child: Row(
        children: [
          Icon(icon, color: AppColors.primary3, size: 21),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppColors.textSoft,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w900,
              fontSize: 17,
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricGrid extends StatelessWidget {
  final List<_MetricData> items;

  const _MetricGrid({required this.items});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 820
            ? 3
            : constraints.maxWidth >= 520
            ? 2
            : 2;

        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: items.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: constraints.maxWidth >= 820
                ? 1.48
                : constraints.maxWidth >= 520
                ? 1.24
                : 0.96,
          ),
          itemBuilder: (context, index) {
            final item = items[index];

            return PremiumCard(
              padding: const EdgeInsets.all(16),
              child: _MetricTile(item: item),
            );
          },
        );
      },
    );
  }
}

class _MetricTile extends StatelessWidget {
  final _MetricData item;

  const _MetricTile({required this.item});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned(
          right: -18,
          top: -18,
          child: Icon(
            item.icon,
            size: 86,
            color: item.accent.withValues(alpha: 0.06),
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: item.accent.withValues(alpha: 0.13),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: item.accent.withValues(alpha: 0.24)),
              ),
              child: Icon(item.icon, color: item.accent, size: 21),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 29,
                    fontWeight: FontWeight.w900,
                    height: 1,
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  item.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textSoft,
                    fontWeight: FontWeight.w900,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  item.subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.muted,
                    fontWeight: FontWeight.w700,
                    fontSize: 11,
                    height: 1.2,
                  ),
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }
}

class _ModuleGrid extends StatelessWidget {
  final List<_ModuleData> items;

  const _ModuleGrid({required this.items});

  @override
  Widget build(BuildContext context) {
    return PremiumCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _SectionHeader(
            title: 'Yönetim Modülleri',
            subtitle: 'Okul verisinin ana kontrol noktaları',
            icon: Icons.grid_view_outlined,
            accent: AppColors.primary3,
          ),
          const SizedBox(height: 14),
          for (var i = 0; i < items.length; i++)
            _ModuleTile(item: items[i], index: i + 1),
        ],
      ),
    );
  }
}

class _ModuleTile extends StatelessWidget {
  final _ModuleData item;
  final int index;

  const _ModuleTile({required this.item, required this.index});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: item.onTap,
          child: Container(
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  item.accent.withValues(alpha: 0.10),
                  Colors.white.withValues(alpha: 0.050),
                  Colors.white.withValues(alpha: 0.030),
                ],
              ),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: item.accent.withValues(alpha: 0.16)),
            ),
            child: Stack(
              children: [
                Positioned(
                  left: 0,
                  top: 8,
                  bottom: 8,
                  child: Container(
                    width: 3,
                    decoration: BoxDecoration(
                      color: item.accent,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                Row(
                  children: [
                    Container(
                      width: 50,
                      height: 50,
                      margin: const EdgeInsets.only(left: 8),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            item.accent.withValues(alpha: 0.26),
                            AppColors.primary.withValues(alpha: 0.11),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: item.accent.withValues(alpha: 0.26),
                        ),
                      ),
                      child: Icon(item.icon, color: item.accent),
                    ),
                    const SizedBox(width: 13),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  item.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w900,
                                    fontSize: 15,
                                  ),
                                ),
                              ),
                              Text(
                                index.toString().padLeft(2, '0'),
                                style: TextStyle(
                                  color: item.accent.withValues(alpha: 0.82),
                                  fontWeight: FontWeight.w900,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 5),
                          Text(
                            item.subtitle,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.muted,
                              fontWeight: FontWeight.w600,
                              height: 1.35,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.06),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(
                        Icons.chevron_right,
                        color: item.accent,
                        size: 22,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DashboardLoading extends StatelessWidget {
  const _DashboardLoading();

  @override
  Widget build(BuildContext context) {
    return const PremiumCard(
      padding: EdgeInsets.all(28),
      child: Center(
        child: CircularProgressIndicator(color: AppColors.primary3),
      ),
    );
  }
}

class _MetricData {
  final String title;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color accent;

  const _MetricData({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.accent,
  });
}

class _ModuleData {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color accent;
  final VoidCallback onTap;

  const _ModuleData({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.accent,
    required this.onTap,
  });
}
