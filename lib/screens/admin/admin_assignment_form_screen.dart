import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../models/app_user.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_shell.dart';
import '../../widgets/premium_card.dart';

class AdminAssignmentFormScreen extends StatefulWidget {
  final AppUser user;
  final String? assignmentId;
  final Map<String, dynamic>? initialData;

  const AdminAssignmentFormScreen({
    super.key,
    required this.user,
    this.assignmentId,
    this.initialData,
  });

  bool get isEdit => assignmentId != null && assignmentId!.isNotEmpty;

  @override
  State<AdminAssignmentFormScreen> createState() => _AdminAssignmentFormScreenState();
}

class _AdminAssignmentFormScreenState extends State<AdminAssignmentFormScreen> {
  final _formKey = GlobalKey<FormState>();

  bool _loading = true;
  bool _saving = false;

  List<QueryDocumentSnapshot<Map<String, dynamic>>> teachers = [];
  List<QueryDocumentSnapshot<Map<String, dynamic>>> classes = [];
  List<QueryDocumentSnapshot<Map<String, dynamic>>> lessons = [];

  String? selectedTeacherId;
  String? selectedClassId;
  String? selectedLessonId;

  @override
  void initState() {
    super.initState();
    _loadLists();
  }

  Future<void> _loadLists() async {
    setState(() => _loading = true);

    try {
      final usersSnap = await FirebaseFirestore.instance.collection('users').get();
      final classesSnap = await FirebaseFirestore.instance.collection('classes').get();
      final lessonsSnap = await FirebaseFirestore.instance.collection('lessons').get();

      final teacherDocs = usersSnap.docs.where((doc) {
        final data = doc.data();
        return (data['rol'] ?? '') == 'OGRETMEN';
      }).toList();

      teacherDocs.sort((a, b) {
        final aa = (a.data()['ad_soyad'] ?? '').toString();
        final bb = (b.data()['ad_soyad'] ?? '').toString();
        return aa.compareTo(bb);
      });

      final classDocs = classesSnap.docs.toList();
      classDocs.sort((a, b) {
        final aa = (a.data()['ad'] ?? '').toString();
        final bb = (b.data()['ad'] ?? '').toString();
        return aa.compareTo(bb);
      });

      final lessonDocs = lessonsSnap.docs.toList();
      lessonDocs.sort((a, b) {
        final aa = (a.data()['ad'] ?? '').toString();
        final bb = (b.data()['ad'] ?? '').toString();
        return aa.compareTo(bb);
      });

      final initialTeacherId = (widget.initialData?['ogretmen_id'] ?? '').toString();
      final initialClassId = (widget.initialData?['sinif_id'] ?? '').toString();
      final initialLessonId = (widget.initialData?['ders_id'] ?? '').toString();

      if (!mounted) return;

      setState(() {
        teachers = teacherDocs;
        classes = classDocs;
        lessons = lessonDocs;

        selectedTeacherId = teacherDocs.any((doc) => doc.id == initialTeacherId) ? initialTeacherId : null;
        selectedClassId = classDocs.any((doc) => doc.id == initialClassId) ? initialClassId : null;
        selectedLessonId = lessonDocs.any((doc) => doc.id == initialLessonId) ? initialLessonId : null;
      });
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  QueryDocumentSnapshot<Map<String, dynamic>>? _findById(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
    String? id,
  ) {
    if (id == null || id.isEmpty) return null;

    for (final doc in docs) {
      if (doc.id == id) return doc;
    }

    return null;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final teacherDoc = _findById(teachers, selectedTeacherId);
    final classDoc = _findById(classes, selectedClassId);
    final lessonDoc = _findById(lessons, selectedLessonId);

    if (teacherDoc == null || classDoc == null || lessonDoc == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Öğretmen, sınıf ve ders seçilmelidir.'),
          backgroundColor: AppColors.danger,
        ),
      );
      return;
    }

    setState(() => _saving = true);

    try {
      final teacher = teacherDoc.data();
      final classData = classDoc.data();
      final lesson = lessonDoc.data();

      final payload = {
        'ogretmen_id': teacherDoc.id,
        'ogretmen_ad': (teacher['ad_soyad'] ?? '').toString(),
        'ogretmen_no': (teacher['giris_numarasi'] ?? teacher['ogretmen_no'] ?? '').toString(),
        'brans': (teacher['brans'] ?? '').toString(),

        'sinif_id': classDoc.id,
        'sinif_ad': (classData['ad'] ?? '').toString(),

        'ders_id': lessonDoc.id,
        'ders_ad': (lesson['ad'] ?? '').toString(),
        'ders_kod': (lesson['kod'] ?? '').toString(),

        'aktif_mi': true,
        'updated_at': DateTime.now().toIso8601String(),
      };

      if (widget.isEdit) {
        await FirebaseFirestore.instance
            .collection('teacher_assignments')
            .doc(widget.assignmentId)
            .update(payload);
      } else {
        await FirebaseFirestore.instance.collection('teacher_assignments').add({
          ...payload,
          'created_at': DateTime.now().toIso8601String(),
        });
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(widget.isEdit ? 'Ders ataması güncellendi.' : 'Ders ataması eklendi.'),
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
      title: widget.isEdit ? 'Atama Düzenle' : 'Atama Ekle',
      subtitle: 'Öğretmen, sınıf ve ders seç',
      showLogout: false,
      actions: [
        IconButton.filledTonal(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.arrow_back),
        ),
      ],
      child: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.primary3),
            )
          : ListView(
              padding: const EdgeInsets.all(18),
              children: [
                PremiumCard(
                  radius: 28,
                  child: Form(
                    key: _formKey,
                    child: Column(
                      children: [
                        const Icon(
                          Icons.assignment_ind_outlined,
                          color: AppColors.primary3,
                          size: 48,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          widget.isEdit ? 'Ders Atamasını Güncelle' : 'Yeni Ders Ataması',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                            fontSize: 24,
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Öğretmen, sınıf ve ders seçimi Firestore kayıtlarından gelir.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: AppColors.muted,
                            fontWeight: FontWeight.w600,
                            height: 1.45,
                          ),
                        ),
                        const SizedBox(height: 22),
                        DropdownButtonFormField<String>(
                          initialValue: selectedTeacherId,
                          decoration: const InputDecoration(
                            labelText: 'Öğretmen',
                            prefixIcon: Icon(Icons.person_outline),
                          ),
                          items: teachers.map((doc) {
                            final data = doc.data();
                            final name = (data['ad_soyad'] ?? '-').toString();
                            final branch = (data['brans'] ?? '').toString();

                            return DropdownMenuItem(
                              value: doc.id,
                              child: Text(branch.isEmpty ? name : '$name • $branch'),
                            );
                          }).toList(),
                          onChanged: (value) {
                            setState(() => selectedTeacherId = value);
                          },
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Öğretmen seçmelisin.';
                            }

                            return null;
                          },
                        ),
                        const SizedBox(height: 14),
                        DropdownButtonFormField<String>(
                          initialValue: selectedClassId,
                          decoration: const InputDecoration(
                            labelText: 'Sınıf',
                            prefixIcon: Icon(Icons.school_outlined),
                          ),
                          items: classes.map((doc) {
                            final data = doc.data();
                            final name = (data['ad'] ?? '-').toString();

                            return DropdownMenuItem(
                              value: doc.id,
                              child: Text(name),
                            );
                          }).toList(),
                          onChanged: (value) {
                            setState(() => selectedClassId = value);
                          },
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Sınıf seçmelisin.';
                            }

                            return null;
                          },
                        ),
                        const SizedBox(height: 14),
                        DropdownButtonFormField<String>(
                          initialValue: selectedLessonId,
                          decoration: const InputDecoration(
                            labelText: 'Ders',
                            prefixIcon: Icon(Icons.menu_book_outlined),
                          ),
                          items: lessons.map((doc) {
                            final data = doc.data();
                            final name = (data['ad'] ?? '-').toString();
                            final code = (data['kod'] ?? '').toString();

                            return DropdownMenuItem(
                              value: doc.id,
                              child: Text(code.isEmpty ? name : '$name • $code'),
                            );
                          }).toList(),
                          onChanged: (value) {
                            setState(() => selectedLessonId = value);
                          },
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Ders seçmelisin.';
                            }

                            return null;
                          },
                        ),
                        const SizedBox(height: 22),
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