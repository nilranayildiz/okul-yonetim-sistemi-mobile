import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../models/app_user.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_shell.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/premium_card.dart';

class StudentSubmissionsScreen extends StatelessWidget {
  final AppUser user;

  const StudentSubmissionsScreen({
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

  String _statusText(String value) {
    switch (value) {
      case 'TESLIM_EDILDI':
        return 'Teslim Edildi';
      case 'GEC_TESLIM':
        return 'Geç Teslim';
      case 'KONTROL_EDILDI':
        return 'Kontrol Edildi';
      case 'REDDEDILDI':
        return 'Reddedildi';
      default:
        return value.isEmpty ? '-' : value;
    }
  }

  void _showDetail(BuildContext context, Map<String, dynamic> data) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      isScrollControlled: true,
      builder: (context) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.72,
          maxChildSize: 0.92,
          minChildSize: 0.45,
          builder: (context, controller) {
            return ListView(
              controller: controller,
              padding: const EdgeInsets.all(20),
              children: [
                Text(
                  (data['odev_baslik'] ?? data['baslik'] ?? '-').toString(),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Puan: ${data['puan'] == null ? 'Not yok' : '${data['puan']}/100'}',
                  style: const TextStyle(
                    color: AppColors.primary3,
                    fontWeight: FontWeight.w900,
                    fontSize: 18,
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Cevabım',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 6),
                Text(
                  (data['cevap_metni'] ?? '').toString().isEmpty
                      ? 'Cevap metni yok.'
                      : (data['cevap_metni'] ?? '').toString(),
                  style: const TextStyle(color: AppColors.textSoft, height: 1.5),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Öğretmen Geri Bildirimi',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 6),
                Text(
                  (data['ogretmen_notu'] ?? '').toString().isEmpty
                      ? 'Öğretmen notu henüz yok.'
                      : (data['ogretmen_notu'] ?? '').toString(),
                  style: const TextStyle(color: AppColors.textSoft, height: 1.5),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppShell(
      user: user,
      title: 'Teslimlerim',
      subtitle: 'Notlar ve geri bildirimler',
      showLogout: false,
      actions: [
        IconButton.filledTonal(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.arrow_back),
        ),
      ],
      child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance.collection('submissions').snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Padding(
              padding: const EdgeInsets.all(18),
              child: EmptyState(
                icon: Icons.error_outline,
                title: 'Teslimler yüklenemedi',
                message: snapshot.error.toString(),
              ),
            );
          }

          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator(color: AppColors.primary3));
          }

          final docs = snapshot.data!.docs.where((doc) {
            final data = doc.data();
            return (data['ogrenci_id'] ?? '') == user.id;
          }).toList();

          docs.sort((a, b) {
            final ad = _parseDate(a.data()['teslim_tarihi'] ?? a.data()['created_at']) ?? DateTime(1900);
            final bd = _parseDate(b.data()['teslim_tarihi'] ?? b.data()['created_at']) ?? DateTime(1900);
            return bd.compareTo(ad);
          });

          if (docs.isEmpty) {
            return const Padding(
              padding: EdgeInsets.all(18),
              child: EmptyState(
                icon: Icons.grade_outlined,
                title: 'Teslim yok',
                message: 'Henüz teslim edilmiş ödevin yok.',
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(18),
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final data = docs[index].data();

              final title = (data['odev_baslik'] ?? data['baslik'] ?? '-').toString();
              final lesson = (data['ders_ad'] ?? '-').toString();
              final score = data['puan'] == null ? 'Not yok' : '${data['puan']}/100';

              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: PremiumCard(
                  radius: 24,
                  padding: const EdgeInsets.all(16),
                  onTap: () => _showDetail(context, data),
                  child: Row(
                    children: [
                      const Icon(Icons.grade_outlined, color: AppColors.primary3),
                      const SizedBox(width: 13),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900)),
                            const SizedBox(height: 4),
                            Text(
                              '$lesson • ${_formatDate(data['teslim_tarihi'] ?? data['created_at'])}',
                              style: const TextStyle(color: AppColors.muted, fontWeight: FontWeight.w600),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _statusText((data['durum'] ?? '').toString()),
                              style: const TextStyle(color: AppColors.textSoft, fontWeight: FontWeight.w700),
                            ),
                          ],
                        ),
                      ),
                      Text(score, style: const TextStyle(color: AppColors.primary3, fontWeight: FontWeight.w900)),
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