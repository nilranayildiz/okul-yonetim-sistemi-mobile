import 'package:flutter/material.dart';

import '../models/app_user.dart';
import '../services/firebase_login_service.dart';
import '../theme/app_theme.dart';
import '../widgets/premium_background.dart';
import '../widgets/premium_card.dart';
import 'forgot_password_screen.dart';
import 'admin/admin_dashboard_screen.dart';
import 'parent/parent_dashboard_screen.dart';
import 'student/student_dashboard_screen.dart';
import 'teacher/teacher_dashboard_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _loginController = TextEditingController();
  final _passwordController = TextEditingController();
  final _roleController = PageController(viewportFraction: 0.84);

  final List<_RoleCardData> _roles = const [
    _RoleCardData(
      role: 'ADMIN',
      title: 'Yönetici',
      shortTitle: 'Admin',
      subtitle: 'Kullanıcı, sınıf, ders, atama ve rapor yönetimi.',
      hint: 'admin',
      icon: Icons.admin_panel_settings_outlined,
      accent: AppColors.primary3,
      metric: 'Tam Yetki',
    ),
    _RoleCardData(
      role: 'OGRETMEN',
      title: 'Öğretmen',
      shortTitle: 'Öğretmen',
      subtitle: 'Ödev akışı, teslim kontrolü ve değerlendirme ekranları.',
      hint: 'Öğretmen numarası',
      icon: Icons.assignment_ind_outlined,
      accent: AppColors.primary,
      metric: 'Akademik',
    ),
    _RoleCardData(
      role: 'OGRENCI',
      title: 'Öğrenci',
      shortTitle: 'Öğrenci',
      subtitle: 'Ödev listesi, teslim ekranı, not ve geri bildirim takibi.',
      hint: 'Okul numarası',
      icon: Icons.school_outlined,
      accent: AppColors.primary3,
      metric: 'Kişisel',
    ),
    _RoleCardData(
      role: 'VELI',
      title: 'Veli',
      shortTitle: 'Veli',
      subtitle: 'Öğrencinin ödev, teslim ve başarı durumunu izleme.',
      hint: 'veli-öğrenciNo',
      icon: Icons.family_restroom_outlined,
      accent: AppColors.accent,
      metric: 'Takip',
    ),
  ];

  int _selectedRoleIndex = 0;
  bool _hidePassword = true;
  bool _loading = false;
  bool _rememberMe = false;

  _RoleCardData get _selectedRole => _roles[_selectedRoleIndex];

  @override
  void dispose() {
    _loginController.dispose();
    _passwordController.dispose();
    _roleController.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    FocusScope.of(context).unfocus();

    setState(() => _loading = true);

    try {
      final user = await FirebaseLoginService.instance.login(
        girisNumarasi: _loginController.text,
        sifre: _passwordController.text,
        rememberMe: _rememberMe,
      );

      if (!mounted || user == null) return;

      if (user.rol != _selectedRole.role) {
        _showLoginError();
        return;
      }

      _goByRole(user);
    } catch (e) {
      if (!mounted) return;
      _showLoginError();
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  void _showLoginError() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Giriş bilgileri hatalı. Lütfen tekrar deneyin.'),
        backgroundColor: AppColors.danger,
      ),
    );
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
      _showLoginError();
      return;
    }

    Navigator.of(
      context,
    ).pushReplacement(MaterialPageRoute(builder: (_) => screen));
  }

  void _openForgotPassword() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const ForgotPasswordScreen()));
  }

  void _clearLoginFields() {
    _loginController.clear();
    _passwordController.clear();
    _hidePassword = true;
  }

  void _setSelectedRole(int index, {bool animate = false}) {
    if (index == _selectedRoleIndex) return;

    setState(() {
      _selectedRoleIndex = index;
      _clearLoginFields();
    });

    if (animate) {
      _roleController.animateToPage(
        index,
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: PremiumBackground(
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth >= 960;

              return Center(
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(
                    isWide ? 28 : 16,
                    16,
                    isWide ? 28 : 16,
                    16,
                  ),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1220),
                    child: isWide ? _wideLayout() : _mobileLayout(),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _wideLayout() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(flex: 7, child: _identityPanel(compact: false)),
        const SizedBox(width: 18),
        Expanded(flex: 5, child: _loginPanel()),
      ],
    );
  }

  Widget _mobileLayout() {
    return Column(
      children: [
        _identityPanel(compact: true),
        const SizedBox(height: 14),
        _loginPanel(),
      ],
    );
  }

  Widget _identityPanel({required bool compact}) {
    return PremiumCard(
      padding: EdgeInsets.all(compact ? 16 : 24),
      radius: 8,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _brandHeader(compact: compact),
          SizedBox(height: compact ? 18 : 30),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Rolünü seç, panele geç',
                  style: TextStyle(
                    color: Colors.white,
                    height: 1.05,
                    fontSize: compact ? 30 : 46,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              if (!compact) const SizedBox(width: 18),
              if (!compact) _StatusTile(role: _selectedRole),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Kartı kaydır veya dokun. Seçilen role göre giriş alanı hazır olur.',
            style: TextStyle(
              color: AppColors.textSoft.withValues(alpha: 0.82),
              height: 1.55,
              fontSize: compact ? 13 : 15,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 20),
          _rolePager(compact: compact),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(child: _roleDots()),
              _SwipeHint(accent: _selectedRole.accent),
            ],
          ),
        ],
      ),
    );
  }

  Widget _brandHeader({required bool compact}) {
    return Row(
      children: [
        Container(
          width: compact ? 52 : 60,
          height: compact ? 52 : 60,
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
                blurRadius: 24,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          alignment: Alignment.center,
          child: const Text(
            'OYS',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w900,
              fontSize: 19,
            ),
          ),
        ),
        const SizedBox(width: 13),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Okul Yönetim Sistemi',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: 18,
                ),
              ),
              SizedBox(height: 3),
              Text(
                'Firebase tabanlı mobil operasyon',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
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

  Widget _rolePager({required bool compact}) {
    return SizedBox(
      height: compact ? 214 : 244,
      child: PageView.builder(
        controller: _roleController,
        itemCount: _roles.length,
        onPageChanged: (index) => _setSelectedRole(index),
        itemBuilder: (context, index) {
          final role = _roles[index];

          return AnimatedBuilder(
            animation: _roleController,
            builder: (context, child) {
              var page = _selectedRoleIndex.toDouble();
              if (_roleController.hasClients && _roleController.page != null) {
                page = _roleController.page!;
              }

              final distance = (page - index).abs().clamp(0.0, 1.0);
              final scale = 1 - (distance * 0.055);
              final opacity = 1 - (distance * 0.20);

              return Opacity(
                opacity: opacity,
                child: Transform.scale(scale: scale, child: child),
              );
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: _RolePreviewCard(
                data: role,
                selected: index == _selectedRoleIndex,
                onTap: () => _setSelectedRole(index, animate: true),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _roleDots() {
    return Row(
      children: [
        for (int i = 0; i < _roles.length; i++)
          AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            width: i == _selectedRoleIndex ? 30 : 8,
            height: 8,
            margin: const EdgeInsets.only(right: 6),
            decoration: BoxDecoration(
              color: i == _selectedRoleIndex
                  ? _selectedRole.accent
                  : Colors.white.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(8),
            ),
          ),
      ],
    );
  }

  Widget _loginPanel() {
    return PremiumCard(
      padding: const EdgeInsets.all(22),
      radius: 8,
      selected: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _LoginPanelHeader(role: _selectedRole),
          const SizedBox(height: 22),
          TextField(
            controller: _loginController,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              labelText: 'Giriş numarası',
              hintText: _selectedRole.hint,
              prefixIcon: const Icon(Icons.badge_outlined),
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _passwordController,
            obscureText: _hidePassword,
            onSubmitted: (_) => _loading ? null : _login(),
            decoration: InputDecoration(
              labelText: 'Şifre',
              hintText: 'Şifrenizi yazın',
              prefixIcon: const Icon(Icons.lock_outline),
              suffixIcon: IconButton(
                tooltip: _hidePassword ? 'Şifreyi göster' : 'Şifreyi gizle',
                onPressed: () {
                  setState(() => _hidePassword = !_hidePassword);
                },
                icon: Icon(
                  _hidePassword
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: _loading ? null : _openForgotPassword,
              icon: const Icon(Icons.key_outlined, size: 18),
              label: const Text('Sifremi unuttum'),
            ),
          ),
          const SizedBox(height: 16),
          _RememberMeTile(
            value: _rememberMe,
            accent: _selectedRole.accent,
            onChanged: (value) {
              setState(() => _rememberMe = value);
            },
          ),
          const SizedBox(height: 12),
          _SecurityStrip(accent: _selectedRole.accent),
          const SizedBox(height: 18),
          SizedBox(
            height: 54,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                gradient: LinearGradient(
                  colors: [
                    AppColors.primary2,
                    AppColors.primary,
                    _selectedRole.accent.withValues(alpha: 0.82),
                  ],
                ),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.26),
                    blurRadius: 22,
                    offset: const Offset(0, 12),
                  ),
                ],
              ),
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                ),
                onPressed: _loading ? null : _login,
                icon: _loading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.4,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.login),
                label: Text('${_selectedRole.shortTitle} paneline gir'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LoginPanelHeader extends StatelessWidget {
  final _RoleCardData role;

  const _LoginPanelHeader({required this.role});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            color: role.accent.withValues(alpha: 0.14),
            border: Border.all(color: role.accent.withValues(alpha: 0.34)),
          ),
          child: Icon(role.icon, color: role.accent),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${role.title} girişi',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: 24,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                role.metric,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: role.accent,
                  fontWeight: FontWeight.w900,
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

class _RolePreviewCard extends StatelessWidget {
  final _RoleCardData data;
  final bool selected;
  final VoidCallback onTap;

  const _RolePreviewCard({
    required this.data,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return PremiumCard(
      selected: selected,
      onTap: onTap,
      padding: const EdgeInsets.all(16),
      radius: 8,
      child: Stack(
        children: [
          Positioned(
            right: -18,
            top: -20,
            child: Icon(
              data.icon,
              size: 124,
              color: data.accent.withValues(alpha: 0.055),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 50,
                    height: 50,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      color: data.accent.withValues(
                        alpha: selected ? 0.22 : 0.12,
                      ),
                      border: Border.all(
                        color: data.accent.withValues(
                          alpha: selected ? 0.52 : 0.20,
                        ),
                      ),
                    ),
                    child: Icon(data.icon, color: data.accent),
                  ),
                  const Spacer(),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: selected
                          ? data.accent.withValues(alpha: 0.16)
                          : Colors.white.withValues(alpha: 0.05),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: selected
                            ? data.accent.withValues(alpha: 0.30)
                            : Colors.white.withValues(alpha: 0.08),
                      ),
                    ),
                    child: Text(
                      data.metric,
                      style: TextStyle(
                        color: selected ? data.accent : AppColors.muted,
                        fontWeight: FontWeight.w900,
                        fontSize: 11,
                      ),
                    ),
                  ),
                ],
              ),
              const Spacer(),
              Text(
                data.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: 25,
                ),
              ),
              const SizedBox(height: 7),
              Text(
                data.subtitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.muted,
                  fontWeight: FontWeight.w600,
                  height: 1.45,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 14),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: selected ? 1 : 0.35,
                  minHeight: 5,
                  backgroundColor: Colors.white.withValues(alpha: 0.08),
                  valueColor: AlwaysStoppedAnimation<Color>(data.accent),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SecurityStrip extends StatelessWidget {
  final Color accent;

  const _SecurityStrip({required this.accent});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.052),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.white.withValues(alpha: 0.10)),
      ),
      child: Row(
        children: [
          Icon(Icons.shield_outlined, color: accent, size: 20),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'Güvenli oturum doğrulaması aktif.',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: AppColors.muted,
                fontWeight: FontWeight.w800,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RememberMeTile extends StatelessWidget {
  final bool value;
  final Color accent;
  final ValueChanged<bool> onChanged;

  const _RememberMeTile({
    required this.value,
    required this.accent,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () => onChanged(!value),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: value
                ? accent.withValues(alpha: 0.12)
                : Colors.white.withValues(alpha: 0.050),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: value
                  ? accent.withValues(alpha: 0.30)
                  : Colors.white.withValues(alpha: 0.10),
            ),
          ),
          child: Row(
            children: [
              Checkbox(
                value: value,
                activeColor: accent,
                checkColor: AppColors.background,
                side: BorderSide(color: accent.withValues(alpha: 0.65)),
                onChanged: (checked) => onChanged(checked ?? false),
              ),
              const SizedBox(width: 6),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Beni hatırla',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: 13,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Uygulama yeniden açılınca bu panelden devam et.',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: AppColors.muted,
                        fontWeight: FontWeight.w600,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusTile extends StatelessWidget {
  final _RoleCardData role;

  const _StatusTile({required this.role});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 164,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.055),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: role.accent.withValues(alpha: 0.24)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.auto_awesome_outlined, color: role.accent, size: 22),
          const SizedBox(height: 12),
          Text(
            role.shortTitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w900,
              fontSize: 18,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            role.metric,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: role.accent,
              fontWeight: FontWeight.w900,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

class _SwipeHint extends StatelessWidget {
  final Color accent;

  const _SwipeHint({required this.accent});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        color: accent.withValues(alpha: 0.11),
        border: Border.all(color: accent.withValues(alpha: 0.20)),
      ),
      child: Icon(Icons.swipe, color: accent, size: 18),
    );
  }
}

class _RoleCardData {
  final String role;
  final String title;
  final String shortTitle;
  final String subtitle;
  final String hint;
  final IconData icon;
  final Color accent;
  final String metric;

  const _RoleCardData({
    required this.role,
    required this.title,
    required this.shortTitle,
    required this.subtitle,
    required this.hint,
    required this.icon,
    required this.accent,
    required this.metric,
  });
}
