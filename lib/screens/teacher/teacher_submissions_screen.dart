import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../models/app_user.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_shell.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/premium_card.dart';
import 'teacher_submission_detail_screen.dart';

class TeacherSubmissionsScreen extends StatefulWidget {
  final AppUser user;

  const TeacherSubmissionsScreen({
    super.key,
    required this.user,
  });

  @override
  State<TeacherSubmissionsScreen> createState() => _TeacherSubmissionsScreenState();
}

class _TeacherSubmissionsScreenState extends State<TeacherSubmissionsScreen> {
  String search = '';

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

  void _openDetail(
    String id,
    Map<String, dynamic> data,
  ) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => TeacherSubmissionDetailScreen(
          user: widget.user,
          submissionId: id,
          initialData: data,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppShell(
      user: widget.user,
      title: 'Gelen Teslimler',
      subtitle: 'Puan ve geri bildirim',
      showLogout: false,
      actions: [
        IconButton.filledTonal(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.arrow_back),
        ),
      ],
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(18),
            child: PremiumCard(
              radius: 26,
              child: TextField(
                onChanged: (value) => setState(() => search = value.trim().toLowerCase()),
                decoration: const InputDecoration(
                  hintText: 'Öğrenci, ödev, ders ara...',
                  prefixIcon: Icon(Icons.search),
                ),
              ),
            ),
          ),
          Expanded(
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

                var docs = snapshot.data!.docs.where((doc) {
                  final data = doc.data();
                  return (data['ogretmen_id'] ?? '') == widget.user.id;
                }).toList();

                if (search.isNotEmpty) {
                  docs = docs.where((doc) {
                    final data = doc.data();
                    final text = [
                      data['ogrenci_ad'],
                      data['ogrenci_no'],
                      data['odev_baslik'],
                      data['baslik'],
                      data['ders_ad'],
                      data['sinif_ad'],
                      data['cevap_metni'],
                      data['ogretmen_notu'],
                    ].join(' ').toLowerCase();

                    return text.contains(search);
                  }).toList();
                }

                docs.sort((a, b) {
                  final ad = _parseDate(a.data()['teslim_tarihi'] ?? a.data()['created_at']) ?? DateTime(1900);
                  final bd = _parseDate(b.data()['teslim_tarihi'] ?? b.data()['created_at']) ?? DateTime(1900);
                  return bd.compareTo(ad);
                });

                if (docs.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.all(18),
                    child: EmptyState(
                      icon: Icons.fact_check_outlined,
                      title: 'Teslim yok',
                      message: 'Henüz sana ait ödevlere teslim yapılmamış.',
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    final doc = docs[index];
                    final data = doc.data();

                    final student = (data['ogrenci_ad'] ?? '-').toString();
                    final homework = (data['odev_baslik'] ?? data['baslik'] ?? '-').toString();
                    final lesson = (data['ders_ad'] ?? '-').toString();
                    final score = data['puan'] == null || data['puan'].toString().isEmpty
                        ? 'Not yok'
                        : '${data['puan']}/100';

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: PremiumCard(
                        radius: 24,
                        padding: const EdgeInsets.all(16),
                        onTap: () => _openDetail(doc.id, data),
                        child: Row(
                          children: [
                            Container(
                              width: 52,
                              height: 52,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(18),
                                color: AppColors.primary.withValues(alpha: 0.16),
                                border: Border.all(color: AppColors.primary3.withValues(alpha: 0.18)),
                              ),
                              child: const Icon(Icons.upload_file_outlined, color: AppColors.primary3),
                            ),
                            const SizedBox(width: 13),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    student,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w900,
                                      fontSize: 16,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '$homework • $lesson',
                                    style: const TextStyle(
                                      color: AppColors.textSoft,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${_formatDate(data['teslim_tarihi'] ?? data['created_at'])} • ${_statusText((data['durum'] ?? '').toString())}',
                                    style: const TextStyle(
                                      color: AppColors.muted,
                                      fontWeight: FontWeight.w600,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              score,
                              style: const TextStyle(
                                color: AppColors.primary3,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            const SizedBox(width: 4),
                            const Icon(Icons.chevron_right, color: AppColors.muted),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}