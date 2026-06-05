import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../models/app_user.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_shell.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/premium_card.dart';
import '../../widgets/stat_card.dart';

class AdminReportsScreen extends StatefulWidget {
  final AppUser user;
  final bool showBack;
  final bool showLogout;

  const AdminReportsScreen({
    super.key,
    required this.user,
    this.showBack = true,
    this.showLogout = false,
  });

  @override
  State<AdminReportsScreen> createState() => _AdminReportsScreenState();
}

class _AdminReportsScreenState extends State<AdminReportsScreen> {
  final _searchController = TextEditingController();

  String search = '';
  String statusFilter = 'HEPSI';
  DateTime? startDate;
  DateTime? endDate;
  bool newestFirst = true;

  @override
  void dispose() {
    _searchController.dispose();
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

  String _formatDay(DateTime? value) {
    if (value == null) return 'Seçilmedi';

    return DateFormat('dd.MM.yyyy', 'tr_TR').format(value);
  }

  Future<void> _pickDate({required bool start}) async {
    final current = start ? startDate : endDate;
    final now = DateTime.now();

    final picked = await showDatePicker(
      context: context,
      initialDate: current ?? now,
      firstDate: DateTime(2020),
      lastDate: DateTime(now.year + 2),
      builder: (context, child) {
        return Theme(
          data: ThemeData.dark().copyWith(
            colorScheme: const ColorScheme.dark(
              primary: AppColors.primary3,
              surface: AppColors.surface,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked == null) return;

    setState(() {
      if (start) {
        startDate = DateTime(picked.year, picked.month, picked.day);
      } else {
        endDate = DateTime(picked.year, picked.month, picked.day, 23, 59, 59);
      }
    });
  }

  void _clearFilters() {
    setState(() {
      _searchController.clear();
      search = '';
      statusFilter = 'HEPSI';
      startDate = null;
      endDate = null;
      newestFirst = true;
    });
  }

  String _statusText(String value) {
    switch (value) {
      case 'TESLIM_EDILDI':
        return 'Teslim Edildi';
      case 'GEC_TESLIM':
        return 'Geç Teslim';
      case 'KONTROL_EDILDI':
        return 'Kontrol Edildi';
      case 'REDDEDILDI':
        return 'Reddedildi';
      default:
        return value.isEmpty ? '-' : value;
    }
  }

  Widget _filterChip(String value, String label) {
    final selected = statusFilter == value;

    return ChoiceChip(
      selected: selected,
      label: Text(label),
      selectedColor: AppColors.primary.withValues(alpha: 0.30),
      backgroundColor: Colors.white.withValues(alpha: 0.06),
      labelStyle: TextStyle(
        color: selected ? Colors.white : AppColors.muted,
        fontWeight: FontWeight.w900,
      ),
      side: BorderSide(
        color: selected
            ? AppColors.primary3.withValues(alpha: 0.35)
            : Colors.white.withValues(alpha: 0.10),
      ),
      onSelected: (_) => setState(() => statusFilter = value),
    );
  }

  Widget _dateButton({
    required String label,
    required DateTime? value,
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
            const Icon(
              Icons.calendar_month_outlined,
              color: AppColors.primary3,
              size: 20,
            ),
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
                    _formatDay(value),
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

  Widget _sortButton(bool newest, String label) {
    final selected = newestFirst == newest;

    return Expanded(
      child: FilledButton.tonalIcon(
        onPressed: () => setState(() => newestFirst = newest),
        icon: Icon(
          newest ? Icons.south_outlined : Icons.north_outlined,
          size: 18,
        ),
        label: Text(label, overflow: TextOverflow.ellipsis),
        style: FilledButton.styleFrom(
          backgroundColor: selected
              ? AppColors.primary.withValues(alpha: 0.34)
              : Colors.white.withValues(alpha: 0.06),
          foregroundColor: selected ? Colors.white : AppColors.muted,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppShell(
      user: widget.user,
      title: 'Mobil Raporlar',
      subtitle: 'Teslim ve puan özeti',
      showLogout: widget.showLogout,
      actions: [
        if (widget.showBack)
          IconButton.filledTonal(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.arrow_back),
          ),
      ],
      child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('submissions')
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Padding(
              padding: const EdgeInsets.all(18),
              child: EmptyState(
                icon: Icons.error_outline,
                title: 'Raporlar yüklenemedi',
                message: snapshot.error.toString(),
              ),
            );
          }

          if (!snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.primary3),
            );
          }

          var docs = snapshot.data!.docs;

          if (statusFilter != 'HEPSI') {
            docs = docs.where((doc) {
              return (doc.data()['durum'] ?? '') == statusFilter;
            }).toList();
          }

          if (search.trim().isNotEmpty) {
            final s = search.trim().toLowerCase();

            docs = docs.where((doc) {
              final data = doc.data();

              final text = [
                data['ogrenci_ad'],
                data['ogrenci_no'],
                data['sinif_ad'],
                data['ders_ad'],
                data['odev_baslik'],
                data['ogretmen_ad'],
                data['ogretmen_notu'],
                data['durum'],
              ].join(' ').toLowerCase();

              return text.contains(s);
            }).toList();
          }

          if (startDate != null || endDate != null) {
            docs = docs.where((doc) {
              final date = _parseDate(
                doc.data()['teslim_tarihi'] ?? doc.data()['created_at'],
              );

              if (date == null) return false;
              if (startDate != null && date.isBefore(startDate!)) {
                return false;
              }
              if (endDate != null && date.isAfter(endDate!)) return false;

              return true;
            }).toList();
          }

          docs.sort((a, b) {
            final ad =
                _parseDate(
                  a.data()['teslim_tarihi'] ?? a.data()['created_at'],
                ) ??
                DateTime(1900);
            final bd =
                _parseDate(
                  b.data()['teslim_tarihi'] ?? b.data()['created_at'],
                ) ??
                DateTime(1900);

            return newestFirst ? bd.compareTo(ad) : ad.compareTo(bd);
          });

          final total = docs.length;
          final delivered = docs
              .where((d) => (d.data()['durum'] ?? '') == 'TESLIM_EDILDI')
              .length;
          final checked = docs
              .where((d) => (d.data()['durum'] ?? '') == 'KONTROL_EDILDI')
              .length;
          final late = docs
              .where((d) => (d.data()['durum'] ?? '') == 'GEC_TESLIM')
              .length;
          final rejected = docs
              .where((d) => (d.data()['durum'] ?? '') == 'REDDEDILDI')
              .length;
          final scored = docs
              .where(
                (d) =>
                    d.data()['puan'] != null &&
                    d.data()['puan'].toString().isNotEmpty,
              )
              .length;

          return ListView(
            padding: const EdgeInsets.all(18),
            children: [
              PremiumCard(
                radius: 28,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Teslim Raporu',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: 29,
                        letterSpacing: -0.7,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Mobil raporda PDF ve yazdırma yoktur. Teslim verileri Firestore üzerinden anlık görüntülenir.',
                      style: TextStyle(
                        color: AppColors.textSoft.withValues(alpha: 0.82),
                        height: 1.55,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _searchController,
                      onChanged: (value) => setState(() => search = value),
                      decoration: const InputDecoration(
                        hintText: 'Öğrenci, ödev, ders ara...',
                        prefixIcon: Icon(Icons.search),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _filterChip('HEPSI', 'Hepsi'),
                        _filterChip('TESLIM_EDILDI', 'Teslim'),
                        _filterChip('GEC_TESLIM', 'Geç'),
                        _filterChip('KONTROL_EDILDI', 'Kontrol'),
                        _filterChip('REDDEDILDI', 'Red'),
                      ],
                    ),
                    const SizedBox(height: 14),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final twoColumns = constraints.maxWidth >= 520;

                        final dateFields = [
                          _dateButton(
                            label: 'Başlangıç',
                            value: startDate,
                            onTap: () => _pickDate(start: true),
                          ),
                          _dateButton(
                            label: 'Bitiş',
                            value: endDate,
                            onTap: () => _pickDate(start: false),
                          ),
                        ];

                        if (!twoColumns) {
                          return Column(
                            children: [
                              dateFields[0],
                              const SizedBox(height: 10),
                              dateFields[1],
                            ],
                          );
                        }

                        return Row(
                          children: [
                            Expanded(child: dateFields[0]),
                            const SizedBox(width: 10),
                            Expanded(child: dateFields[1]),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        _sortButton(true, 'Yeni önce'),
                        const SizedBox(width: 10),
                        _sortButton(false, 'Eski önce'),
                      ],
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: _clearFilters,
                        icon: const Icon(Icons.refresh_outlined),
                        label: const Text('Filtreleri temizle'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.textSoft,
                          side: BorderSide(
                            color: Colors.white.withValues(alpha: 0.16),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              LayoutBuilder(
                builder: (context, constraints) {
                  final cross = constraints.maxWidth >= 760 ? 3 : 2;

                  final cards = [
                    StatCard(
                      title: 'Toplam',
                      value: total.toString(),
                      subtitle: 'Teslim kaydı',
                      icon: Icons.upload_file_outlined,
                    ),
                    StatCard(
                      title: 'Teslim',
                      value: delivered.toString(),
                      subtitle: 'Teslim edildi',
                      icon: Icons.assignment_turned_in_outlined,
                    ),
                    StatCard(
                      title: 'Kontrol',
                      value: checked.toString(),
                      subtitle: 'Kontrol edildi',
                      icon: Icons.fact_check_outlined,
                    ),
                    StatCard(
                      title: 'Geç',
                      value: late.toString(),
                      subtitle: 'Geç teslim',
                      icon: Icons.timer_off_outlined,
                    ),
                    StatCard(
                      title: 'Red',
                      value: rejected.toString(),
                      subtitle: 'Reddedildi',
                      icon: Icons.cancel_outlined,
                    ),
                    StatCard(
                      title: 'Notlu',
                      value: scored.toString(),
                      subtitle: 'Puan girilmiş',
                      icon: Icons.grade_outlined,
                    ),
                  ];

                  return GridView.builder(
                    itemCount: cards.length,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: cross,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      childAspectRatio: constraints.maxWidth >= 760
                          ? 1.20
                          : 0.98,
                    ),
                    itemBuilder: (context, index) => cards[index],
                  );
                },
              ),
              const SizedBox(height: 14),
              if (docs.isEmpty)
                const EmptyState(
                  icon: Icons.analytics_outlined,
                  title: 'Rapor verisi yok',
                  message: 'Seçilen filtrelere uygun teslim kaydı bulunamadı.',
                )
              else
                PremiumCard(
                  radius: 28,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Teslim Listesi',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w900,
                          fontSize: 22,
                        ),
                      ),
                      const SizedBox(height: 14),
                      ...docs.map((doc) {
                        final data = doc.data();

                        final student = (data['ogrenci_ad'] ?? '-').toString();
                        final homework = (data['odev_baslik'] ?? '-')
                            .toString();
                        final lesson = (data['ders_ad'] ?? '-').toString();
                        final score =
                            data['puan'] == null ||
                                data['puan'].toString().isEmpty
                            ? 'Not yok'
                            : '${data['puan']}/100';
                        final status = _statusText(
                          (data['durum'] ?? '').toString(),
                        );

                        return Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.055),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.09),
                            ),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 38,
                                height: 38,
                                decoration: BoxDecoration(
                                  color: AppColors.primary.withValues(
                                    alpha: 0.14,
                                  ),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: AppColors.primary3.withValues(
                                      alpha: 0.18,
                                    ),
                                  ),
                                ),
                                child: const Icon(
                                  Icons.assignment_turned_in_outlined,
                                  color: AppColors.primary3,
                                  size: 21,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      student,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '$homework • $lesson',
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: AppColors.muted,
                                        fontWeight: FontWeight.w600,
                                        height: 1.3,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      '${_formatDate(data['teslim_tarihi'] ?? data['created_at'])} • $status',
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: AppColors.muted,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              ConstrainedBox(
                                constraints: const BoxConstraints(maxWidth: 76),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.06),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    score,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      color: AppColors.textSoft,
                                      fontWeight: FontWeight.w900,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
