import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../models/app_user.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_shell.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/premium_card.dart';

class ParentHomeworksScreen extends StatelessWidget {
  final AppUser user;

  const ParentHomeworksScreen({
    super.key,
    required this.user,
  });

  DateTime? _parseDate(dynamic value) {
    if (value == null) return null;
    if (value is Timestamp) return value.toDate();
    return DateTime.tryParse(value.toString());
  }

  String _formatDate(dynamic value) {
    final date = _parseDate(value);
    if (date == null) return '-';
    return DateFormat('dd.MM.yyyy HH:mm', 'tr_TR').format(date);
  }

  @override
  Widget build(BuildContext context) {
    return AppShell(
      user: user,
      title: 'Çocuğumun Ödevleri',
      subtitle: user.ogrenciAd.isEmpty ? user.ogrenciNo : user.ogrenciAd,
      showLogout: false,
      actions: [
        IconButton.filledTonal(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.arrow_back),
        ),
      ],
      child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance.collection('homeworks').snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Padding(
              padding: const EdgeInsets.all(18),
              child: EmptyState(
                icon: Icons.error_outline,
                title: 'Ödevler yüklenemedi',
                message: snapshot.error.toString(),
              ),
            );
          }

          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator(color: AppColors.primary3));
          }

          final docs = snapshot.data!.docs.where((doc) {
            final data = doc.data();
            return (data['sinif_id'] ?? '') == user.sinifId;
          }).toList();

          docs.sort((a, b) {
            final ad = _parseDate(a.data()['son_teslim_tarihi'] ?? a.data()['created_at']) ?? DateTime(1900);
            final bd = _parseDate(b.data()['son_teslim_tarihi'] ?? b.data()['created_at']) ?? DateTime(1900);
            return ad.compareTo(bd);
          });

          if (docs.isEmpty) {
            return const Padding(
              padding: EdgeInsets.all(18),
              child: EmptyState(
                icon: Icons.assignment_outlined,
                title: 'Ödev yok',
                message: 'Çocuğunuzun sınıfına atanmış ödev bulunmuyor.',
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(18),
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final data = docs[index].data();

              final title = (data['baslik'] ?? data['odev_baslik'] ?? '-').toString();
              final lesson = (data['ders_ad'] ?? '-').toString();
              final teacher = (data['ogretmen_ad'] ?? '-').toString();
              final desc = (data['aciklama'] ?? '').toString();

              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: PremiumCard(
                  radius: 24,
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 19)),
                      const SizedBox(height: 6),
                      Text('$lesson • $teacher', style: const TextStyle(color: AppColors.textSoft, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 10),
                      Text(
                        desc.isEmpty ? 'Açıklama yok.' : desc,
                        maxLines: 5,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: AppColors.muted, height: 1.45, fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Son teslim: ${_formatDate(data['son_teslim_tarihi'])}',
                        style: const TextStyle(color: AppColors.primary3, fontWeight: FontWeight.w900),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}