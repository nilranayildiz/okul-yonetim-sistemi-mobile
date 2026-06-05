import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../models/app_user.dart';
import '../../services/password_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_shell.dart';
import '../../widgets/premium_card.dart';

class AdminUserFormScreen extends StatefulWidget {
  final AppUser user;
  final String? userId;
  final Map<String, dynamic>? initialData;

  const AdminUserFormScreen({
    super.key,
    required this.user,
    this.userId,
    this.initialData,
  });

  bool get isEdit => userId != null && userId!.isNotEmpty;

  @override
  State<AdminUserFormScreen> createState() => _AdminUserFormScreenState();
}

class _AdminUserFormScreenState extends State<AdminUserFormScreen> {
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();

  final _teacherNoController = TextEditingController();
  final _branchController = TextEditingController();

  final _schoolNoController = TextEditingController();
  final _childSchoolNoController = TextEditingController();

  bool _saving = false;
  bool _hidePassword = true;

  String _role = 'OGRENCI';
  String? _selectedClassId;
  List<QueryDocumentSnapshot<Map<String, dynamic>>> _classes = [];

  @override
  void initState() {
    super.initState();
    _loadClasses();

    final data = widget.initialData;

    if (data != null) {
      _role = (data['rol'] ?? 'OGRENCI').toString();
      _nameController.text = (data['ad_soyad'] ?? '').toString();
      _phoneController.text = (data['telefon'] ?? '').toString();
      _teacherNoController.text = (data['ogretmen_no'] ?? '').toString();
      _branchController.text = (data['brans'] ?? '').toString();
      _schoolNoController.text = (data['okul_no'] ?? '').toString();
      _childSchoolNoController.text = (data['ogrenci_no'] ?? '').toString();

      final classId = (data['sinif_id'] ?? '').toString();
      _selectedClassId = classId.isEmpty ? null : classId;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _teacherNoController.dispose();
    _branchController.dispose();
    _schoolNoController.dispose();
    _childSchoolNoController.dispose();
    super.dispose();
  }

  Future<void> _loadClasses() async {
    final snap = await FirebaseFirestore.instance.collection('classes').get();

    final docs = snap.docs.toList();

    docs.sort((a, b) {
      final aa = (a.data()['ad'] ?? '').toString();
      final bb = (b.data()['ad'] ?? '').toString();
      return aa.compareTo(bb);
    });

    if (!mounted) return;

    setState(() {
      _classes = docs;

      if (_selectedClassId != null &&
          !_classes.any((doc) => doc.id == _selectedClassId)) {
        _selectedClassId = null;
      }
    });
  }

  String _digitsOnly(String value) {
    return value.replaceAll(RegExp(r'\D'), '');
  }

  String _formatPhone(String value) {
    var digits = _digitsOnly(value);

    if (digits.startsWith('90')) {
      digits = digits.substring(2);
    }

    if (digits.isNotEmpty && !digits.startsWith('0')) {
      digits = '0$digits';
    }

    if (digits.length > 11) {
      digits = digits.substring(0, 11);
    }

    final p1 = digits.substring(0, digits.isNotEmpty ? 1 : digits.length);
    final p2 = digits.length > 1
        ? digits.substring(1, digits.length >= 4 ? 4 : digits.length)
        : '';
    final p3 = digits.length > 4
        ? digits.substring(4, digits.length >= 7 ? 7 : digits.length)
        : '';
    final p4 = digits.length > 7
        ? digits.substring(7, digits.length >= 9 ? 9 : digits.length)
        : '';
    final p5 = digits.length > 9
        ? digits.substring(9, digits.length >= 11 ? 11 : digits.length)
        : '';

    var result = p1;

    if (p2.isNotEmpty) {
      result += ' ($p2';
    }

    if (p2.length == 3) {
      result += ')';
    }

    if (p3.isNotEmpty) {
      result += ' $p3';
    }

    if (p4.isNotEmpty) {
      result += ' $p4';
    }

    if (p5.isNotEmpty) {
      result += ' $p5';
    }

    return result;
  }

  Future<QueryDocumentSnapshot<Map<String, dynamic>>?> _findStudentBySchoolNo(
    String schoolNo,
  ) async {
    final clean = schoolNo.trim();

    if (clean.isEmpty) return null;

    final snap = await FirebaseFirestore.instance
        .collection('users')
        .where('rol', isEqualTo: 'OGRENCI')
        .where('okul_no', isEqualTo: clean)
        .limit(1)
        .get();

    if (snap.docs.isNotEmpty) return snap.docs.first;

    final snap2 = await FirebaseFirestore.instance
        .collection('users')
        .where('rol', isEqualTo: 'OGRENCI')
        .where('giris_numarasi', isEqualTo: clean)
        .limit(1)
        .get();

    if (snap2.docs.isNotEmpty) return snap2.docs.first;

    return null;
  }

  Future<bool> _loginNumberExists(String loginNumber) async {
    final snap = await FirebaseFirestore.instance
        .collection('users')
        .where('giris_numarasi', isEqualTo: loginNumber)
        .limit(2)
        .get();

    for (final doc in snap.docs) {
      if (doc.id != widget.userId) {
        return true;
      }
    }

    return false;
  }

  void _changeRole(String value) {
    if (value == _role) return;

    setState(() {
      _role = value;
      _teacherNoController.clear();
      _branchController.clear();
      _schoolNoController.clear();
      _childSchoolNoController.clear();
      _selectedClassId = null;
      _passwordController.clear();
      _hidePassword = true;
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _saving = true);

    try {
      final name = _nameController.text.trim();
      final phone = _phoneController.text.trim();
      final password = _passwordController.text.trim();

      String loginNumber = '';
      Map<String, dynamic> roleData = {};

      if (_role == 'ADMIN') {
        loginNumber = widget.isEdit
            ? (widget.initialData?['giris_numarasi'] ?? 'admin').toString()
            : 'admin';

        roleData = {
          'okul_no': '',
          'ogretmen_no': '',
          'brans': '',
          'sinif_id': '',
          'sinif_ad': '',
          'ogrenci_id': '',
          'ogrenci_ad': '',
          'ogrenci_no': '',
        };
      }

      if (_role == 'OGRETMEN') {
        final teacherNo = _teacherNoController.text.trim();

        loginNumber = teacherNo;

        roleData = {
          'okul_no': '',
          'ogretmen_no': teacherNo,
          'brans': _branchController.text.trim(),
          'sinif_id': '',
          'sinif_ad': '',
          'ogrenci_id': '',
          'ogrenci_ad': '',
          'ogrenci_no': '',
        };
      }

      if (_role == 'OGRENCI') {
        final schoolNo = _schoolNoController.text.trim();
        final classDoc =
            _classes.where((doc) => doc.id == _selectedClassId).isEmpty
            ? null
            : _classes.firstWhere((doc) => doc.id == _selectedClassId);

        loginNumber = schoolNo;

        roleData = {
          'okul_no': schoolNo,
          'ogretmen_no': '',
          'brans': '',
          'sinif_id': classDoc?.id ?? '',
          'sinif_ad': (classDoc?.data()['ad'] ?? '').toString(),
          'ogrenci_id': '',
          'ogrenci_ad': '',
          'ogrenci_no': '',
        };
      }

      if (_role == 'VELI') {
        final childNo = _childSchoolNoController.text.trim();
        final studentDoc = await _findStudentBySchoolNo(childNo);

        if (studentDoc == null) {
          throw Exception('Bu okul numarasına ait öğrenci bulunamadı.');
        }

        final student = studentDoc.data();

        loginNumber = 'veli-$childNo';

        roleData = {
          'okul_no': '',
          'ogretmen_no': '',
          'brans': '',
          'sinif_id': (student['sinif_id'] ?? '').toString(),
          'sinif_ad': (student['sinif_ad'] ?? '').toString(),
          'ogrenci_id': studentDoc.id,
          'ogrenci_ad': (student['ad_soyad'] ?? '').toString(),
          'ogrenci_no': childNo,
        };
      }

      if (loginNumber.trim().isEmpty) {
        throw Exception('Giriş numarası üretilemedi.');
      }

      final exists = await _loginNumberExists(loginNumber);

      if (exists) {
        throw Exception('Bu giriş numarası zaten kullanılıyor: $loginNumber');
      }

      final payload = <String, dynamic>{
        'rol': _role,
        'ad_soyad': name,
        'telefon': phone,
        'giris_numarasi': loginNumber,
        'aktif_mi': true,
        'updated_at': DateTime.now().toIso8601String(),
        ...roleData,
      };

      if (!widget.isEdit || password.isNotEmpty) {
        payload['sifre_hash'] = PasswordService.createPasswordHash(password);
      }

      if (widget.isEdit) {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(widget.userId)
            .update(payload);
      } else {
        await FirebaseFirestore.instance.collection('users').add({
          ...payload,
          'created_at': DateTime.now().toIso8601String(),
        });
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.isEdit ? 'Kullanıcı güncellendi.' : 'Kullanıcı oluşturuldu.',
          ),
          backgroundColor: AppColors.success,
        ),
      );

      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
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
      title: widget.isEdit ? 'Kullanıcı Düzenle' : 'Kullanıcı Ekle',
      subtitle: 'Rol bazlı kullanıcı oluşturma',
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
                    Icons.people_alt_outlined,
                    color: AppColors.primary3,
                    size: 46,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    widget.isEdit
                        ? 'Kullanıcı Bilgisini Güncelle'
                        : 'Yeni Kullanıcı Oluştur',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      fontSize: 24,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Sicil numarası ve takma isim yok. Her kullanıcı kendi numarasıyla giriş yapar. Veli girişi veli-öğrenciNo şeklindedir.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColors.muted,
                      fontWeight: FontWeight.w600,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 22),

                  DropdownButtonFormField<String>(
                    initialValue: _role,
                    decoration: const InputDecoration(
                      labelText: 'Rol',
                      prefixIcon: Icon(Icons.verified_user_outlined),
                    ),
                    items: const [
                      DropdownMenuItem(value: 'ADMIN', child: Text('Admin')),
                      DropdownMenuItem(
                        value: 'OGRETMEN',
                        child: Text('Öğretmen'),
                      ),
                      DropdownMenuItem(
                        value: 'OGRENCI',
                        child: Text('Öğrenci'),
                      ),
                      DropdownMenuItem(value: 'VELI', child: Text('Veli')),
                    ],
                    onChanged: widget.isEdit
                        ? null
                        : (value) {
                            if (value == null) return;
                            _changeRole(value);
                          },
                  ),
                  const SizedBox(height: 14),

                  TextFormField(
                    controller: _nameController,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      labelText: 'Ad Soyad',
                      hintText: 'Örn: Ali Yılmaz',
                      prefixIcon: Icon(Icons.person_outline),
                    ),
                    validator: (value) {
                      if ((value ?? '').trim().isEmpty) {
                        return 'Ad soyad zorunludur.';
                      }

                      return null;
                    },
                  ),
                  const SizedBox(height: 14),

