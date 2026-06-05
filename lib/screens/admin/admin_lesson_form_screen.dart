import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../models/app_user.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_shell.dart';
import '../../widgets/premium_card.dart';

class AdminLessonFormScreen extends StatefulWidget {
  final AppUser user;
  final String? lessonId;
  final Map<String, dynamic>? initialData;

  const AdminLessonFormScreen({
    super.key,
    required this.user,
    this.lessonId,
    this.initialData,
  });

  bool get isEdit => lessonId != null && lessonId!.isNotEmpty;

  @override
  State<AdminLessonFormScreen> createState() => _AdminLessonFormScreenState();
}

class _AdminLessonFormScreenState extends State<AdminLessonFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _codeController = TextEditingController();

  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _nameController.text = (widget.initialData?['ad'] ?? '').toString();
    _codeController.text = (widget.initialData?['kod'] ?? '').toString();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _saving = true);

    try {
      final name = _nameController.text.trim();
      final code = _codeController.text.trim().toUpperCase();

      final payload = {
        'ad': name,
        'kod': code,
        'aktif_mi': true,
        'updated_at': DateTime.now().toIso8601String(),
      };

      if (widget.isEdit) {
        await FirebaseFirestore.instance.collection('lessons').doc(widget.lessonId).update(payload);
      } else {
        await FirebaseFirestore.instance.collection('lessons').add({
          ...payload,
          'created_at': DateTime.now().toIso8601String(),
        });
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(widget.isEdit ? 'Ders güncellendi.' : 'Ders eklendi.'),
          backgroundColor: AppColors.success,
        ),
      );

      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Kayıt başarısız: $e'),
          backgroundColor: AppColors.danger,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppShell(
      user: widget.user,
      title: widget.isEdit ? 'Ders Düzenle' : 'Ders Ekle',
      subtitle: 'Ders adı ve kodu',
      showLogout: false,
      actions: [
        IconButton.filledTonal(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.arrow_back),
        ),
      ],
      child: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          PremiumCard(
            radius: 28,
            child: Form(
              key: _formKey,
              child: Column(
                children: [
                  const Icon(
                    Icons.menu_book_outlined,
                    color: AppColors.primary3,
                    size: 46,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    widget.isEdit ? 'Ders Bilgisini Güncelle' : 'Yeni Ders Oluştur',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      fontSize: 24,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Ders adı zorunludur. Ders kodu isteğe bağlıdır.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColors.muted,
                      fontWeight: FontWeight.w600,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 22),
                  TextFormField(
                    controller: _nameController,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      labelText: 'Ders adı',
                      hintText: 'Örn: Matematik',
                      prefixIcon: Icon(Icons.menu_book_outlined),
                    ),
                    validator: (value) {
                      if ((value ?? '').trim().isEmpty) {
                        return 'Ders adı zorunludur.';
                      }

                      return null;
                    },
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _codeController,
                    textCapitalization: TextCapitalization.characters,
                    decoration: const InputDecoration(
                      labelText: 'Ders kodu',
                      hintText: 'Örn: MAT',
                      prefixIcon: Icon(Icons.code),
                    ),
                    onChanged: (value) {
                      final upper = value.toUpperCase();

                      if (upper != value) {
                        _codeController.value = TextEditingValue(
                          text: upper,
                          selection: TextSelection.collapsed(offset: upper.length),
                        );
                      }
                    },
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton.icon(
                    onPressed: _saving ? null : _save,
                    icon: _saving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.save_outlined),
                    label: Text(widget.isEdit ? 'Güncelle' : 'Kaydet'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}