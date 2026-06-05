import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../models/app_user.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_shell.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/premium_card.dart';
import 'admin_user_form_screen.dart';

class AdminUsersScreen extends StatefulWidget {
  final AppUser user;
  final bool showBack;
  final bool showLogout;

  const AdminUsersScreen({
    super.key,
    required this.user,
    this.showBack = true,
    this.showLogout = false,
  });

  @override
  State<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends State<AdminUsersScreen> {
  String search = '';
  String roleFilter = 'HEPSI';

  void _openForm({String? id, Map<String, dynamic>? data}) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AdminUserFormScreen(
          user: widget.user,
          userId: id,
          initialData: data,
        ),
      ),
    );
  }

  Future<void> _deleteUser(String id, String name) async {
    if (id == widget.user.id) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Kendi hesabını silemezsin.'),
          backgroundColor: AppColors.danger,
        ),
      );
      return;
    }

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: AppColors.surface,
          title: const Text('Kullanıcıyı sil'),
          content: Text('$name kullanıcısını silmek istediğine emin misin?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Vazgeç'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Sil'),
            ),
          ],
        );
      },
    );

    if (confirm != true) return;

    await FirebaseFirestore.instance.collection('users').doc(id).delete();

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Kullanıcı silindi.'),
        backgroundColor: AppColors.success,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppShell(
      user: widget.user,
      title: 'Kullanıcılar',
      subtitle: 'Kullanıcı ekle, düzenle ve sil',
      showLogout: widget.showLogout,
      actions: [
        if (widget.showBack) ...[
          IconButton.filledTonal(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.arrow_back),
          ),
          const SizedBox(width: 8),
        ],
        IconButton.filled(
          onPressed: () => _openForm(),
          icon: const Icon(Icons.add),
        ),
      ],
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(18),
            child: PremiumCard(
              radius: 26,
              child: Column(
                children: [
                  TextField(
                    onChanged: (value) =>
                        setState(() => search = value.trim().toLowerCase()),
                    decoration: const InputDecoration(
                      hintText: 'Ad, numara veya rol ara...',
                      prefixIcon: Icon(Icons.search),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _filterChip('HEPSI', 'Hepsi'),
                        _filterChip('OGRETMEN', 'Öğretmen'),
                        _filterChip('OGRENCI', 'Öğrenci'),
                        _filterChip('VELI', 'Veli'),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .collection('users')
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return _error(snapshot.error.toString());
                }

                if (!snapshot.hasData) {
                  return const Center(
                    child: CircularProgressIndicator(color: AppColors.primary3),
                  );
                }

                final docs = snapshot.data!.docs.where((doc) {
                  final data = doc.data();
                  final role = (data['rol'] ?? '').toString();

                  if (role == 'ADMIN') return false;
                  if (roleFilter != 'HEPSI' && role != roleFilter) {
                    return false;
                  }

                  if (search.isEmpty) return true;

                  final text = [
                    data['ad_soyad'],
                    data['giris_numarasi'],
                    data['okul_no'],
                    data['ogretmen_no'],
                    data['telefon'],
                    data['rol'],
                    data['sinif_ad'],
                    data['brans'],
                    data['ogrenci_no'],
                    data['ogrenci_ad'],
                  ].join(' ').toLowerCase();

                  return text.contains(search);
                }).toList();

                docs.sort((a, b) {
                  final an = (a.data()['ad_soyad'] ?? '').toString();
                  final bn = (b.data()['ad_soyad'] ?? '').toString();
                  return an.compareTo(bn);
                });

                if (docs.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.all(18),
                    child: EmptyState(
                      icon: Icons.people_alt_outlined,
                      title: 'Kullanıcı bulunamadı',
                      message: 'Arama veya filtreye uygun kullanıcı kaydı yok.',
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    final doc = docs[index];
                    final data = doc.data();

                    return _userCard(doc.id, data);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _filterChip(String value, String label) {
    final selected = roleFilter == value;

    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        selected: selected,
        label: Text(label),
        selectedColor: AppColors.primary.withValues(alpha: 0.30),
        backgroundColor: Colors.white.withValues(alpha: 0.06),
        labelStyle: TextStyle(
          color: selected ? Colors.white : AppColors.muted,
          fontWeight: FontWeight.w900,
        ),
        side: BorderSide(
          color: selected
              ? AppColors.primary3.withValues(alpha: 0.35)
              : Colors.white.withValues(alpha: 0.10),
        ),
        onSelected: (_) => setState(() => roleFilter = value),
      ),
    );
  }

  Widget _userCard(String id, Map<String, dynamic> data) {
    final role = (data['rol'] ?? '-').toString();
    final name = (data['ad_soyad'] ?? 'İsimsiz kullanıcı').toString();
    final login = (data['giris_numarasi'] ?? '-').toString();
    final phone = (data['telefon'] ?? '-').toString();
    final active = data['aktif_mi'] == null ? true : data['aktif_mi'] == true;
    final firstLetter = name.isNotEmpty
        ? name.substring(0, 1).toUpperCase()
        : 'K';

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: PremiumCard(
        radius: 24,
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              width: 54,
              height: 54,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(19),
                gradient: const LinearGradient(
                  colors: [
                    AppColors.primary3,
                    AppColors.primary,
                    AppColors.primary2,
                  ],
                ),
              ),
              alignment: Alignment.center,
              child: Text(
                firstLetter,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: 20,
                ),
              ),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    '${_roleText(role)} • No: $login',
                    style: const TextStyle(
                      color: AppColors.textSoft,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Telefon: ${phone.isEmpty ? '-' : phone}',
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                  ),
                  if ((data['sinif_ad'] ?? '').toString().isNotEmpty)
                    Text(
                      'Sınıf: ${data['sinif_ad']}',
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                    ),
                  if ((data['brans'] ?? '').toString().isNotEmpty)
                    Text(
                      'Branş: ${data['brans']}',
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                    ),
                  if (role == 'VELI')
                    Text(
                      'Öğrenci: ${(data['ogrenci_ad'] ?? data['ogrenci_no'] ?? '-')}',
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                    ),
                ],
              ),
            ),
            Column(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: active
                        ? AppColors.success.withValues(alpha: 0.14)
                        : AppColors.danger.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: active
                          ? AppColors.success.withValues(alpha: 0.28)
                          : AppColors.danger.withValues(alpha: 0.28),
                    ),
                  ),
                  child: Text(
                    active ? 'Aktif' : 'Pasif',
                    style: TextStyle(
                      color: active ? AppColors.success : AppColors.danger,
                      fontWeight: FontWeight.w900,
                      fontSize: 11,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      onPressed: () => _openForm(id: id, data: data),
                      icon: const Icon(
                        Icons.edit_outlined,
                        color: AppColors.primary3,
                      ),
                    ),
                    IconButton(
                      onPressed: () => _deleteUser(id, name),
                      icon: const Icon(
                        Icons.delete_outline,
                        color: AppColors.danger,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _error(String message) {
    return Padding(
      padding: const EdgeInsets.all(18),
      child: EmptyState(
        icon: Icons.error_outline,
        title: 'Kullanıcılar yüklenemedi',
        message: message,
      ),
    );
  }

  String _roleText(String role) {
    switch (role) {
      case 'ADMIN':
        return 'Yönetici';
      case 'OGRETMEN':
        return 'Öğretmen';
      case 'OGRENCI':
        return 'Öğrenci';
      case 'VELI':
        return 'Veli';
      default:
        return role;
    }
  }
}
