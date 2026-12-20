double _toDouble(dynamic value, [double fallback = 0]) {
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value) ?? fallback;
  return fallback;
}

int? _toNullableInt(dynamic value) {
  if (value == null) return null;
  if (value is int) return value;
  if (value is num) return value.round();
  if (value is String) return int.tryParse(value);
  return null;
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

class AbsensiRecordModel {
  const AbsensiRecordModel({
    required this.id,
    required this.tanggal,
    this.jamMasuk,
    this.jamKeluar,
    this.durasi,
    required this.status,
    this.terlambat = false,
    this.keterangan,
    this.kegiatanHarian,
    this.jarakMasukMeter,
    this.jarakKeluarMeter,
    this.isAnomali = false,
    this.lokasiMasuk,
    this.lokasiKeluar,
    this.hasFotoMasuk = false,
    this.hasFotoKeluar = false,
    this.fotoMasukUrl,
    this.fotoKeluarUrl,
  });

  final String id;
  final String tanggal;
  final String? jamMasuk;
  final String? jamKeluar;
  final String? durasi;
  final String status;
  final bool terlambat;
  final String? keterangan;
  final String? kegiatanHarian;
  final int? jarakMasukMeter;
  final int? jarakKeluarMeter;
  final bool isAnomali;
  final String? lokasiMasuk;
  final String? lokasiKeluar;
  final bool hasFotoMasuk;
  final bool hasFotoKeluar;
  final String? fotoMasukUrl;
  final String? fotoKeluarUrl;

  bool get isNonHadir {
    final normalized = status.trim().toLowerCase();
    return normalized == 'izin' ||
        normalized == 'sakit' ||
        normalized == 'cuti';
  }

  bool get isDinasLuar => status.trim().toLowerCase() == 'dinas luar';

  factory AbsensiRecordModel.fromJson(Map<String, dynamic> json) {
    final fotoMasukUrl = json['foto_masuk_url']?.toString();
    final fotoKeluarUrl = json['foto_keluar_url']?.toString();

    return AbsensiRecordModel(
      id: (json['id'] ?? '').toString(),
      tanggal: (json['tanggal'] ?? '').toString(),
      jamMasuk: json['jam_masuk']?.toString(),
      jamKeluar: json['jam_keluar']?.toString(),
      durasi: json['durasi']?.toString(),
      status: (json['status'] ?? '').toString(),
      terlambat: _toBool(json['terlambat']),
      keterangan: json['keterangan']?.toString(),
      kegiatanHarian: json['kegiatan_harian']?.toString(),
      jarakMasukMeter: _toNullableInt(json['jarak_masuk_meter']),
      jarakKeluarMeter: _toNullableInt(json['jarak_keluar_meter']),
      isAnomali: _toBool(json['is_anomali']),
      lokasiMasuk: json['lokasi_masuk']?.toString(),
      lokasiKeluar: json['lokasi_keluar']?.toString(),
      hasFotoMasuk:
          _toBool(json['has_foto_masuk'], fotoMasukUrl != null),
      hasFotoKeluar:
          _toBool(json['has_foto_keluar'], fotoKeluarUrl != null),
      fotoMasukUrl: fotoMasukUrl,
      fotoKeluarUrl: fotoKeluarUrl,
    );
  }
}

class JadwalHariIniModel {
  const JadwalHariIniModel({
    required this.isWorkingDay,
    this.jamMasuk,
    this.jamPulang,
    this.batasTerlambat,
    this.keterangan,
  });

  final bool isWorkingDay;
  final String? jamMasuk;
  final String? jamPulang;
  final String? batasTerlambat;
  final String? keterangan;

  factory JadwalHariIniModel.fromJson(Map<String, dynamic> json) {
    return JadwalHariIniModel(
      isWorkingDay: _toBool(json['is_working_day']),
      jamMasuk: json['jam_masuk']?.toString(),
      jamPulang: json['jam_pulang']?.toString(),
      batasTerlambat: json['batas_terlambat']?.toString(),
      keterangan: json['keterangan']?.toString(),
    );
  }
}

class PengaturanAbsensiModel {
  const PengaturanAbsensiModel({
    required this.wajibSelfie,
    this.maksAkurasiGpsMeter,
    required this.wajibWifiKantor,
    this.batasAwalMasuk,
    this.batasAkhirPulang,
    this.toleransiTerlambatMenit,
  });

  final bool wajibSelfie;
  final int? maksAkurasiGpsMeter;
  final bool wajibWifiKantor;
  final String? batasAwalMasuk;
  final String? batasAkhirPulang;
  final int? toleransiTerlambatMenit;

  factory PengaturanAbsensiModel.fromJson(Map<String, dynamic> json) {
    return PengaturanAbsensiModel(
      wajibSelfie: _toBool(json['wajib_selfie']),
      maksAkurasiGpsMeter: _toNullableInt(json['maks_akurasi_gps_meter']),
      wajibWifiKantor: _toBool(json['wajib_wifi_kantor']),
      batasAwalMasuk: json['batas_awal_masuk']?.toString(),
      batasAkhirPulang: json['batas_akhir_pulang']?.toString(),
      toleransiTerlambatMenit:
          _toNullableInt(json['toleransi_terlambat_menit']),
    );
  }
}

class LokasiTerdaftarModel {
  const LokasiTerdaftarModel({
    required this.id,
    required this.namaLokasi,
    this.alamat,
    required this.latitude,
    required this.longitude,
    required this.radiusMeter,
  });

  final String id;
  final String namaLokasi;
  final String? alamat;
  final double latitude;
  final double longitude;
  final int radiusMeter;

  factory LokasiTerdaftarModel.fromJson(Map<String, dynamic> json) {
    return LokasiTerdaftarModel(
      id: (json['id'] ?? '').toString(),
      namaLokasi: (json['nama_lokasi'] ?? '').toString(),
      alamat: json['alamat']?.toString(),
      latitude: _toDouble(json['latitude']),
      longitude: _toDouble(json['longitude']),
      radiusMeter: _toNullableInt(json['radius_meter']) ?? 0,
    );
  }
}

class AbsensiStatusModel {
  const AbsensiStatusModel({
    required this.today,
    required this.serverTime,
    this.absensiHariIni,
    this.jadwalHariIni,
    required this.pengaturan,
    required this.lokasiTerdaftar,
    required this.riwayatTerbaru,
  });

  final String today;
  final String serverTime;
  final AbsensiRecordModel? absensiHariIni;
  final JadwalHariIniModel? jadwalHariIni;
  final PengaturanAbsensiModel pengaturan;
  final List<LokasiTerdaftarModel> lokasiTerdaftar;
  final List<AbsensiRecordModel> riwayatTerbaru;

  /// Extracts `HH:mm WIB` from ISO-8601 `server_time` (e.g. `2026-06-10T07:25:00+07:00`).
  String get formattedServerTimeWib {
    final match = RegExp(r'T(\d{2}:\d{2})').firstMatch(serverTime);
    if (match != null) {
      return '${match.group(1)} WIB';
    }
    return serverTime;
  }

  factory AbsensiStatusModel.fromJson(Map<String, dynamic> json) {
    final rawLokasi = json['lokasi_terdaftar'];
    final rawRiwayat = json['riwayat_terbaru'];

    return AbsensiStatusModel(
      today: (json['today'] ?? '').toString(),
      serverTime: (json['server_time'] ?? '').toString(),
      absensiHariIni: json['absensi_hari_ini'] is Map<String, dynamic>
          ? AbsensiRecordModel.fromJson(
              json['absensi_hari_ini'] as Map<String, dynamic>,
            )
          : null,
      jadwalHariIni: json['jadwal_hari_ini'] is Map<String, dynamic>
          ? JadwalHariIniModel.fromJson(
              json['jadwal_hari_ini'] as Map<String, dynamic>,
            )
          : null,
      pengaturan: json['pengaturan'] is Map<String, dynamic>
          ? PengaturanAbsensiModel.fromJson(
              json['pengaturan'] as Map<String, dynamic>,
            )
          : const PengaturanAbsensiModel(
              wajibSelfie: false,
              wajibWifiKantor: false,
            ),
      lokasiTerdaftar: rawLokasi is List
          ? rawLokasi
              .whereType<Map<String, dynamic>>()
              .map(LokasiTerdaftarModel.fromJson)
              .toList()
          : const [],
      riwayatTerbaru: rawRiwayat is List
          ? rawRiwayat
              .whereType<Map<String, dynamic>>()
              .map(AbsensiRecordModel.fromJson)
              .toList()
          : const [],
    );
  }
}

class CekLokasiResultModel {
  const CekLokasiResultModel({
    required this.valid,
    this.dinasLuar = false,
    this.lokasiId,
    this.lokasi,
    this.jarak,
    this.radius,
    required this.message,
  });

  final bool valid;
  final bool dinasLuar;
  final String? lokasiId;
  final String? lokasi;
  final int? jarak;
  final int? radius;
  final String message;

  factory CekLokasiResultModel.fromJson(Map<String, dynamic> json) {
    return CekLokasiResultModel(
      valid: _toBool(json['valid']),
      dinasLuar: _toBool(json['dinas_luar']),
      lokasiId: json['lokasi_id']?.toString(),
      lokasi: json['lokasi']?.toString(),
      jarak: _toNullableInt(json['jarak']),
      radius: _toNullableInt(json['radius']),
      message: (json['message'] ?? '').toString(),
    );
  }
}

class AbsensiSubmitResultModel {
  const AbsensiSubmitResultModel({
    required this.message,
    required this.data,
  });

  final String message;
  final AbsensiRecordModel data;
}
