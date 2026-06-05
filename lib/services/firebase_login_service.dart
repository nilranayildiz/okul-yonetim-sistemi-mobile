import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/app_user.dart';

class FirebaseLoginService {
  FirebaseLoginService._();

  static final FirebaseLoginService instance = FirebaseLoginService._();

  final FirebaseFirestore _db = FirebaseFirestore.instance;

  static const String _sessionUserIdKey = 'session_user_id';

  Future<AppUser?> login({
    required String girisNumarasi,
    required String sifre,
    bool rememberMe = true,
  }) async {
    final cleanLogin = girisNumarasi.trim();
    final cleanPassword = sifre.trim();

    if (cleanLogin.isEmpty || cleanPassword.isEmpty) {
      throw Exception('Giriş numarası ve şifre zorunludur.');
    }

    final query = await _db
        .collection('users')
        .where('giris_numarasi', isEqualTo: cleanLogin)
        .limit(1)
        .get();

    if (query.docs.isEmpty) {
      throw Exception('Giriş numarası veya şifre hatalı.');
    }

    final doc = query.docs.first;
    final data = doc.data();
    final user = AppUser.fromMap(doc.id, data);

    if (!user.aktifMi) {
      throw Exception('Bu kullanıcı pasif durumda.');
    }

    final hash = (data['sifre_hash'] ?? '').toString();

    final isValid = _verifyPassword(password: cleanPassword, storedHash: hash);

    if (!isValid) {
      throw Exception('Giriş numarası veya şifre hatalı.');
    }

    final prefs = await SharedPreferences.getInstance();
    if (rememberMe) {
      await prefs.setString(_sessionUserIdKey, user.id);
    } else {
      await prefs.remove(_sessionUserIdKey);
    }

    return user;
  }

  Future<AppUser?> getSavedUser() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString(_sessionUserIdKey);

    if (userId == null || userId.isEmpty) {
      return null;
    }

    final doc = await _db.collection('users').doc(userId).get();

    if (!doc.exists || doc.data() == null) {
      await logout();
      return null;
    }

    final user = AppUser.fromMap(doc.id, doc.data()!);

    if (!user.aktifMi) {
      await logout();
      return null;
    }

    return user;
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_sessionUserIdKey);
  }

  bool _verifyPassword({required String password, required String storedHash}) {
    if (storedHash.trim().isEmpty) {
      return false;
    }

    final value = storedHash.trim();

    if (value == password) {
      return true;
    }

    final plainSha256 = sha256.convert(utf8.encode(password)).toString();

    if (plainSha256 == value) {
      return true;
    }

    if (value.contains(r'$')) {
      final parts = value.split(r'$');

      if (parts.length >= 2) {
        final salt = parts.first;
        final hash = parts.sublist(1).join(r'$');

        final saltPassword = sha256
            .convert(utf8.encode('$salt$password'))
            .toString();
        final passwordSalt = sha256
            .convert(utf8.encode('$password$salt'))
            .toString();

        if (hash == saltPassword || hash == passwordSalt) {
          return true;
        }
      }
    }

    return false;
  }
}
