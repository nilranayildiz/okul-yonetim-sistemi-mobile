import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../models/app_user.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_shell.dart';
import '../../widgets/premium_card.dart';

class TeacherHomeworkFormScreen extends StatefulWidget {
  final AppUser user;
  final String? homeworkId;
  final Map<String, dynamic>? initialData;

  const TeacherHomeworkFormScreen({
    super.key,
    required this.user,
    this.homeworkId,
    this.initialData,
  });

  bool get isEdit => homeworkId != null && homeworkId!.isNotEmpty;

  @override
  State<TeacherHomeworkFormScreen> createState() => _TeacherHomeworkFormScreenState();
}

class _TeacherHomeworkFormScreenState extends State<TeacherHomeworkFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();

  bool _loading = true;
  bool _saving = false;

  List<QueryDocumentSnapshot<Map<String, dynamic>>> assignments = [];

  String? selectedAssignmentId;
  DateTime? selectedDueDate;

  @override
  void initState() {
    super.initState();

    _titleController.text = (widget.initialData?['baslik'] ?? widget.initialData?['odev_baslik'] ?? '').toString();
    _descriptionController.text = (widget.initialData?['aciklama'] ?? '').toString();

    final dueText = (widget.initialData?['son_teslim_tarihi'] ?? '').toString();
    selectedDueDate = DateTime.tryParse(dueText);

    final assignmentId = (widget.initialData?['atama_id'] ?? '').toString();
    selectedAssignmentId = assignmentId.isEmpty ? null : assignmentId;

    _loadAssignments();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _loadAssignments() async {
    setState(() => _loading = true);

    try {
      final snap = await FirebaseFirestore.instance.collection('teacher_assignments').get();

      final docs = snap.docs.where((doc) {
        final data = doc.data();
        return (data['ogretmen_id'] ?? '') == widget.user.id;
      }).toList();

      docs.sort((a, b) {
        final aa = '${a.data()['sinif_ad']} ${a.data()['ders_ad']}';
        final bb = '${b.data()['sinif_ad']} ${b.data()['ders_ad']}';
        return aa.compareTo(bb);
      });

      if (!mounted) return;

      setState(() {
        assignments = docs;

        if (selectedAssignmentId != null && !assignments.any((doc) => doc.id == selectedAssignmentId)) {
          selectedAssignmentId = null;
        }
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  QueryDocumentSnapshot<Map<String, dynamic>>? _selectedAssignment() {
    for (final doc in assignments) {
      if (doc.id == selectedAssignmentId) return doc;
    }

    return null;
  }

  String _formatDay(DateTime? value) {
    if (value == null) return 'Tarih seç';

    return DateFormat('dd.MM.yyyy', 'tr_TR').format(value);
  }

  String _formatTime(DateTime? value) {
    if (value == null) return '23:59';

    return DateFormat('HH:mm', 'tr_TR').format(value);
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();

    final date = await showDatePicker(
      context: context,
      initialDate: selectedDueDate ?? now.add(const Duration(days: 7)),
      firstDate: now.subtract(const Duration(days: 1)),
      lastDate: now.add(const Duration(days: 365)),
      builder: (context, child) {
        return Theme(
          data: ThemeData.dark(useMaterial3: true).copyWith(
            colorScheme: const ColorScheme.dark(
              primary: AppColors.primary3,
              surface: AppColors.surface,
            ),
          ),
          child: child!,
        );
      },
    );

    if (date == null) return;

    final time = selectedDueDate == null
        ? const TimeOfDay(hour: 23, minute: 59)
        : TimeOfDay.fromDateTime(selectedDueDate!);

    setState(() {
      selectedDueDate = DateTime(date.year, date.month, date.day, time.hour, time.minute);
    });
  }

  Future<void> _pickTime() async {
    final time = await showTimePicker(
      context: context,
      initialTime: selectedDueDate == null
          ? const TimeOfDay(hour: 23, minute: 59)
          : TimeOfDay.fromDateTime(selectedDueDate!),
      builder: (context, child) {
        return Theme(
          data: ThemeData.dark(useMaterial3: true).copyWith(
            colorScheme: const ColorScheme.dark(
              primary: AppColors.primary3,
              surface: AppColors.surface,
            ),
          ),
          child: child!,
        );
      },
    );

    if (time == null) return;

    final base = selectedDueDate ?? DateTime.now().add(const Duration(days: 7));

    setState(() {
      selectedDueDate = DateTime(base.year, base.month, base.day, time.hour, time.minute);
    });
  }

  Widget _dateButton({
    required String label,
    required String value,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.055),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.white.withValues(alpha: 0.10)),
        ),
        child: Row(
          children: [
            Icon(icon, color: AppColors.primary3, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontWeight: FontWeight.w800,
                      fontSize: 11,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final assignment = _selectedAssignment();

    if (assignment == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Ders ataması seçmelisin.'),
          backgroundColor: AppColors.danger,
        ),
      );
      return;
    }

    if (selectedDueDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Son teslim tarihi seçmelisin.'),
          backgroundColor: AppColors.danger,
        ),
      );
      return;
    }

    setState(() => _saving = true);

    try {
      final data = assignment.data();

      final payload = {
        'atama_id': assignment.id,

        'ogretmen_id': widget.user.id,
        'ogretmen_ad': widget.user.adSoyad,
        'ogretmen_no': widget.user.girisNumarasi,

        'sinif_id': (data['sinif_id'] ?? '').toString(),
        'sinif_ad': (data['sinif_ad'] ?? '').toString(),

        'ders_id': (data['ders_id'] ?? '').toString(),
        'ders_ad': (data['ders_ad'] ?? '').toString(),
        'ders_kod': (data['ders_kod'] ?? '').toString(),

        'baslik': _titleController.text.trim(),
        'odev_baslik': _titleController.text.trim(),
        'aciklama': _descriptionController.text.trim(),

        'son_teslim_tarihi': selectedDueDate!.toIso8601String(),
        'durum': 'AKTIF',
        'aktif_mi': true,
        'updated_at': DateTime.now().toIso8601String(),
      };

      if (widget.isEdit) {
        await FirebaseFirestore.instance.collection('homeworks').doc(widget.homeworkId).update(payload);
      } else {
        await FirebaseFirestore.instance.collection('homeworks').add({
          ...payload,
          'created_at': DateTime.now().toIso8601String(),
        });
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(widget.isEdit ? 'Ödev güncellendi.' : 'Ödev verildi.'),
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
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppShell(
      user: widget.user,
      title: widget.isEdit ? 'Ödev Düzenle' : 'Ödev Ver',
      subtitle: 'Atandığın sınıf ve derslere ödev',
      showLogout: false,
      actions: [
        IconButton.filledTonal(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.arrow_back),
        ),
      ],
      child: _loading
          ? const Center(child: CircularProgressIndicator(color: AppColors.primary3))
          : ListView(
              padding: const EdgeInsets.all(18),
              children: [
                PremiumCard(
                  radius: 28,
                  child: Form(
                    key: _formKey,
                    child: Column(
                      children: [
                        const Icon(Icons.add_task_outlined, color: AppColors.primary3, size: 48),
                        const SizedBox(height: 12),
                        Text(
                          widget.isEdit ? 'Ödev Bilgisini Güncelle' : 'Yeni Ödev Oluştur',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                            fontSize: 24,
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Ödev sadece seçilen sınıf ve ders için öğrencilere görünür.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: AppColors.muted,
                            fontWeight: FontWeight.w600,
                            height: 1.45,
                          ),
                        ),
                        const SizedBox(height: 22),
                        DropdownButtonFormField<String>(
                          initialValue: selectedAssignmentId,
                          decoration: const InputDecoration(
                            labelText: 'Sınıf - Ders',
                            prefixIcon: Icon(Icons.assignment_ind_outlined),
                          ),
                          items: assignments.map((doc) {
                            final data = doc.data();
                            final className = (data['sinif_ad'] ?? '-').toString();
                            final lesson = (data['ders_ad'] ?? '-').toString();

                            return DropdownMenuItem(
                              value: doc.id,
                              child: Text('$className • $lesson'),
                            );
                          }).toList(),
                          onChanged: (value) {
                            setState(() => selectedAssignmentId = value);
                          },
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Ders ataması seçmelisin.';
                            }

                            return null;
                          },
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _titleController,
                          decoration: const InputDecoration(
                            labelText: 'Ödev başlığı',
                            hintText: 'Örn: Denklem çözme alıştırmaları',
                            prefixIcon: Icon(Icons.title),
                          ),
                          validator: (value) {
                            if ((value ?? '').trim().isEmpty) {
                              return 'Ödev başlığı zorunludur.';
                            }

                            return null;
                          },
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _descriptionController,
                          minLines: 5,
                          maxLines: 8,
                          decoration: const InputDecoration(
                            labelText: 'Ödev açıklaması',
                            hintText: 'Öğrencinin ne yapması gerektiğini detaylı yazın.',
                            prefixIcon: Icon(Icons.notes_outlined),
                          ),
                          validator: (value) {
                            if ((value ?? '').trim().isEmpty) {
                              return 'Ödev açıklaması zorunludur.';
                            }

                            return null;
                          },
                        ),
                        const SizedBox(height: 14),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            'Son teslim',
                            style: TextStyle(
                              color: AppColors.textSoft.withValues(alpha: 0.9),
                              fontWeight: FontWeight.w900,
                              fontSize: 13,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        LayoutBuilder(
                          builder: (context, constraints) {
                            final twoColumns = constraints.maxWidth >= 520;

                            final fields = [
                              _dateButton(
                                label: 'Son teslim günü',
                                value: _formatDay(selectedDueDate),
                                icon: Icons.calendar_month_outlined,
                                onTap: _pickDate,
                              ),
                              _dateButton(
                                label: 'Saat',
                                value: _formatTime(selectedDueDate),
                                icon: Icons.schedule_outlined,
                                onTap: _pickTime,
                              ),
                            ];

                            if (!twoColumns) {
                              return Column(
                                children: [
                                  fields[0],
                                  const SizedBox(height: 10),
                                  fields[1],
                                ],
                              );
                            }

                            return Row(
                              children: [
                                Expanded(child: fields[0]),
                                const SizedBox(width: 10),
                                Expanded(child: fields[1]),
                              ],
                            );
                          },
                        ),
                        const SizedBox(height: 22),
                        ElevatedButton.icon(
                          onPressed: _saving ? null : _save,
                          icon: _saving
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                )
                              : const Icon(Icons.save_outlined),
                          label: Text(widget.isEdit ? 'Güncelle' : 'Ödevi Kaydet'),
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
