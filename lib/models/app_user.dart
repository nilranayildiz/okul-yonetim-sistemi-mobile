class AppUser {
  final String id;
  final String rol;
  final String adSoyad;
  final String girisNumarasi;
  final String telefon;
  final bool aktifMi;

  final String okulNo;
  final String ogretmenNo;
  final String brans;

  final String sinifId;
  final String sinifAd;

  final String ogrenciId;
  final String ogrenciAd;
  final String ogrenciNo;

  const AppUser({
    required this.id,
    required this.rol,
    required this.adSoyad,
    required this.girisNumarasi,
    required this.telefon,
    required this.aktifMi,
    required this.okulNo,
    required this.ogretmenNo,
    required this.brans,
    required this.sinifId,
    required this.sinifAd,
    required this.ogrenciId,
    required this.ogrenciAd,
    required this.ogrenciNo,
  });

  bool get isAdmin => rol == 'ADMIN';
  bool get isTeacher => rol == 'OGRETMEN';
  bool get isStudent => rol == 'OGRENCI';
  bool get isParent => rol == 'VELI';

  String get rolYazisi {
    switch (rol) {
      case 'ADMIN':
        return 'Yönetici';
      case 'OGRETMEN':
        return 'Öğretmen';
      case 'OGRENCI':
        return 'Öğrenci';
      case 'VELI':
        return 'Veli';
      default:
        return rol;
    }
  }

  factory AppUser.fromMap(String id, Map<String, dynamic> data) {
    return AppUser(
      id: id,
      rol: (data['rol'] ?? '').toString(),
      adSoyad: (data['ad_soyad'] ?? '').toString(),
      girisNumarasi: (data['giris_numarasi'] ?? '').toString(),
      telefon: (data['telefon'] ?? '').toString(),
      aktifMi: data['aktif_mi'] == null ? true : data['aktif_mi'] == true,
      okulNo: (data['okul_no'] ?? '').toString(),
      ogretmenNo: (data['ogretmen_no'] ?? '').toString(),
      brans: (data['brans'] ?? '').toString(),
      sinifId: (data['sinif_id'] ?? '').toString(),
      sinifAd: (data['sinif_ad'] ?? '').toString(),
      ogrenciId: (data['ogrenci_id'] ?? '').toString(),
      ogrenciAd: (data['ogrenci_ad'] ?? '').toString(),
      ogrenciNo: (data['ogrenci_no'] ?? '').toString(),
    );
  }

  Map<String, String> toSessionMap() {
    return {
      'id': id,
      'rol': rol,
      'adSoyad': adSoyad,
      'girisNumarasi': girisNumarasi,
      'sinifId': sinifId,
      'sinifAd': sinifAd,
      'ogrenciId': ogrenciId,
      'ogrenciNo': ogrenciNo,
    };
  }
}