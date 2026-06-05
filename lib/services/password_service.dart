import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';

class PasswordService {
  PasswordService._();

  static String createPasswordHash(String password) {
    final cleanPassword = password.trim();

    if (cleanPassword.isEmpty) {
      throw Exception('Şifre boş olamaz.');
    }

    final salt = _createSalt();
    final hash = sha256.convert(utf8.encode('$salt$cleanPassword')).toString();

    return '$salt\$$hash';
  }

  static String _createSalt() {
    const chars = 'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    final random = Random.secure();

    return List.generate(
      16,
      (_) => chars[random.nextInt(chars.length)],
    ).join();
  }
}