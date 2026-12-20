import 'package:flutter/foundation.dart';

import '../../../../core/errors/api_exception.dart';
import '../../../../data/repositories/absensi_repository.dart';
import '../../../../domain/models/absensi_model.dart';
import '../../../../domain/models/riwayat_rekap_model.dart';

class RiwayatViewModel extends ChangeNotifier {
  RiwayatViewModel({required this._repository});

  final AbsensiRepository _repository;

  // --- Riwayat (Paginated) ---
  final List<AbsensiRecordModel> _items = [];
  List<AbsensiRecordModel> get items => List.unmodifiable(_items);

  PaginationMetaModel? _meta;
  PaginationMetaModel? get meta => _meta;

  bool _isLoadingRiwayat = false;
  bool get isLoadingRiwayat => _isLoadingRiwayat;

  bool _isLoadingMore = false;
  bool get isLoadingMore => _isLoadingMore;

  String? _riwayatError;
  String? get riwayatError => _riwayatError;

  String? _tanggalDari;
  String? get tanggalDari => _tanggalDari;

  String? _tanggalSampai;
  String? get tanggalSampai => _tanggalSampai;

  bool get hasDateFilter =>
      (_tanggalDari != null && _tanggalDari!.isNotEmpty) ||
      (_tanggalSampai != null && _tanggalSampai!.isNotEmpty);

  bool get hasMore => _meta?.hasMore ?? false;

  // --- Rekap Bulanan ---
  RekapBulananModel? _rekap;
  RekapBulananModel? get rekap => _rekap;

  bool _isLoadingRekap = false;
  bool get isLoadingRekap => _isLoadingRekap;

  String? _rekapError;
  String? get rekapError => _rekapError;

  DateTime _selectedMonth = DateTime(DateTime.now().year, DateTime.now().month);
  DateTime get selectedMonth => _selectedMonth;

  String get selectedBulanParam {
    final year = _selectedMonth.year.toString().padLeft(4, '0');
    final month = _selectedMonth.month.toString().padLeft(2, '0');
    return '$year-$month';
  }

  Future<Map<String, String>> getAuthHeaders() => _repository.getAuthHeaders();

  Future<void> loadRiwayat({bool refresh = true}) async {
    if (refresh) {
      _isLoadingRiwayat = true;
      _riwayatError = null;
      notifyListeners();
    }

    try {
      final page = await _repository.fetchRiwayat(
        tanggalDari: _tanggalDari,
        tanggalSampai: _tanggalSampai,
        page: 1,
      );
      _items
        ..clear()
        ..addAll(page.items);
      _meta = page.meta;
    } on ApiException catch (e) {
      _riwayatError = e.message;
    } catch (_) {
      _riwayatError = 'Gagal memuat riwayat presensi. Silakan coba lagi.';
    } finally {
      _isLoadingRiwayat = false;
      notifyListeners();
    }
  }

  Future<void> loadMoreRiwayat() async {
    if (_isLoadingMore || _isLoadingRiwayat || !hasMore) {
      return;
    }

    final nextPage = (_meta?.currentPage ?? 1) + 1;
    _isLoadingMore = true;
    notifyListeners();

    try {
      final page = await _repository.fetchRiwayat(
        tanggalDari: _tanggalDari,
        tanggalSampai: _tanggalSampai,
        page: nextPage,
      );
      _items.addAll(page.items);
      _meta = page.meta;
    } on ApiException catch (e) {
      _riwayatError = e.message;
    } catch (_) {
      _riwayatError = 'Gagal memuat halaman berikutnya.';
    } finally {
      _isLoadingMore = false;
      notifyListeners();
    }
  }

  Future<void> setDateFilter({
    String? tanggalDari,
    String? tanggalSampai,
  }) async {
    _tanggalDari = tanggalDari;
    _tanggalSampai = tanggalSampai;
    await loadRiwayat(refresh: true);
  }

  Future<void> clearDateFilter() async {
    _tanggalDari = null;
    _tanggalSampai = null;
    await loadRiwayat(refresh: true);
  }

  Future<void> loadRekap({DateTime? month}) async {
    if (month != null) {
      _selectedMonth = DateTime(month.year, month.month);
    }
    _isLoadingRekap = true;
    _rekapError = null;
    notifyListeners();

    try {
      _rekap = await _repository.fetchRekap(bulan: selectedBulanParam);
    } on ApiException catch (e) {
      _rekapError = e.message;
    } catch (_) {
      _rekapError = 'Gagal memuat rekap bulanan. Silakan coba lagi.';
    } finally {
      _isLoadingRekap = false;
      notifyListeners();
    }
  }

  Future<void> previousMonth() async {
    final prev = DateTime(_selectedMonth.year, _selectedMonth.month - 1);
    await loadRekap(month: prev);
  }

  Future<void> nextMonth() async {
    final next = DateTime(_selectedMonth.year, _selectedMonth.month + 1);
    await loadRekap(month: next);
  }

  void clear() {
    _items.clear();
    _meta = null;
    _riwayatError = null;
    _tanggalDari = null;
    _tanggalSampai = null;
    _rekap = null;
    _rekapError = null;
    _selectedMonth = DateTime(DateTime.now().year, DateTime.now().month);
    notifyListeners();
  }
}
