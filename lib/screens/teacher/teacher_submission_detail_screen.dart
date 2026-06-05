import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../models/app_user.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_shell.dart';
import '../../widgets/premium_card.dart';

class TeacherSubmissionDetailScreen extends StatefulWidget {
  final AppUser user;
  final String submissionId;
  final Map<String, dynamic> initialData;

  const TeacherSubmissionDetailScreen({
    super.key,
    required this.user,
    required this.submissionId,
    required this.initialData,
  });

  @override
  State<TeacherSubmissionDetailScreen> createState() =>
      _TeacherSubmissionDetailScreenState();
}

class _TeacherSubmissionDetailScreenState
    extends State<TeacherSubmissionDetailScreen> {
  final _scoreController = TextEditingController();
  final _noteController = TextEditingController();

  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _scoreController.text = (widget.initialData['puan'] ?? '').toString();
    _noteController.text = (widget.initialData['ogretmen_notu'] ?? '')
        .toString();
  }

  @override
  void dispose() {
    _scoreController.dispose();
    _noteController.dispose();
    super.dispose();
  }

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

  Future<void> _save() async {
    final rawScore = _scoreController.text.trim();
    final score = int.tryParse(rawScore);

    if (score == null || score < 0 || score > 100) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Puan 0 ile 100 arasında olmalıdır.'),
          backgroundColor: AppColors.danger,
        ),
      );
      return;
    }

    setState(() => _saving = true);

    try {
      await FirebaseFirestore.instance
          .collection('submissions')
          .doc(widget.submissionId)
          .update({
            'puan': score,
            'ogretmen_notu': _noteController.text.trim(),
            'durum': 'KONTROL_EDILDI',
            'kontrol_tarihi': DateTime.now().toIso8601String(),
            'updated_at': DateTime.now().toIso8601String(),
          });

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Teslim kontrol edildi.'),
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
    final data = widget.initialData;

    final student = (data['ogrenci_ad'] ?? '-').toString();
    final className = (data['sinif_ad'] ?? '-').toString();
    final lesson = (data['ders_ad'] ?? '-').toString();
    final homework = (data['odev_baslik'] ?? data['baslik'] ?? '-').toString();
    final answer = (data['cevap_metni'] ?? '').toString();
    final link = (data['teslim_linki'] ?? data['link'] ?? '').toString();
    final imageUrl =
        (data['teslim_gorsel_url'] ??
                data['cevap_gorsel_url'] ??
                data['gorsel_url'] ??
                '')
            .toString();

    return AppShell(
      user: widget.user,
      title: 'Teslim Detayı',
      subtitle: '$student • $homework',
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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  homework,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 24,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '$student • $className • $lesson',
                  style: const TextStyle(
                    color: AppColors.textSoft,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Teslim tarihi: ${_formatDate(data['teslim_tarihi'] ?? data['created_at'])}',
                  style: const TextStyle(
                    color: AppColors.muted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          PremiumCard(
            radius: 28,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Öğrenci Cevabı',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 20,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  answer.isEmpty ? 'Cevap metni yok.' : answer,
                  style: const TextStyle(
                    color: AppColors.textSoft,
                    height: 1.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (link.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(
                    'Link: $link',
                    style: const TextStyle(
                      color: AppColors.primary3,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
                if (imageUrl.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  _SubmissionImagePreview(dataUrl: imageUrl),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),
          PremiumCard(
            radius: 28,
            child: Column(
              children: [
                TextField(
                  controller: _scoreController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Puan',
                    hintText: '0 - 100',
                    prefixIcon: Icon(Icons.grade_outlined),
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _noteController,
                  minLines: 5,
                  maxLines: 8,
                  decoration: const InputDecoration(
                    labelText: 'Öğretmen geri bildirimi',
                    hintText: 'Öğrenciye detaylı açıklama yazabilirsiniz.',
                    prefixIcon: Icon(Icons.feedback_outlined),
                  ),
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
                  label: const Text('Kontrolü Kaydet'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SubmissionImagePreview extends StatelessWidget {
  final String dataUrl;

  const _SubmissionImagePreview({required this.dataUrl});

  Uint8List? _bytes() {
    try {
      final base64Part = dataUrl.contains(',')
          ? dataUrl.split(',').last
          : dataUrl;
      return base64Decode(base64Part);
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final bytes = _bytes();

    if (bytes == null) {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.danger.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.danger.withValues(alpha: 0.18)),
        ),
        child: const Text(
          'Fotoğraf görüntülenemedi.',
          style: TextStyle(
            color: AppColors.danger,
            fontWeight: FontWeight.w800,
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Teslim Fotoğrafı',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w900,
            fontSize: 15,
          ),
        ),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Image.memory(
            bytes,
            height: 240,
            width: double.infinity,
            fit: BoxFit.cover,
          ),
        ),
      ],
    );
  }
}
