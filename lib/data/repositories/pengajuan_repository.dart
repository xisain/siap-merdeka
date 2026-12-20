import '../../domain/models/pengajuan_model.dart';
import '../services/attachment_picker_service.dart';
import '../services/pengajuan_service.dart';
import '../services/secure_storage_service.dart';

class PengajuanRepository {
  PengajuanRepository({
    required this._pengajuanService,
    required this._attachmentPicker,
    required this._storageService,
  });

  final PengajuanService _pengajuanService;
  final AttachmentPickerService _attachmentPicker;
  final SecureStorageService _storageService;

  Future<PengajuanPageModel> fetchPengajuan({
    String? status,
    String? jenis,
    int page = 1,
    int perPage = 15,
  }) =>
      _pengajuanService.fetchPengajuan(
        status: status,
        jenis: jenis,
        page: page,
        perPage: perPage,
      );

  Future<PengajuanModel> fetchDetail(String id) =>
      _pengajuanService.fetchDetail(id);

  Future<AttachmentFileData?> pickAttachment() =>
      _attachmentPicker.pickAttachment();

  Future<PengajuanCreateResultModel> createPengajuan({
    required String jenis,
    required String tanggalMulai,
    required String tanggalSelesai,
    String? jamKoreksi,
    required String alasan,
    AttachmentFileData? lampiran,
  }) =>
      _pengajuanService.createPengajuan(
        jenis: jenis,
        tanggalMulai: tanggalMulai,
        tanggalSelesai: tanggalSelesai,
        jamKoreksi: jamKoreksi,
        alasan: alasan,
        lampiranPath: lampiran?.path,
        lampiranFileName: lampiran?.fileName,
        lampiranBytes: lampiran?.bytes,
      );

  Future<DownloadedAttachment> downloadLampiran({
    required String url,
    required String pengajuanId,
  }) =>
      _pengajuanService.downloadLampiran(
        url: url,
        pengajuanId: pengajuanId,
      );

  Future<Map<String, String>> getAuthHeaders() async {
    final token = await _storageService.readToken();
    return {
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
  }
}
