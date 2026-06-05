import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../models/app_user.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_shell.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/premium_card.dart';
import 'teacher_homework_form_screen.dart';

class TeacherHomeworksScreen extends StatelessWidget {
  final AppUser user;

  const TeacherHomeworksScreen({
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

  void _openForm(
    BuildContext context, {
    String? id,
    Map<String, dynamic>? data,
  }) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => TeacherHomeworkFormScreen(
          user: user,
          homeworkId: id,
          initialData: data,
        ),
      ),
    );
  }

  Future<void> _deleteHomework(BuildContext context, String id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: AppColors.surface,
          title: const Text('Ödevi sil'),
          content: const Text('Bu ödevi silmek istediğine emin misin?'),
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

    await FirebaseFirestore.instance.collection('homeworks').doc(id).delete();

    if (!context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Ödev silindi.'),
        backgroundColor: AppColors.success,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppShell(
      user: user,
      title: 'Ödevlerim',
      subtitle: 'Verdiğin ödevler',
      showLogout: false,
      actions: [
        IconButton.filledTonal(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.arrow_back),
        ),
        const SizedBox(width: 8),
        IconButton.filled(
          onPressed: () => _openForm(context),
          icon: const Icon(Icons.add),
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
            return const Center(
              child: CircularProgressIndicator(color: AppColors.primary3),
            );
          }

          final docs = snapshot.data!.docs.where((doc) {
            final data = doc.data();
            return (data['ogretmen_id'] ?? '') == user.id;
          }).toList();

          docs.sort((a, b) {
            final ad = _parseDate(a.data()['son_teslim_tarihi'] ?? a.data()['created_at']) ?? DateTime(1900);
            final bd = _parseDate(b.data()['son_teslim_tarihi'] ?? b.data()['created_at']) ?? DateTime(1900);
            return bd.compareTo(ad);
          });

          if (docs.isEmpty) {
            return const Padding(
              padding: EdgeInsets.all(18),
              child: EmptyState(
                icon: Icons.assignment_outlined,
                title: 'Henüz ödev yok',
                message: 'Sağ üstteki + butonuyla atandığın derslere ödev verebilirsin.',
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
              final className = (data['sinif_ad'] ?? '-').toString();
              final lesson = (data['ders_ad'] ?? '-').toString();
              final desc = (data['aciklama'] ?? '').toString();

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
                            width: 50,
                            height: 50,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(18),
                              color: AppColors.primary.withValues(alpha: 0.16),
                              border: Border.all(color: AppColors.primary3.withValues(alpha: 0.18)),
                            ),
                            child: const Icon(Icons.assignment_outlined, color: AppColors.primary3),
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
                                    fontSize: 17,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '$className • $lesson',
                                  style: const TextStyle(
                                    color: AppColors.textSoft,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            onPressed: () => _openForm(context, id: doc.id, data: data),
                            icon: const Icon(Icons.edit_outlined, color: AppColors.primary3),
                          ),
                          IconButton(
                            onPressed: () => _deleteHomework(context, doc.id),
                            icon: const Icon(Icons.delete_outline, color: AppColors.danger),
                          ),
                        ],
                      ),
                      if (desc.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Text(
                          desc,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.muted,
                            height: 1.4,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                      const SizedBox(height: 10),
                      Text(
                        'Son teslim: ${_formatDate(data['son_teslim_tarihi'])}',
                        style: const TextStyle(
                          color: AppColors.primary3,
                          fontWeight: FontWeight.w900,
                          fontSize: 12,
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