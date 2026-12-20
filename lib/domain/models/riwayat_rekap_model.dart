import 'absensi_model.dart';

int _toInt(dynamic value, [int fallback = 0]) {
  if (value is int) return value;
  if (value is num) return value.round();
  if (value is String) return int.tryParse(value) ?? fallback;
  return fallback;
}

bool _toBool(dynamic value, [bool fallback = false]) {
  if (value is bool) return value;
  if (value is int) return value != 0;
  if (value is String) {
    final lower = value.toLowerCase();
    if (lower == 'true' || lower == '1') return true;
    if (lower == 'false' || lower == '0') return false;
  }
  return fallback;
}

class PaginationMetaModel {
  const PaginationMetaModel({
    required this.currentPage,
    required this.lastPage,
    required this.perPage,
    required this.total,
  });

  final int currentPage;
  final int lastPage;
  final int perPage;
  final int total;

  bool get hasMore => currentPage < lastPage;

  factory PaginationMetaModel.fromJson(Map<String, dynamic> json) {
    return PaginationMetaModel(
      currentPage: _toInt(json['current_page'], 1),
      lastPage: _toInt(json['last_page'], 1),
      perPage: _toInt(json['per_page'], 15),
      total: _toInt(json['total']),
    );
  }
}

class RiwayatPageModel {
  const RiwayatPageModel({
    required this.items,
    required this.meta,
  });

  final List<AbsensiRecordModel> items;
  final PaginationMetaModel meta;

  factory RiwayatPageModel.fromJson(Map<String, dynamic> json) {
    final rawData = json['data'];
    final rawMeta = json['meta'];
    return RiwayatPageModel(
      items: rawData is List
          ? rawData
              .whereType<Map<String, dynamic>>()
              .map(AbsensiRecordModel.fromJson)
              .toList()
          : const [],
      meta: rawMeta is Map<String, dynamic>
          ? PaginationMetaModel.fromJson(rawMeta)
          : const PaginationMetaModel(
              currentPage: 1,
              lastPage: 1,
              perPage: 15,
              total: 0,
            ),
    );
  }
}

class RekapSummaryModel {
  const RekapSummaryModel({
    required this.hadir,
    required this.lengkap,
    required this.terlambat,
    required this.pulangCepat,
    required this.belumPulang,
    required this.tidakHadir,
    required this.izin,
    required this.sakit,
    required this.cuti,
    required this.dinasLuar,
    required this.kinerjaTerisi,
  });

  final int hadir;
  final int lengkap;
  final int terlambat;
  final int pulangCepat;
  final int belumPulang;
  final int tidakHadir;
  final int izin;
  final int sakit;
  final int cuti;
  final int dinasLuar;
  final int kinerjaTerisi;

  factory RekapSummaryModel.fromJson(Map<String, dynamic> json) {
    return RekapSummaryModel(
      hadir: _toInt(json['hadir']),
      lengkap: _toInt(json['lengkap']),
      terlambat: _toInt(json['terlambat']),
      pulangCepat: _toInt(json['pulang_cepat']),
      belumPulang: _toInt(json['belum_pulang']),
      tidakHadir: _toInt(json['tidak_hadir']),
      izin: _toInt(json['izin']),
      sakit: _toInt(json['sakit']),
      cuti: _toInt(json['cuti']),
      dinasLuar: _toInt(json['dinas_luar']),
      kinerjaTerisi: _toInt(json['kinerja_terisi']),
    );
  }
}

class RekapDayModel {
  const RekapDayModel({
    required this.day,
    required this.date,
    required this.dateLabel,
    required this.dayName,
    required this.isWorkingDay,
    required this.isSunday,
    required this.isSaturday,
    required this.isFuture,
    this.scheduleLabel,
    this.masuk,
    this.keluar,
    this.durasi,
    this.terlambat = false,
    this.pulangCepat = false,
    this.status,
    this.kodeStatus,
    required this.statusLabel,
    required this.statusTone,
    this.kegiatanHarian,
    this.keterangan,
    this.lokasiMasuk,
    this.lokasiKeluar,
    this.hasRecord = false,
  });

  final int day;
  final String date;
  final String dateLabel;
  final String dayName;
  final bool isWorkingDay;
  final bool isSunday;
  final bool isSaturday;
  final bool isFuture;
  final String? scheduleLabel;
  final String? masuk;
  final String? keluar;
  final String? durasi;
  final bool terlambat;
  final bool pulangCepat;
  final String? status;
  final String? kodeStatus;
  final String statusLabel;
  final String statusTone;
  final String? kegiatanHarian;
  final String? keterangan;
  final String? lokasiMasuk;
  final String? lokasiKeluar;
  final bool hasRecord;

  factory RekapDayModel.fromJson(Map<String, dynamic> json) {
    return RekapDayModel(
      day: _toInt(json['day']),
      date: (json['date'] ?? '').toString(),
      dateLabel: (json['date_label'] ?? '').toString(),
      dayName: (json['day_name'] ?? '').toString(),
      isWorkingDay: _toBool(json['is_working_day']),
      isSunday: _toBool(json['is_sunday']),
      isSaturday: _toBool(json['is_saturday']),
      isFuture: _toBool(json['is_future']),
      scheduleLabel: json['schedule_label']?.toString(),
      masuk: json['masuk']?.toString(),
      keluar: json['keluar']?.toString(),
      durasi: json['durasi']?.toString(),
      terlambat: _toBool(json['terlambat']),
      pulangCepat: _toBool(json['pulang_cepat']),
      status: json['status']?.toString(),
      kodeStatus: json['kode_status']?.toString(),
      statusLabel: (json['status_label'] ?? '-').toString(),
      statusTone: (json['status_tone'] ?? 'slate').toString(),
      kegiatanHarian: json['kegiatan_harian']?.toString(),
      keterangan: json['keterangan']?.toString(),
      lokasiMasuk: json['lokasi_masuk']?.toString(),
      lokasiKeluar: json['lokasi_keluar']?.toString(),
      hasRecord: _toBool(json['has_record']),
    );
  }
}

class RekapBulananModel {
  const RekapBulananModel({
    required this.bulan,
    required this.periodeLabel,
    required this.summary,
    required this.days,
  });

  final String bulan;
  final String periodeLabel;
  final RekapSummaryModel summary;
  final List<RekapDayModel> days;

  factory RekapBulananModel.fromJson(Map<String, dynamic> json) {
    final rawSummary = json['summary'];
    final rawDays = json['days'];
    return RekapBulananModel(
      bulan: (json['bulan'] ?? '').toString(),
      periodeLabel: (json['periode_label'] ?? '').toString(),
      summary: rawSummary is Map<String, dynamic>
          ? RekapSummaryModel.fromJson(rawSummary)
          : const RekapSummaryModel(
              hadir: 0,
              lengkap: 0,
              terlambat: 0,
              pulangCepat: 0,
              belumPulang: 0,
              tidakHadir: 0,
              izin: 0,
              sakit: 0,
              cuti: 0,
              dinasLuar: 0,
              kinerjaTerisi: 0,
            ),
      days: rawDays is List
          ? rawDays
              .whereType<Map<String, dynamic>>()
              .map(RekapDayModel.fromJson)
              .toList()
          : const [],
    );
  }
}
