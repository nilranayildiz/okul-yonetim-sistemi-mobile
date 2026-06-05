import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../models/app_user.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_shell.dart';
import '../../widgets/premium_card.dart';

class StudentSubmitHomeworkScreen extends StatefulWidget {
  final AppUser user;
  final String homeworkId;
  final Map<String, dynamic> homeworkData;

  const StudentSubmitHomeworkScreen({
    super.key,
    required this.user,
    required this.homeworkId,
    required this.homeworkData,
  });

  @override
  State<StudentSubmitHomeworkScreen> createState() =>
      _StudentSubmitHomeworkScreenState();
}

class _StudentSubmitHomeworkScreenState
    extends State<StudentSubmitHomeworkScreen> {
  final _answerController = TextEditingController();
  final _linkController = TextEditingController();
  final _picker = ImagePicker();

  bool _saving = false;
  Uint8List? _photoBytes;
  String? _photoName;
  String? _photoMime;

  @override
  void dispose() {
    _answerController.dispose();
    _linkController.dispose();
    super.dispose();
  }

  DateTime? _parseDate(dynamic value) {
    if (value == null) return null;
    if (value is Timestamp) return value.toDate();
    return DateTime.tryParse(value.toString());
  }

  bool _isLate() {
    final due = _parseDate(widget.homeworkData['son_teslim_tarihi']);
    if (due == null) return false;
    return DateTime.now().isAfter(due);
  }

  Future<void> _takePhoto() async {
    try {
      final photo = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 48,
        maxWidth: 1280,
        maxHeight: 1280,
      );

      if (photo == null) return;

      final bytes = await photo.readAsBytes();

      if (!mounted) return;

      if (bytes.length > 700 * 1024) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Fotoğraf çok büyük. Lütfen daha küçük bir fotoğraf çek.',
            ),
            backgroundColor: AppColors.danger,
          ),
        );
        return;
      }

      setState(() {
        _photoBytes = bytes;
        _photoName = photo.name;
        _photoMime = photo.mimeType ?? 'image/jpeg';
      });
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Kamera açılamadı veya izin verilmedi: $e'),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  String _photoDataUrl() {
    final bytes = _photoBytes;
    if (bytes == null) return '';

    return 'data:${_photoMime ?? 'image/jpeg'};base64,${base64Encode(bytes)}';
  }

  Future<void> _submit() async {
    final answer = _answerController.text.trim();
    final link = _linkController.text.trim();

    if (answer.isEmpty && link.isEmpty && _photoBytes == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Cevap metni, link veya kamera fotoğrafı eklemelisin.'),
          backgroundColor: AppColors.danger,
        ),
      );
      return;
    }

    setState(() => _saving = true);

    try {
      final homework = widget.homeworkData;
      final late = _isLate();
      final photoUrl = _photoDataUrl();

      await FirebaseFirestore.instance.collection('submissions').add({
        'homework_id': widget.homeworkId,
        'odev_id': widget.homeworkId,

        'odev_baslik': (homework['baslik'] ?? homework['odev_baslik'] ?? '')
            .toString(),
        'baslik': (homework['baslik'] ?? homework['odev_baslik'] ?? '')
            .toString(),

        'ogretmen_id': (homework['ogretmen_id'] ?? '').toString(),
        'ogretmen_ad': (homework['ogretmen_ad'] ?? '').toString(),

        'ogrenci_id': widget.user.id,
        'ogrenci_ad': widget.user.adSoyad,
        'ogrenci_no': widget.user.girisNumarasi,

        'sinif_id': widget.user.sinifId,
        'sinif_ad': widget.user.sinifAd,

        'ders_id': (homework['ders_id'] ?? '').toString(),
        'ders_ad': (homework['ders_ad'] ?? '').toString(),

        'cevap_metni': answer,
        'teslim_linki': link,
        'link': link,
        'teslim_gorsel_url': photoUrl,
        'cevap_gorsel_url': photoUrl,
        'gorsel_url': photoUrl,
        'gorsel_adi': _photoName ?? '',

        'durum': late ? 'GEC_TESLIM' : 'TESLIM_EDILDI',
        'puan': null,
        'ogretmen_notu': '',

        'teslim_tarihi': DateTime.now().toIso8601String(),
        'created_at': DateTime.now().toIso8601String(),
        'updated_at': DateTime.now().toIso8601String(),
      });

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Ödev teslim edildi.'),
          backgroundColor: AppColors.success,
        ),
      );

      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Teslim başarısız: $e'),
          backgroundColor: AppColors.danger,
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final homework = widget.homeworkData;
    final title = (homework['baslik'] ?? homework['odev_baslik'] ?? '-')
        .toString();

    return AppShell(
      user: widget.user,
      title: 'Ödev Teslim Et',
      subtitle: title,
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
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 24,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '${homework['ders_ad'] ?? '-'} • ${homework['ogretmen_ad'] ?? '-'}',
                  style: const TextStyle(
                    color: AppColors.textSoft,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          PremiumCard(
            radius: 28,
            child: Column(
              children: [
                TextField(
                  controller: _answerController,
                  minLines: 7,
                  maxLines: 12,
                  decoration: const InputDecoration(
                    labelText: 'Cevap metni',
                    hintText: 'Ödev cevabını buraya yaz.',
                    prefixIcon: Icon(Icons.notes_outlined),
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _linkController,
                  decoration: const InputDecoration(
                    labelText: 'Teslim linki',
                    hintText: 'İsteğe bağlı bağlantı',
                    prefixIcon: Icon(Icons.link_outlined),
                  ),
                ),
                const SizedBox(height: 20),
                _CameraSubmissionCard(
                  photoBytes: _photoBytes,
                  photoName: _photoName,
                  onTakePhoto: _saving ? null : _takePhoto,
                  onRemove: _saving
                      ? null
                      : () {
                          setState(() {
                            _photoBytes = null;
                            _photoName = null;
                            _photoMime = null;
                          });
                        },
                ),
                const SizedBox(height: 20),
                ElevatedButton.icon(
                  onPressed: _saving ? null : _submit,
                  icon: _saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.upload_file_outlined),
                  label: const Text('Teslimi Gönder'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CameraSubmissionCard extends StatelessWidget {
  final Uint8List? photoBytes;
  final String? photoName;
  final VoidCallback? onTakePhoto;
  final VoidCallback? onRemove;

  const _CameraSubmissionCard({
    required this.photoBytes,
    required this.photoName,
    required this.onTakePhoto,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final hasPhoto = photoBytes != null;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.052),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.white.withValues(alpha: 0.10)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppColors.accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: AppColors.accent.withValues(alpha: 0.24),
                  ),
                ),
                child: const Icon(
                  Icons.photo_camera_outlined,
                  color: AppColors.accent,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Kamera ile teslim fotoğrafı',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: 14,
                      ),
                    ),
                    SizedBox(height: 3),
                    Text(
                      'İzin istenir, kamera açılır, fotoğraf öğretmene gider.',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: AppColors.muted,
                        fontWeight: FontWeight.w600,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (hasPhoto) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.memory(photoBytes!, height: 190, fit: BoxFit.cover),
            ),
            const SizedBox(height: 10),
            Text(
              photoName ?? 'kamera-fotografi.jpg',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppColors.textSoft,
                fontWeight: FontWeight.w700,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 12),
          ],
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onTakePhoto,
                  icon: Icon(
                    hasPhoto
                        ? Icons.camera_alt_outlined
                        : Icons.photo_camera_outlined,
                  ),
                  label: Text(hasPhoto ? 'Yeniden çek' : 'Kamerayı aç'),
                ),
              ),
              if (hasPhoto) ...[
                const SizedBox(width: 10),
                IconButton(
                  tooltip: 'Fotoğrafı kaldır',
                  onPressed: onRemove,
                  icon: const Icon(
                    Icons.delete_outline,
                    color: AppColors.danger,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
