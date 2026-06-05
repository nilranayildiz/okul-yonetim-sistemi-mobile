import 'package:cloud_firestore/cloud_firestore.dart';

import 'password_service.dart';

class PasswordResetRequest {
  final String id;
  final String userId;
  final String adSoyad;
  final String girisNumarasi;

  const PasswordResetRequest({
    required this.id,
    required this.userId,
    required this.adSoyad,
    required this.girisNumarasi,
  });

  factory PasswordResetRequest.fromDoc(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data();

    return PasswordResetRequest(
      id: doc.id,
      userId: (data['user_id'] ?? '').toString(),
      adSoyad: (data['ad_soyad'] ?? '').toString(),
      girisNumarasi: (data['giris_numarasi'] ?? '').toString(),
    );
  }
}

class PasswordResetService {
  PasswordResetService._();

  static final PasswordResetService instance = PasswordResetService._();

  final FirebaseFirestore _db = FirebaseFirestore.instance;

  static const Set<String> _allowedRoles = {'OGRETMEN', 'OGRENCI', 'VELI'};

  Future<void> createRequest({
    required String rol,
    required String adSoyad,
    required String girisNumarasi,
  }) async {
    final cleanRole = rol.trim().toUpperCase();
    final cleanName = adSoyad.trim().split(RegExp(r'\s+')).join(' ');
    final cleanLogin = girisNumarasi.trim();

    if (!_allowedRoles.contains(cleanRole)) {
      throw Exception('Lutfen ogrenci, veli veya ogretmen rolunu secin.');
    }

    if (cleanName.isEmpty || cleanLogin.isEmpty) {
      throw Exception('Ad soyad ve numara alanlari zorunludur.');
    }

    final userDoc = await _findUserByLogin(cleanLogin);

    if (userDoc == null) {
      throw Exception('Bu bilgilerle eslesen kullanici bulunamadi.');
    }

    final user = userDoc.data();
    final userName = (user['ad_soyad'] ?? '').toString().trim().toLowerCase();
    final sameName = userName == cleanName.toLowerCase();
    final sameRole = (user['rol'] ?? '').toString() == cleanRole;

    if (!sameRole || !sameName) {
      throw Exception(
        'Ad soyad, numara ve rol ayni kullaniciya ait olmalidir.',
      );
    }

    if (user['aktif_mi'] == false) {
      throw Exception(
        'Bu kullanici pasif durumda oldugu icin talep gonderilemez.',
      );
    }

    final existing = await _db
        .collection('password_requests')
        .where('user_id', isEqualTo: userDoc.id)
        .get();

    final hasActive = existing.docs.any((doc) {
      final status = (doc.data()['durum'] ?? '').toString();
      return status == 'BEKLIYOR' || status == 'ONAYLANDI';
    });

    if (hasActive) {
      throw Exception('Bu kullanici icin zaten aktif bir sifre talebi var.');
    }

    final now = _nowIso();

    await _db.collection('password_requests').add({
      'user_id': userDoc.id,
      'ad_soyad': user['ad_soyad'] ?? cleanName,
      'giris_numarasi': user['giris_numarasi'] ?? cleanLogin,
      'rol': user['rol'] ?? cleanRole,
      'durum': 'BEKLIYOR',
      'aktif_mi': true,
      'aktivasyon_kodu': '',
      'islem_tarihi': '',
      'created_at': now,
      'updated_at': now,
    });
  }

  Future<PasswordResetRequest?> findApprovedRequest({
    required String girisNumarasi,
    required String aktivasyonKodu,
  }) async {
    final cleanLogin = girisNumarasi.trim();
    final cleanCode = aktivasyonKodu.trim().toUpperCase();

    if (cleanLogin.isEmpty || cleanCode.isEmpty) {
      return null;
    }

    final userDoc = await _findUserByLogin(cleanLogin);

    if (userDoc == null || userDoc.data()['aktif_mi'] == false) {
      return null;
    }

    final snap = await _db
        .collection('password_requests')
        .where('user_id', isEqualTo: userDoc.id)
        .get();

    for (final doc in snap.docs) {
      final data = doc.data();

      if ((data['durum'] ?? '').toString() == 'ONAYLANDI' &&
          data['aktif_mi'] != false &&
          (data['aktivasyon_kodu'] ?? '').toString().trim().toUpperCase() ==
              cleanCode) {
        return PasswordResetRequest.fromDoc(doc);
      }
    }

    return null;
  }

  Future<void> changePasswordWithCode({
    required PasswordResetRequest request,
    required String newPassword,
  }) async {
    final cleanPassword = newPassword.trim();

    if (cleanPassword.length < 6) {
      throw Exception('Sifre en az 6 karakter olmalidir.');
    }

    final requestRef = _db.collection('password_requests').doc(request.id);
    final userRef = _db.collection('users').doc(request.userId);
    final requestDoc = await requestRef.get();

    if (!requestDoc.exists || requestDoc.data() == null) {
      throw Exception('Sifre yenileme talebi gecersiz.');
    }

    final data = requestDoc.data()!;

    if ((data['durum'] ?? '').toString() != 'ONAYLANDI' ||
        data['aktif_mi'] == false ||
        (data['aktivasyon_kodu'] ?? '').toString().trim().isEmpty) {
      throw Exception('Aktivasyon kodu kullanilamaz durumda.');
    }

    final now = _nowIso();
    final batch = _db.batch();

    batch.update(userRef, {
      'sifre_hash': PasswordService.createPasswordHash(cleanPassword),
      'updated_at': now,
    });
    batch.update(requestRef, {
      'durum': 'KULLANILDI',
      'aktif_mi': false,
      'aktivasyon_kodu': '',
      'islem_tarihi': now,
      'updated_at': now,
    });

    await batch.commit();
  }

  Future<QueryDocumentSnapshot<Map<String, dynamic>>?> _findUserByLogin(
    String girisNumarasi,
  ) async {
    final snap = await _db
        .collection('users')
        .where('giris_numarasi', isEqualTo: girisNumarasi)
        .limit(1)
        .get();

    if (snap.docs.isEmpty) {
      return null;
    }

    return snap.docs.first;
  }

  String _nowIso() => DateTime.now().toUtc().toIso8601String();
}