                  TextFormField(
                    controller: _phoneController,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'Telefon',
                      hintText: '0 (5xx) xxx xx xx',
                      prefixIcon: Icon(Icons.phone_outlined),
                    ),
                    onChanged: (value) {
                      final formatted = _formatPhone(value);

                      if (formatted != value) {
                        _phoneController.value = TextEditingValue(
                          text: formatted,
                          selection: TextSelection.collapsed(
                            offset: formatted.length,
                          ),
                        );
                      }
                    },
                  ),
                  const SizedBox(height: 14),

                  TextFormField(
                    controller: _passwordController,
                    obscureText: _hidePassword,
                    decoration: InputDecoration(
                      labelText: widget.isEdit ? 'Yeni Şifre' : 'Şifre',
                      hintText: widget.isEdit
                          ? 'Değişmeyecekse boş bırak'
                          : 'En az 6 karakter',
                      prefixIcon: const Icon(Icons.lock_outline),
                      suffixIcon: IconButton(
                        onPressed: () {
                          setState(() {
                            _hidePassword = !_hidePassword;
                          });
                        },
                        icon: Icon(
                          _hidePassword
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                        ),
                      ),
                    ),
                    validator: (value) {
                      final text = (value ?? '').trim();

                      if (!widget.isEdit && text.length < 6) {
                        return 'Şifre en az 6 karakter olmalıdır.';
                      }

                      if (widget.isEdit && text.isNotEmpty && text.length < 6) {
                        return 'Yeni şifre en az 6 karakter olmalıdır.';
                      }

                      return null;
                    },
                  ),

                  if (_role == 'OGRETMEN') ...[
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _teacherNoController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Öğretmen Numarası',
                        hintText: 'Örn: 2001',
                        prefixIcon: Icon(Icons.badge_outlined),
                      ),
                      validator: (value) {
                        if ((value ?? '').trim().isEmpty) {
                          return 'Öğretmen numarası zorunludur.';
                        }

                        return null;
                      },
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _branchController,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        labelText: 'Branş',
                        hintText: 'Örn: Matematik',
                        prefixIcon: Icon(Icons.menu_book_outlined),
                      ),
                    ),
                  ],

                  if (_role == 'OGRENCI') ...[
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _schoolNoController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Okul Numarası',
                        hintText: 'Örn: 1001',
                        prefixIcon: Icon(Icons.badge_outlined),
                      ),
                      validator: (value) {
                        if ((value ?? '').trim().isEmpty) {
                          return 'Okul numarası zorunludur.';
                        }

                        return null;
                      },
                    ),
                    const SizedBox(height: 14),
                    DropdownButtonFormField<String>(
                      initialValue: _selectedClassId,
                      decoration: const InputDecoration(
                        labelText: 'Sınıf',
                        prefixIcon: Icon(Icons.school_outlined),
                      ),
                      items: _classes.map((doc) {
                        final data = doc.data();

                        return DropdownMenuItem(
                          value: doc.id,
                          child: Text((data['ad'] ?? '-').toString()),
                        );
                      }).toList(),
                      onChanged: (value) {
                        setState(() {
                          _selectedClassId = value;
                        });
                      },
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Sınıf seçmelisin.';
                        }

                        return null;
                      },
                    ),
                  ],

                  if (_role == 'VELI') ...[
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _childSchoolNoController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Çocuğunun Okul Numarası',
                        hintText: 'Örn: 1001',
                        prefixIcon: Icon(Icons.family_restroom_outlined),
                      ),
                      validator: (value) {
                        if ((value ?? '').trim().isEmpty) {
                          return 'Çocuğun okul numarası zorunludur.';
                        }

                        return null;
                      },
                    ),
                  ],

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
