import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../models/app_user.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_shell.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/premium_card.dart';

class AdminPasswordRequestsScreen extends StatelessWidget {
  final AppUser user;
  final bool showBack;
  final bool showLogout;

  const AdminPasswordRequestsScreen({
    super.key,
    required this.user,
    this.showBack = true,
    this.showLogout = false,
  });

  Future<void> _approve(BuildContext context, String id) async {
    final code = _createCode();
    final now = DateTime.now().toUtc().toIso8601String();

    await FirebaseFirestore.instance
        .collection('password_requests')
        .doc(id)
        .update({
          'durum': 'ONAYLANDI',
          'aktif_mi': true,
          'aktivasyon_kodu': code,
          'islem_tarihi': now,
          'updated_at': now,
        });

    if (!context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Talep onaylandi. Kod: $code'),
        backgroundColor: AppColors.success,
      ),
    );
  }

  Future<void> _reject(BuildContext context, String id) async {
    final now = DateTime.now().toUtc().toIso8601String();

    await FirebaseFirestore.instance
        .collection('password_requests')
        .doc(id)
        .update({
          'durum': 'REDDEDILDI',
          'aktif_mi': false,
          'aktivasyon_kodu': '',
          'islem_tarihi': now,
          'updated_at': now,
        });

    if (!context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Talep reddedildi.'),
        backgroundColor: AppColors.danger,
      ),
    );
  }

  String _createCode() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final random = Random.secure();

    return List.generate(10, (_) => chars[random.nextInt(chars.length)]).join();
  }

  @override
  Widget build(BuildContext context) {
    return AppShell(
      user: user,
      title: 'Sifre Talepleri',
      subtitle: 'Aktivasyon kodu olustur ve talepleri yonet',
      showLogout: showLogout,
      actions: [
        if (showBack) ...[
          IconButton.filledTonal(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.arrow_back),
          ),
          const SizedBox(width: 8),
        ],
      ],
      child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('password_requests')
            .orderBy('created_at', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Padding(
              padding: const EdgeInsets.all(18),
              child: EmptyState(
                icon: Icons.error_outline,
                title: 'Talepler yuklenemedi',
                message: snapshot.error.toString(),
              ),
            );
          }

          if (!snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.primary3),
            );
          }

          final docs = snapshot.data!.docs;

          if (docs.isEmpty) {
            return const Padding(
              padding: EdgeInsets.all(18),
              child: EmptyState(
                icon: Icons.key_outlined,
                title: 'Sifre talebi yok',
                message: 'Flutter veya webden gelen talepler burada gorunur.',
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 22),
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final doc = docs[index];
              return _RequestCard(
                id: doc.id,
                data: doc.data(),
                onApprove: () => _approve(context, doc.id),
                onReject: () => _reject(context, doc.id),
              );
            },
          );
        },
      ),
    );
  }
}

class _RequestCard extends StatelessWidget {
  final String id;
  final Map<String, dynamic> data;
  final VoidCallback onApprove;
  final VoidCallback onReject;

  const _RequestCard({
    required this.id,
    required this.data,
    required this.onApprove,
    required this.onReject,
  });

  bool get _canProcess => (data['durum'] ?? '').toString() == 'BEKLIYOR';

  @override
  Widget build(BuildContext context) {
    final name = (data['ad_soyad'] ?? '-').toString();
    final login = (data['giris_numarasi'] ?? '-').toString();
    final role = (data['rol'] ?? '-').toString();
    final status = (data['durum'] ?? '-').toString();
    final code = (data['aktivasyon_kodu'] ?? '').toString();

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: PremiumCard(
        padding: const EdgeInsets.all(16),
        selected: status == 'ONAYLANDI',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: AppColors.primary3.withValues(alpha: 0.22),
                    ),
                  ),
                  child: const Icon(
                    Icons.key_outlined,
                    color: AppColors.primary3,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w900,
                          fontSize: 17,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${_roleText(role)} - No: $login',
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
                _StatusPill(status: status),
              ],
            ),
            if (code.isNotEmpty) ...[
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.13),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: AppColors.primary3.withValues(alpha: 0.25),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.pin_outlined, color: AppColors.primary3),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                        'Aktivasyon Kodu',
                        style: TextStyle(
                          color: AppColors.textSoft,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    SelectableText(
                      code,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: 18,
                        letterSpacing: 0,
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      tooltip: 'Kodu kopyala',
                      onPressed: () => _copyCode(context, code),
                      icon: const Icon(Icons.copy_outlined),
                    ),
                  ],
                ),
              ),
            ],
            if (_canProcess) ...[
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: onReject,
                      icon: const Icon(Icons.close),
                      label: const Text('Reddet'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: onApprove,
                      icon: const Icon(Icons.check),
                      label: const Text('Onayla'),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _roleText(String role) {
    switch (role) {
      case 'OGRETMEN':
        return 'Ogretmen';
      case 'OGRENCI':
        return 'Ogrenci';
      case 'VELI':
        return 'Veli';
      default:
        return role;
    }
  }

  Future<void> _copyCode(BuildContext context, String code) async {
    await Clipboard.setData(ClipboardData(text: code));

    if (!context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Aktivasyon kodu kopyalandi.'),
        backgroundColor: AppColors.success,
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  final String status;

  const _StatusPill({required this.status});

  @override
  Widget build(BuildContext context) {
    final color = switch (status) {
      'BEKLIYOR' => AppColors.warning,
      'ONAYLANDI' => AppColors.success,
      'KULLANILDI' => AppColors.primary3,
      'REDDEDILDI' => AppColors.danger,
      _ => AppColors.muted,
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.24)),
      ),
      child: Text(
        status,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w900,
          fontSize: 10,
        ),
      ),
    );
  }
}
