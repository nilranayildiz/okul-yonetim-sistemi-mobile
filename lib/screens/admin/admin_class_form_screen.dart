import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../models/app_user.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_shell.dart';
import '../../widgets/premium_card.dart';

class AdminClassFormScreen extends StatefulWidget {
  final AppUser user;
  final String? classId;
  final Map<String, dynamic>? initialData;

  const AdminClassFormScreen({
    super.key,
    required this.user,
    this.classId,
    this.initialData,
  });

  bool get isEdit => classId != null && classId!.isNotEmpty;

  @override
  State<AdminClassFormScreen> createState() => _AdminClassFormScreenState();
}

class _AdminClassFormScreenState extends State<AdminClassFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();

  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _nameController.text = (widget.initialData?['ad'] ?? '').toString();
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  String _formatClassName(String value) {
    var text = value.toUpperCase().replaceAll(RegExp(r'[^0-9A-ZÇĞİÖŞÜ/]'), '');
    text = text.replaceAll('/', '');

    var numbers = '';
    var letters = '';

    for (final codeUnit in text.runes) {
      final char = String.fromCharCode(codeUnit);

      if (RegExp(r'[0-9]').hasMatch(char) && numbers.length < 2) {
        numbers += char;
      } else if (RegExp(r'[A-ZÇĞİÖŞÜ]').hasMatch(char) && letters.length < 2) {
        letters += char;
      }
    }

    if (numbers.isNotEmpty && letters.isNotEmpty) {
      return '$numbers/$letters';
    }

    return numbers + letters;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _saving = true);

    try {
      final name = _formatClassName(_nameController.text);

      final payload = {
        'ad': name,
        'aciklama': '',
        'aktif_mi': true,
        'updated_at': DateTime.now().toIso8601String(),
      };

      if (widget.isEdit) {
        await FirebaseFirestore.instance.collection('classes').doc(widget.classId).update(payload);
      } else {
        await FirebaseFirestore.instance.collection('classes').add({
          ...payload,
          'created_at': DateTime.now().toIso8601String(),
        });
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(widget.isEdit ? 'Sınıf güncellendi.' : 'Sınıf eklendi.'),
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
      title: widget.isEdit ? 'Sınıf Düzenle' : 'Sınıf Ekle',
      subtitle: 'Örn: 10/B formatında kayıt',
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
                    Icons.school_outlined,
                    color: AppColors.primary3,
                    size: 46,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    widget.isEdit ? 'Sınıf Bilgisini Güncelle' : 'Yeni Sınıf Oluştur',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      fontSize: 24,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Sınıf adı otomatik olarak 10/B formatına çevrilir.',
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
                    textCapitalization: TextCapitalization.characters,
                    decoration: const InputDecoration(
                      labelText: 'Sınıf adı',
                      hintText: 'Örn: 10B',
                      prefixIcon: Icon(Icons.school_outlined),
                    ),
                    onChanged: (value) {
                      final formatted = _formatClassName(value);

                      if (formatted != value) {
                        _nameController.value = TextEditingValue(
                          text: formatted,
                          selection: TextSelection.collapsed(offset: formatted.length),
                        );
                      }
                    },
                    validator: (value) {
                      final formatted = _formatClassName(value ?? '');

                      if (formatted.isEmpty) {
                        return 'Sınıf adı zorunludur.';
                      }

                      if (!RegExp(r'^[0-9]{1,2}/[A-ZÇĞİÖŞÜ]{1,2}$').hasMatch(formatted)) {
                        return 'Sınıf adı 10/B gibi olmalıdır.';
                      }

                      return null;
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