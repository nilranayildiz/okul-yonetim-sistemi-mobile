import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../models/app_user.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_shell.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/premium_card.dart';
import 'admin_lesson_form_screen.dart';

class AdminLessonsScreen extends StatelessWidget {
  final AppUser user;
  final bool showBack;
  final bool showLogout;

  const AdminLessonsScreen({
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
        builder: (_) =>
            AdminLessonFormScreen(user: user, lessonId: id, initialData: data),
      ),
    );
  }

  Future<void> _deleteLesson(
    BuildContext context,
    String id,
    String name,
  ) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: AppColors.surface,
          title: const Text('Dersi sil'),
          content: Text('$name dersini silmek istediğine emin misin?'),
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

    await FirebaseFirestore.instance.collection('lessons').doc(id).delete();

    if (!context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Ders silindi.'),
        backgroundColor: AppColors.success,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppShell(
      user: user,
      title: 'Dersler',
      subtitle: 'Ders ekle, düzenle ve sil',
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
        stream: FirebaseFirestore.instance.collection('lessons').snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Padding(
              padding: const EdgeInsets.all(18),
              child: EmptyState(
                icon: Icons.error_outline,
                title: 'Dersler yüklenemedi',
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
            final aa = (a.data()['ad'] ?? '').toString();
            final bb = (b.data()['ad'] ?? '').toString();

            return aa.compareTo(bb);
          });

          if (docs.isEmpty) {
            return const Padding(
              padding: EdgeInsets.all(18),
              child: EmptyState(
                icon: Icons.menu_book_outlined,
                title: 'Ders yok',
                message:
                    'Henüz ders kaydı yok. Sağ üstteki + butonuyla ders ekleyebilirsin.',
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(18),
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final doc = docs[index];
              final data = doc.data();
              final name = (data['ad'] ?? '-').toString();
              final code = (data['kod'] ?? '').toString();
              final active = data['aktif_mi'] == null
                  ? true
                  : data['aktif_mi'] == true;

              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: PremiumCard(
                  radius: 24,
                  child: Row(
                    children: [
                      Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(18),
                          color: AppColors.primary.withValues(alpha: 0.16),
                          border: Border.all(
                            color: AppColors.primary3.withValues(alpha: 0.20),
                          ),
                        ),
                        alignment: Alignment.center,
                        child: const Icon(
                          Icons.menu_book_outlined,
                          color: AppColors.primary3,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              name,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w900,
                                fontSize: 18,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              [
                                if (code.isNotEmpty) 'Kod: $code',
                                active ? 'Aktif' : 'Pasif',
                              ].join(' • '),
                              style: const TextStyle(
                                color: AppColors.muted,
                                fontWeight: FontWeight.w700,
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
                        onPressed: () => _deleteLesson(context, doc.id, name),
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
