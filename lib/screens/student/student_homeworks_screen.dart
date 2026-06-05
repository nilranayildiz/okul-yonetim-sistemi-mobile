import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../models/app_user.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_shell.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/premium_card.dart';
import 'student_submit_homework_screen.dart';

class StudentHomeworksScreen extends StatelessWidget {
  final AppUser user;

  const StudentHomeworksScreen({
    super.key,
    required this.user,
  });

  DateTime? _parseDate(dynamic value) {
    if (value == null) return null;

    if (value is Timestamp) {
      return value.toDate();
    }

    return DateTime.tryParse(value.toString());
  }

  String _formatDate(dynamic value) {
    final date = _parseDate(value);

    if (date == null) {
      return '-';
    }

    return DateFormat('dd.MM.yyyy HH:mm', 'tr_TR').format(date);
  }

  bool _isExpired(dynamic value) {
    final date = _parseDate(value);

    if (date == null) {
      return false;
    }

    return DateTime.now().isAfter(date);
  }

  bool _studentAlreadySubmitted({
    required String homeworkId,
    required List<QueryDocumentSnapshot<Map<String, dynamic>>> submissions,
  }) {
    for (final submission in submissions) {
      final data = submission.data();

      final submissionStudentId = (data['ogrenci_id'] ?? '').toString();
      final submissionHomeworkId = (data['homework_id'] ?? data['odev_id'] ?? '').toString();

      if (submissionStudentId == user.id && submissionHomeworkId == homeworkId) {
        return true;
      }
    }

    return false;
  }

  void _openSubmit(
    BuildContext context,
    String homeworkId,
    Map<String, dynamic> data,
  ) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => StudentSubmitHomeworkScreen(
          user: user,
          homeworkId: homeworkId,
          homeworkData: data,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppShell(
      user: user,
      title: 'Ödevlerim',
      subtitle: 'Teslim edilmemiş ödevler',
      showLogout: false,
      actions: [
        IconButton.filledTonal(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.arrow_back),
        ),
      ],
      child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance.collection('submissions').snapshots(),
        builder: (context, submissionSnapshot) {
          if (submissionSnapshot.hasError) {
            return Padding(
              padding: const EdgeInsets.all(18),
              child: EmptyState(
                icon: Icons.error_outline,
                title: 'Teslimler kontrol edilemedi',
                message: submissionSnapshot.error.toString(),
              ),
            );
          }

          if (!submissionSnapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.primary3),
            );
          }

          final submissions = submissionSnapshot.data!.docs;

          return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance.collection('homeworks').snapshots(),
            builder: (context, homeworkSnapshot) {
              if (homeworkSnapshot.hasError) {
                return Padding(
                  padding: const EdgeInsets.all(18),
                  child: EmptyState(
                    icon: Icons.error_outline,
                    title: 'Ödevler yüklenemedi',
                    message: homeworkSnapshot.error.toString(),
                  ),
                );
              }

              if (!homeworkSnapshot.hasData) {
                return const Center(
                  child: CircularProgressIndicator(color: AppColors.primary3),
                );
              }

              final docs = homeworkSnapshot.data!.docs.where((doc) {
                final data = doc.data();

                final sameClass = (data['sinif_id'] ?? '').toString() == user.sinifId;
                final active = data['aktif_mi'] == null ? true : data['aktif_mi'] == true;
                final status = (data['durum'] ?? 'AKTIF').toString();

                final alreadySubmitted = _studentAlreadySubmitted(
                  homeworkId: doc.id,
                  submissions: submissions,
                );

                return sameClass && active && status != 'PASIF' && !alreadySubmitted;
              }).toList();

              docs.sort((a, b) {
                final ad = _parseDate(
                      a.data()['son_teslim_tarihi'] ?? a.data()['created_at'],
                    ) ??
                    DateTime(1900);

                final bd = _parseDate(
                      b.data()['son_teslim_tarihi'] ?? b.data()['created_at'],
                    ) ??
                    DateTime(1900);

                return ad.compareTo(bd);
              });

              if (docs.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.all(18),
                  child: EmptyState(
                    icon: Icons.assignment_turned_in_outlined,
                    title: 'Bekleyen ödev yok',
                    message: 'Teslim edilmemiş aktif ödevin bulunmuyor. Teslim ettiğin ödevleri “Teslimlerim ve Notlarım” ekranından görebilirsin.',
                  ),
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.all(18),
                itemCount: docs.length,
                itemBuilder: (context, index) {
                  final doc = docs[index];
                  final data = doc.data();

                  final title = (data['baslik'] ?? data['odev_baslik'] ?? '-').toString();
                  final lesson = (data['ders_ad'] ?? '-').toString();
                  final teacher = (data['ogretmen_ad'] ?? '-').toString();
                  final desc = (data['aciklama'] ?? '').toString();
                  final expired = _isExpired(data['son_teslim_tarihi']);

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: PremiumCard(
                      radius: 24,
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 52,
                                height: 52,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(18),
                                  color: AppColors.primary.withValues(alpha: 0.16),
                                  border: Border.all(
                                    color: AppColors.primary3.withValues(alpha: 0.18),
                                  ),
                                ),
                                child: const Icon(
                                  Icons.assignment_outlined,
                                  color: AppColors.primary3,
                                ),
                              ),
                              const SizedBox(width: 13),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      title,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w900,
                                        fontSize: 19,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      '$lesson • $teacher',
                                      style: const TextStyle(
                                        color: AppColors.textSoft,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            desc.isEmpty ? 'Açıklama yok.' : desc,
                            maxLines: 5,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.muted,
                              height: 1.45,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                            decoration: BoxDecoration(
                              color: expired
                                  ? AppColors.danger.withValues(alpha: 0.13)
                                  : AppColors.primary.withValues(alpha: 0.13),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: expired
                                    ? AppColors.danger.withValues(alpha: 0.24)
                                    : AppColors.primary3.withValues(alpha: 0.20),
                              ),
                            ),
                            child: Text(
                              'Son teslim: ${_formatDate(data['son_teslim_tarihi'])}',
                              style: TextStyle(
                                color: expired ? AppColors.danger : AppColors.primary3,
                                fontWeight: FontWeight.w900,
                                fontSize: 12,
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          ElevatedButton.icon(
                            onPressed: expired ? null : () => _openSubmit(context, doc.id, data),
                            icon: Icon(
                              expired ? Icons.lock_outline : Icons.upload_file_outlined,
                            ),
                            label: Text(
                              expired ? 'Süre Doldu' : 'Ödev Teslim Et',
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}