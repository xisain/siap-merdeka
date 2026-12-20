import 'package:flutter/foundation.dart';

import '../../../../core/errors/api_exception.dart';
import '../../../../data/repositories/pengajuan_repository.dart';
import '../../../../data/services/attachment_picker_service.dart';
import '../../../../domain/models/pengajuan_model.dart';

class PengajuanSubmitOutcome {
  const PengajuanSubmitOutcome({
    required this.success,
    required this.message,
    this.fieldErrors = const {},
  });

  final bool success;
  final String message;
  final Map<String, List<String>> fieldErrors;
}

class PengajuanViewModel extends ChangeNotifier {
  PengajuanViewModel({required this._repository});

  final PengajuanRepository _repository;

  final List<PengajuanModel> _items = [];
  List<PengajuanModel> get items => List.unmodifiable(_items);

  PengajuanMetaModel _meta = const PengajuanMetaModel(
    currentPage: 1,
    lastPage: 1,
    perPage: 15,
    total: 0,
    pendingCount: 0,
    jenisOptions: PengajuanMetaModel.defaultJenisOptions,
    statusOptions: PengajuanMetaModel.defaultStatusOptions,
  );
  PengajuanMetaModel get meta => _meta;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  bool _isLoadingMore = false;
  bool get isLoadingMore => _isLoadingMore;

  bool _isSubmitting = false;
  bool get isSubmitting => _isSubmitting;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  String? _selectedStatus;
  String? get selectedStatus => _selectedStatus;

  String? _selectedJenis;
  String? get selectedJenis => _selectedJenis;

  bool get hasActiveFilters =>
      (_selectedStatus != null && _selectedStatus!.isNotEmpty) ||
      (_selectedJenis != null && _selectedJenis!.isNotEmpty);

  bool get hasMore => _meta.hasMore;
  int get pendingCount => _meta.pendingCount;
  List<PengajuanOptionModel> get jenisOptions => _meta.jenisOptions;
  List<PengajuanOptionModel> get statusOptions => _meta.statusOptions;

  Future<void> loadPengajuan({bool refresh = true}) async {
    if (refresh) {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();
    }

    try {
      final page = await _repository.fetchPengajuan(
        status: _selectedStatus,
        jenis: _selectedJenis,
        page: 1,
      );
      _items
        ..clear()
        ..addAll(page.items);
      _meta = page.meta;
    } on ApiException catch (e) {
      _errorMessage = e.message;
    } catch (_) {
      _errorMessage = 'Gagal memuat daftar pengajuan. Silakan coba lagi.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadMore() async {
    if (_isLoadingMore || _isLoading || !hasMore) {
      return;
    }

    final nextPage = _meta.currentPage + 1;
    _isLoadingMore = true;
    notifyListeners();

    try {
      final page = await _repository.fetchPengajuan(
        status: _selectedStatus,
        jenis: _selectedJenis,
        page: nextPage,
      );
      _items.addAll(page.items);
      _meta = page.meta;
    } on ApiException catch (e) {
      _errorMessage = e.message;
    } catch (_) {
      _errorMessage = 'Gagal memuat halaman berikutnya.';
    } finally {
      _isLoadingMore = false;
      notifyListeners();
    }
  }

  Future<void> setStatusFilter(String? status) async {
    _selectedStatus = status;
    await loadPengajuan(refresh: true);
  }

  Future<void> setJenisFilter(String? jenis) async {
    _selectedJenis = jenis;
    await loadPengajuan(refresh: true);
  }

  Future<void> clearFilters() async {
    _selectedStatus = null;
    _selectedJenis = null;
    await loadPengajuan(refresh: true);
  }

  Future<PengajuanModel> fetchDetail(String id) => _repository.fetchDetail(id);

  Future<AttachmentFileData?> pickAttachment() => _repository.pickAttachment();

  Future<DownloadedAttachment> downloadLampiran({
    required String url,
    required String pengajuanId,
  }) =>
      _repository.downloadLampiran(url: url, pengajuanId: pengajuanId);

  Future<Map<String, String>> getAuthHeaders() => _repository.getAuthHeaders();

  Future<PengajuanSubmitOutcome> createPengajuan({
    required String jenis,
    required String tanggalMulai,
    required String tanggalSelesai,
    String? jamKoreksi,
    required String alasan,
    AttachmentFileData? lampiran,
  }) async {
    _isSubmitting = true;
    notifyListeners();

    try {
      final result = await _repository.createPengajuan(
        jenis: jenis,
        tanggalMulai: tanggalMulai,
        tanggalSelesai: tanggalSelesai,
        jamKoreksi: jamKoreksi,
        alasan: alasan,
        lampiran: lampiran,
      );
      await loadPengajuan(refresh: true);
      return PengajuanSubmitOutcome(success: true, message: result.message);
    } on ApiException catch (e) {
      return PengajuanSubmitOutcome(
        success: false,
        message: e.message,
        fieldErrors: e.fieldErrors,
      );
    } catch (_) {
      return const PengajuanSubmitOutcome(
        success: false,
        message: 'Gagal mengirim pengajuan. Silakan coba lagi.',
      );
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  void clear() {
    _items.clear();
    _selectedStatus = null;
    _selectedJenis = null;
    _errorMessage = null;
    _meta = const PengajuanMetaModel(
      currentPage: 1,
      lastPage: 1,
      perPage: 15,
      total: 0,
      pendingCount: 0,
      jenisOptions: PengajuanMetaModel.defaultJenisOptions,
      statusOptions: PengajuanMetaModel.defaultStatusOptions,
    );
    notifyListeners();
  }
}
