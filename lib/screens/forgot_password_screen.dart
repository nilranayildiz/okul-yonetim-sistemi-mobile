import 'package:flutter/material.dart';

import '../services/password_reset_service.dart';
import '../theme/app_theme.dart';
import '../widgets/premium_background.dart';
import '../widgets/premium_card.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _requestNameController = TextEditingController();
  final _requestLoginController = TextEditingController();
  final _codeLoginController = TextEditingController();
  final _codeController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _newPasswordRepeatController = TextEditingController();

  final List<_ResetRole> _roles = const [
    _ResetRole('OGRETMEN', 'Ogretmen', Icons.assignment_ind_outlined),
    _ResetRole('OGRENCI', 'Ogrenci', Icons.school_outlined),
    _ResetRole('VELI', 'Veli', Icons.family_restroom_outlined),
  ];

  int _selectedRoleIndex = 1;
  bool _requestLoading = false;
  bool _resetLoading = false;
  bool _hidePassword = true;
  PasswordResetRequest? _approvedRequest;

  _ResetRole get _selectedRole => _roles[_selectedRoleIndex];

  @override
  void dispose() {
    _requestNameController.dispose();
    _requestLoginController.dispose();
    _codeLoginController.dispose();
    _codeController.dispose();
    _newPasswordController.dispose();
    _newPasswordRepeatController.dispose();
    super.dispose();
  }

  Future<void> _sendRequest() async {
    FocusScope.of(context).unfocus();

    setState(() => _requestLoading = true);

    try {
      await PasswordResetService.instance.createRequest(
        rol: _selectedRole.role,
        adSoyad: _requestNameController.text,
        girisNumarasi: _requestLoginController.text,
      );

      if (!mounted) return;

      _codeLoginController.text = _requestLoginController.text.trim();
      _showMessage('Talebiniz yonetici paneline gonderildi.', success: true);
    } catch (e) {
      if (!mounted) return;
      _showMessage(_cleanError(e));
    } finally {
      if (mounted) {
        setState(() => _requestLoading = false);
      }
    }
  }

  Future<void> _checkCode() async {
    FocusScope.of(context).unfocus();

    setState(() {
      _resetLoading = true;
      _approvedRequest = null;
    });

    try {
      final request = await PasswordResetService.instance.findApprovedRequest(
        girisNumarasi: _codeLoginController.text,
        aktivasyonKodu: _codeController.text,
      );

      if (!mounted) return;

      if (request == null) {
        _showMessage('Aktivasyon kodu hatali veya henuz onaylanmadi.');
        return;
      }

      setState(() => _approvedRequest = request);
      _showMessage('Kod dogrulandi. Yeni sifrenizi olusturun.', success: true);
    } catch (e) {
      if (!mounted) return;
      _showMessage(_cleanError(e));
    } finally {
      if (mounted) {
        setState(() => _resetLoading = false);
      }
    }
  }

  Future<void> _changePassword() async {
    FocusScope.of(context).unfocus();

    final request = _approvedRequest;
    final newPassword = _newPasswordController.text.trim();
    final repeat = _newPasswordRepeatController.text.trim();

    if (request == null) {
      _showMessage('Once aktivasyon kodunu dogrulayin.');
      return;
    }

    if (newPassword != repeat) {
      _showMessage('Girilen sifreler ayni degil.');
      return;
    }

    setState(() => _resetLoading = true);

    try {
      await PasswordResetService.instance.changePasswordWithCode(
        request: request,
        newPassword: newPassword,
      );

      if (!mounted) return;

      _showMessage(
        'Sifreniz guncellendi. Yeni sifrenizle giris yapabilirsiniz.',
        success: true,
      );
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      _showMessage(_cleanError(e));
    } finally {
      if (mounted) {
        setState(() => _resetLoading = false);
      }
    }
  }

  void _showMessage(String message, {bool success = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: success ? AppColors.success : AppColors.danger,
      ),
    );
  }

  String _cleanError(Object error) {
    return error.toString().replaceFirst('Exception: ', '');
  }

  void _changeRole(int index) {
    if (index == _selectedRoleIndex) return;

    setState(() {
      _selectedRoleIndex = index;
      _requestNameController.clear();
      _requestLoginController.clear();
      _codeLoginController.clear();
      _codeController.clear();
      _newPasswordController.clear();
      _newPasswordRepeatController.clear();
      _approvedRequest = null;
      _hidePassword = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: PremiumBackground(
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth >= 920;

              return SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  isWide ? 28 : 16,
                  16,
                  isWide ? 28 : 16,
                  16,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1080),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _topBar(),
                        const SizedBox(height: 16),
                        if (isWide)
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(child: _requestCard()),
                              const SizedBox(width: 16),
                              Expanded(child: _codeCard()),
                            ],
                          )
                        else
                          Column(
                            children: [
                              _requestCard(),
                              const SizedBox(height: 14),
                              _codeCard(),
                            ],
                          ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _topBar() {
    return Row(
      children: [
        IconButton(
          tooltip: 'Geri',
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.arrow_back),
        ),
        const SizedBox(width: 10),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Sifre Kurtarma',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                ),
              ),
              SizedBox(height: 3),
              Text(
                'Talep olustur, admin kodu onaylayinca yeni sifreni belirle.',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: AppColors.muted,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _requestCard() {
    return PremiumCard(
      radius: 8,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _sectionHeader(
            icon: Icons.outgoing_mail,
            title: 'Talep Gonder',
            subtitle: 'Bilgiler webdeki talep formu ile ayni kontrol edilir.',
          ),
          const SizedBox(height: 18),
          _roleSelector(),
          const SizedBox(height: 14),
          TextField(
            controller: _requestNameController,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'Ad soyad',
              hintText: 'Sistemdeki ad soyad',
              prefixIcon: Icon(Icons.person_outline),
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _requestLoginController,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _requestLoading ? null : _sendRequest(),
            decoration: const InputDecoration(
              labelText: 'Giris numarasi',
              hintText: 'Okul, ogretmen veya veli numarasi',
              prefixIcon: Icon(Icons.badge_outlined),
            ),
          ),
          const SizedBox(height: 18),
          ElevatedButton.icon(
            onPressed: _requestLoading ? null : _sendRequest,
            icon: _requestLoading
                ? const SizedBox(
                    width: 19,
                    height: 19,
                    child: CircularProgressIndicator(strokeWidth: 2.3),
                  )
                : const Icon(Icons.send_outlined),
            label: const Text('Talebi gonder'),
          ),
        ],
      ),
    );
  }

  Widget _codeCard() {
    final request = _approvedRequest;

    return PremiumCard(
      radius: 8,
      selected: request != null,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _sectionHeader(
            icon: Icons.key_outlined,
            title: 'Kod ile Sifre Degistir',
            subtitle: 'Kod sadece sifre basariyla degisince pasife duser.',
          ),
          const SizedBox(height: 18),
          TextField(
            controller: _codeLoginController,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'Giris numarasi',
              hintText: 'Talep edilen kullanici numarasi',
              prefixIcon: Icon(Icons.badge_outlined),
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _codeController,
            textInputAction: TextInputAction.done,
            textCapitalization: TextCapitalization.characters,
            onSubmitted: (_) => _resetLoading ? null : _checkCode(),
            decoration: InputDecoration(
              labelText: 'Aktivasyon kodu',
              hintText: 'Admin panelindeki kod',
              prefixIcon: const Icon(Icons.pin_outlined),
              suffixIcon: IconButton(
                tooltip: 'Kodu kontrol et',
                onPressed: _resetLoading ? null : _checkCode,
                icon: const Icon(Icons.check_circle_outline),
              ),
            ),
          ),
          const SizedBox(height: 14),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 180),
            child: request == null
                ? _waitingInfo()
                : _newPasswordFields(request.adSoyad),
          ),
        ],
      ),
    );
  }

  Widget _newPasswordFields(String adSoyad) {
    return Column(
      key: const ValueKey('password-fields'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: AppColors.primary3.withValues(alpha: 0.22),
            ),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.verified_user_outlined,
                color: AppColors.primary3,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  adSoyad.isEmpty
                      ? 'Kod dogrulandi.'
                      : '$adSoyad icin kod dogrulandi.',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textSoft,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _newPasswordController,
          obscureText: _hidePassword,
          textInputAction: TextInputAction.next,
          decoration: InputDecoration(
            labelText: 'Yeni sifre',
            prefixIcon: const Icon(Icons.lock_outline),
            suffixIcon: IconButton(
              tooltip: _hidePassword ? 'Sifreyi goster' : 'Sifreyi gizle',
              onPressed: () => setState(() => _hidePassword = !_hidePassword),
              icon: Icon(
                _hidePassword
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _newPasswordRepeatController,
          obscureText: _hidePassword,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _resetLoading ? null : _changePassword(),
          decoration: const InputDecoration(
            labelText: 'Yeni sifre tekrar',
            prefixIcon: Icon(Icons.lock_reset_outlined),
          ),
        ),
        const SizedBox(height: 18),
        ElevatedButton.icon(
          onPressed: _resetLoading ? null : _changePassword,
          icon: _resetLoading
              ? const SizedBox(
                  width: 19,
                  height: 19,
                  child: CircularProgressIndicator(strokeWidth: 2.3),
                )
              : const Icon(Icons.save_outlined),
          label: const Text('Sifreyi guncelle'),
        ),
      ],
    );
  }

  Widget _waitingInfo() {
    return Container(
      key: const ValueKey('waiting-info'),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.052),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.white.withValues(alpha: 0.10)),
      ),
      child: const Row(
        children: [
          Icon(Icons.info_outline, color: AppColors.primary3),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Admin onayindan sonra verilen kodu girip yeni sifre alanlarini acabilirsiniz.',
              style: TextStyle(
                color: AppColors.muted,
                fontWeight: FontWeight.w700,
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _roleSelector() {
    return Row(
      children: [
        for (int i = 0; i < _roles.length; i++)
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(right: i == _roles.length - 1 ? 0 : 8),
              child: _RoleChip(
                role: _roles[i],
                selected: i == _selectedRoleIndex,
                onTap: () => _changeRole(i),
              ),
            ),
          ),
      ],
    );
  }

  Widget _sectionHeader({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Row(
      children: [
        Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: AppColors.primary3.withValues(alpha: 0.22),
            ),
          ),
          child: Icon(icon, color: AppColors.primary3),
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
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.muted,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _RoleChip extends StatelessWidget {
  final _ResetRole role;
  final bool selected;
  final VoidCallback onTap;

  const _RoleChip({
    required this.role,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Container(
          height: 46,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            color: selected
                ? AppColors.primary.withValues(alpha: 0.18)
                : Colors.white.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: selected
                  ? AppColors.primary3.withValues(alpha: 0.38)
                  : Colors.white.withValues(alpha: 0.10),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(role.icon, size: 18, color: AppColors.primary3),
              const SizedBox(width: 7),
              Flexible(
                child: Text(
                  role.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: selected ? Colors.white : AppColors.muted,
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ResetRole {
  final String role;
  final String label;
  final IconData icon;

  const _ResetRole(this.role, this.label, this.icon);
}
