import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../models/app_user.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_shell.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/premium_card.dart';
import 'admin_assignment_form_screen.dart';

class AdminAssignmentsScreen extends StatelessWidget {
  final AppUser user;
  final bool showBack;
  final bool showLogout;

  const AdminAssignmentsScreen({
    super.key,
    required this.user,
    this.showBack = true,
    this.showLogout = false,
  });

  void _openForm(
    BuildContext context, {
    String? id,
    Map<String, dynamic>? data,
  }) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AdminAssignmentFormScreen(
          user: user,
          assignmentId: id,
          initialData: data,
        ),
      ),
    );
  }

  Future<void> _deleteAssignment(BuildContext context, String id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: AppColors.surface,
          title: const Text('Atamayı sil'),
          content: const Text(
            'Bu ders atamasını silmek istediğine emin misin?',
          ),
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

    await FirebaseFirestore.instance
        .collection('teacher_assignments')
        .doc(id)
        .delete();

    if (!context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Ders ataması silindi.'),
        backgroundColor: AppColors.success,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppShell(
      user: user,
      title: 'Ders Atamaları',
      subtitle: 'Öğretmen, sınıf ve ders eşleştirmeleri',
      showLogout: showLogout,
      actions: [
        if (showBack) ...[
          IconButton.filledTonal(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.arrow_back),
          ),
          const SizedBox(width: 8),
        ],
        IconButton.filled(
          onPressed: () => _openForm(context),
          icon: const Icon(Icons.add),
        ),
      ],
      child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('teacher_assignments')
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Padding(
              padding: const EdgeInsets.all(18),
              child: EmptyState(
                icon: Icons.error_outline,
                title: 'Atamalar yüklenemedi',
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

          docs.sort((a, b) {
            final aa = [
              a.data()['sinif_ad'],
              a.data()['ders_ad'],
              a.data()['ogretmen_ad'],
            ].join(' ');

            final bb = [
              b.data()['sinif_ad'],
              b.data()['ders_ad'],
              b.data()['ogretmen_ad'],
            ].join(' ');

            return aa.compareTo(bb);
          });

          if (docs.isEmpty) {
            return const Padding(
              padding: EdgeInsets.all(18),
              child: EmptyState(
                icon: Icons.assignment_ind_outlined,
                title: 'Ders ataması yok',
                message:
                    'Sağ üstteki + butonuyla öğretmen, sınıf ve ders ataması ekleyebilirsin.',
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(18),
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final doc = docs[index];
              final data = doc.data();

              final teacher = (data['ogretmen_ad'] ?? '-').toString();
              final teacherNo = (data['ogretmen_no'] ?? '').toString();
              final lesson = (data['ders_ad'] ?? '-').toString();
              final lessonCode = (data['ders_kod'] ?? '').toString();
              final className = (data['sinif_ad'] ?? '-').toString();
              final active = data['aktif_mi'] == null
                  ? true
                  : data['aktif_mi'] == true;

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
                        child: const Icon(
                          Icons.assignment_ind_outlined,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 13),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '$className • $lesson',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w900,
                                fontSize: 17,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              [
                                teacher,
                                if (teacherNo.isNotEmpty) 'No: $teacherNo',
                              ].join(' • '),
                              style: const TextStyle(
                                color: AppColors.textSoft,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              [
                                if (lessonCode.isNotEmpty) 'Kod: $lessonCode',
                                active ? 'Aktif' : 'Pasif',
                              ].join(' • '),
                              style: const TextStyle(
                                color: AppColors.muted,
                                fontWeight: FontWeight.w600,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () =>
                            _openForm(context, id: doc.id, data: data),
                        icon: const Icon(
                          Icons.edit_outlined,
                          color: AppColors.primary3,
                        ),
                      ),
                      IconButton(
                        onPressed: () => _deleteAssignment(context, doc.id),
                        icon: const Icon(
                          Icons.delete_outline,
                          color: AppColors.danger,
                        ),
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
