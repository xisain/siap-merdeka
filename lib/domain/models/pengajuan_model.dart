import 'dart:typed_data';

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

class PengajuanOptionModel {
  const PengajuanOptionModel({
    required this.value,
    required this.label,
    this.isKoreksi = false,
  });

  final String value;
  final String label;
  final bool isKoreksi;

  factory PengajuanOptionModel.fromJson(Map<String, dynamic> json) {
    final value = (json['value'] ?? '').toString();
    return PengajuanOptionModel(
      value: value,
      label: (json['label'] ?? value).toString(),
      isKoreksi: _toBool(json['is_koreksi']),
    );
  }
}

class PengajuanModel {
  const PengajuanModel({
    required this.id,
    required this.jenis,
    required this.jenisLabel,
    required this.status,
    required this.statusLabel,
    required this.tanggalMulai,
    required this.tanggalSelesai,
    this.jamKoreksi,
    required this.alasan,
    this.hasLampiran = false,
    this.lampiranUrl,
    this.catatanPenyetuju,
    this.diprosesOleh,
    this.diprosesPada,
    this.createdAt,
  });

  final String id;
  final String jenis;
  final String jenisLabel;
  final String status;
  final String statusLabel;
  final String tanggalMulai;
  final String tanggalSelesai;
  final String? jamKoreksi;
  final String alasan;
  final bool hasLampiran;
  final String? lampiranUrl;
  final String? catatanPenyetuju;
  final String? diprosesOleh;
  final String? diprosesPada;
  final String? createdAt;

  bool get isKoreksi =>
      jenis.toLowerCase().startsWith('koreksi') || jamKoreksi != null;

  String get rentangTanggal => tanggalMulai == tanggalSelesai
      ? tanggalMulai
      : '$tanggalMulai s/d $tanggalSelesai';

  factory PengajuanModel.fromJson(Map<String, dynamic> json) {
    final jenis = (json['jenis'] ?? '').toString();
    final status = (json['status'] ?? '').toString();
    final lampiranUrl = json['lampiran_url']?.toString();

    return PengajuanModel(
      id: (json['id'] ?? '').toString(),
      jenis: jenis,
      jenisLabel: (json['jenis_label'] ?? jenis).toString(),
      status: status,
      statusLabel: (json['status_label'] ?? status).toString(),
      tanggalMulai: (json['tanggal_mulai'] ?? '').toString(),
      tanggalSelesai: (json['tanggal_selesai'] ?? '').toString(),
      jamKoreksi: json['jam_koreksi']?.toString(),
      alasan: (json['alasan'] ?? '').toString(),
      hasLampiran: _toBool(json['has_lampiran'], lampiranUrl != null),
      lampiranUrl: lampiranUrl,
      catatanPenyetuju: json['catatan_penyetuju']?.toString(),
      diprosesOleh: json['diproses_oleh']?.toString(),
      diprosesPada: json['diproses_pada']?.toString(),
      createdAt: json['created_at']?.toString(),
    );
  }
}

class PengajuanMetaModel {
  const PengajuanMetaModel({
    required this.currentPage,
    required this.lastPage,
    required this.perPage,
    required this.total,
    required this.pendingCount,
    required this.jenisOptions,
    required this.statusOptions,
  });

  final int currentPage;
  final int lastPage;
  final int perPage;
  final int total;
  final int pendingCount;
  final List<PengajuanOptionModel> jenisOptions;
  final List<PengajuanOptionModel> statusOptions;

  bool get hasMore => currentPage < lastPage;

  static const List<PengajuanOptionModel> defaultJenisOptions = [
    PengajuanOptionModel(value: 'Izin', label: 'Izin', isKoreksi: false),
    PengajuanOptionModel(value: 'Sakit', label: 'Sakit', isKoreksi: false),
    PengajuanOptionModel(value: 'Cuti', label: 'Cuti', isKoreksi: false),
    PengajuanOptionModel(
      value: 'Dinas Luar',
      label: 'Dinas Luar',
      isKoreksi: false,
    ),
    PengajuanOptionModel(
      value: 'Koreksi Masuk',
      label: 'Koreksi Masuk',
      isKoreksi: true,
    ),
    PengajuanOptionModel(
      value: 'Koreksi Keluar',
      label: 'Koreksi Keluar',
      isKoreksi: true,
    ),
  ];

  static const List<PengajuanOptionModel> defaultStatusOptions = [
    PengajuanOptionModel(value: 'Menunggu', label: 'Menunggu'),
    PengajuanOptionModel(value: 'Disetujui', label: 'Disetujui'),
    PengajuanOptionModel(value: 'Ditolak', label: 'Ditolak'),
  ];

  factory PengajuanMetaModel.fromJson(Map<String, dynamic> json) {
    final rawJenis = json['jenis_options'];
    final rawStatus = json['status_options'];

    final parsedJenis = rawJenis is List
        ? rawJenis
            .whereType<Map<String, dynamic>>()
            .map(PengajuanOptionModel.fromJson)
            .toList()
        : <PengajuanOptionModel>[];
    final parsedStatus = rawStatus is List
        ? rawStatus
            .whereType<Map<String, dynamic>>()
            .map(PengajuanOptionModel.fromJson)
            .toList()
        : <PengajuanOptionModel>[];

    return PengajuanMetaModel(
      currentPage: _toInt(json['current_page'], 1),
      lastPage: _toInt(json['last_page'], 1),
      perPage: _toInt(json['per_page'], 15),
      total: _toInt(json['total']),
      pendingCount: _toInt(json['pending_count']),
      jenisOptions: parsedJenis.isNotEmpty ? parsedJenis : defaultJenisOptions,
      statusOptions:
          parsedStatus.isNotEmpty ? parsedStatus : defaultStatusOptions,
    );
  }
}

class PengajuanPageModel {
  const PengajuanPageModel({
    required this.items,
    required this.meta,
  });

  final List<PengajuanModel> items;
  final PengajuanMetaModel meta;

  factory PengajuanPageModel.fromJson(Map<String, dynamic> json) {
    final rawData = json['data'];
    final rawMeta = json['meta'];

    return PengajuanPageModel(
      items: rawData is List
          ? rawData
              .whereType<Map<String, dynamic>>()
              .map(PengajuanModel.fromJson)
              .toList()
          : const [],
      meta: rawMeta is Map<String, dynamic>
          ? PengajuanMetaModel.fromJson(rawMeta)
          : const PengajuanMetaModel(
              currentPage: 1,
              lastPage: 1,
              perPage: 15,
              total: 0,
              pendingCount: 0,
              jenisOptions: PengajuanMetaModel.defaultJenisOptions,
              statusOptions: PengajuanMetaModel.defaultStatusOptions,
            ),
    );
  }
}

class PengajuanCreateResultModel {
  const PengajuanCreateResultModel({
    required this.message,
    required this.data,
  });

  final String message;
  final PengajuanModel data;
}

class DownloadedAttachment {
  const DownloadedAttachment({
    required this.filePath,
    required this.contentType,
    this.bytes,
    this.fileName,
  });

  final String filePath;
  final String contentType;
  final Uint8List? bytes;
  final String? fileName;

  bool get isImage => contentType.toLowerCase().startsWith('image/');
}
