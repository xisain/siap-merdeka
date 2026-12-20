import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:open_filex/open_filex.dart';
import 'package:provider/provider.dart';

import '../../../../core/errors/api_exception.dart';
import '../../../../core/utils/web_file_download.dart';
import '../../../../domain/models/pengajuan_model.dart';
import '../../../core/theme/app_theme.dart';
import '../view_models/pengajuan_view_model.dart';

class PengajuanDetailScreen extends StatefulWidget {
  const PengajuanDetailScreen({
    super.key,
    required this.pengajuanId,
    this.initialData,
  });

  final String pengajuanId;
  final PengajuanModel? initialData;

  @override
  State<PengajuanDetailScreen> createState() => _PengajuanDetailScreenState();
}

class _PengajuanDetailScreenState extends State<PengajuanDetailScreen> {
  PengajuanModel? _detail;
  bool _isLoading = false;
  bool _isOpeningAttachment = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _detail = widget.initialData;
    _loadDetail();
  }

  Future<void> _loadDetail() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final fetched = await context
          .read<PengajuanViewModel>()
          .fetchDetail(widget.pengajuanId);
      if (!mounted) return;
      setState(() => _detail = fetched);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = 'Gagal memuat detail pengajuan.');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _openLampiran(PengajuanModel item) async {
    final url = item.lampiranUrl;
    if (url == null || url.isEmpty) return;

    setState(() => _isOpeningAttachment = true);
    try {
      final downloaded = await context
          .read<PengajuanViewModel>()
          .downloadLampiran(url: url, pengajuanId: item.id);
      if (!mounted) return;

      if (downloaded.isImage) {
        await showDialog<void>(
          context: context,
          builder: (dialogContext) => Dialog(
            insetPadding: const EdgeInsets.all(16),
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  color: const Color(0xFF0F172A),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  child: Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Lampiran Pengajuan',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(dialogContext).pop(),
                        icon: const Icon(
                          Icons.close_rounded,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(
                  height: 400,
                  width: double.infinity,
                  child: ColoredBox(
                    color: Colors.black,
                    child: InteractiveViewer(
                      child: downloaded.bytes != null
                          ? Image.memory(
                              downloaded.bytes!,
                              fit: BoxFit.contain,
                            )
                          : Image.file(
                              File(downloaded.filePath),
                              fit: BoxFit.contain,
                            ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      } else if (kIsWeb && downloaded.bytes != null) {
        downloadBytesOnWeb(
          bytes: downloaded.bytes!,
          fileName: downloaded.fileName ?? 'lampiran_${item.id}',
          contentType: downloaded.contentType,
        );
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Mengunduh lampiran ${downloaded.fileName ?? ''}'.trim(),
              ),
            ),
          );
        }
      } else {
        final result = await OpenFilex.open(downloaded.filePath);
        if (result.type != ResultType.done && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Lampiran tersimpan di ${downloaded.filePath} (${result.message}).',
              ),
            ),
          );
        }
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message)),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Gagal membuka file lampiran.')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isOpeningAttachment = false);
      }
    }
  }

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'disetujui':
        return AppTheme.secondaryColor;
      case 'ditolak':
        return AppTheme.dangerColor;
      default:
        return AppTheme.warningColor;
    }
  }

  @override
  Widget build(BuildContext context) {
    final item = _detail;

    return Scaffold(
      appBar: AppBar(title: const Text('Detail Pengajuan')),
      body: _isLoading && item == null
          ? const Center(child: CircularProgressIndicator())
          : _error != null && item == null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(_error!, textAlign: TextAlign.center),
                        const SizedBox(height: 16),
                        FilledButton(
                          onPressed: _loadDetail,
                          child: const Text('Coba Lagi'),
                        ),
                      ],
                    ),
                  ),
                )
              : item == null
                  ? const SizedBox.shrink()
                  : RefreshIndicator(
                      onRefresh: _loadDetail,
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.all(16),
                        children: [
                          Card(
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          item.jenisLabel,
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleMedium
                                              ?.copyWith(
                                                fontWeight: FontWeight.w700,
                                              ),
                                        ),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: _statusColor(item.status)
                                              .withValues(alpha: 0.14),
                                          borderRadius:
                                              BorderRadius.circular(20),
                                        ),
                                        child: Text(
                                          item.statusLabel,
                                          style: TextStyle(
                                            color: _statusColor(item.status),
                                            fontWeight: FontWeight.w700,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 16),
                                  _DetailRow(
                                    label: 'Tanggal',
                                    value: item.rentangTanggal,
                                  ),
                                  if (item.jamKoreksi != null &&
                                      item.jamKoreksi!.isNotEmpty)
                                    _DetailRow(
                                      label: 'Jam Koreksi',
                                      value: '${item.jamKoreksi} WIB',
                                    ),
                                  _DetailRow(
                                    label: 'Alasan',
                                    value: item.alasan,
                                  ),
                                  if (item.createdAt != null)
                                    _DetailRow(
                                      label: 'Diajukan Pada',
                                      value: item.createdAt!,
                                    ),
                                ],
                              ),
                            ),
                          ),
                          if (item.diprosesOleh != null ||
                              item.catatanPenyetuju != null ||
                              item.diprosesPada != null) ...[
                            const SizedBox(height: 16),
                            Card(
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Informasi Persetujuan',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 15,
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    if (item.diprosesOleh != null)
                                      _DetailRow(
                                        label: 'Diproses Oleh',
                                        value: item.diprosesOleh!,
                                      ),
                                    if (item.diprosesPada != null)
                                      _DetailRow(
                                        label: 'Waktu Diproses',
                                        value: item.diprosesPada!,
                                      ),
                                    if (item.catatanPenyetuju != null &&
                                        item.catatanPenyetuju!.isNotEmpty)
                                      _DetailRow(
                                        label: 'Catatan Penyetuju',
                                        value: item.catatanPenyetuju!,
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                          if (item.hasLampiran &&
                              item.lampiranUrl != null) ...[
                            const SizedBox(height: 16),
                            OutlinedButton.icon(
                              key: const Key('pengajuan_open_lampiran_button'),
                              onPressed: _isOpeningAttachment
                                  ? null
                                  : () => _openLampiran(item),
                              icon: _isOpeningAttachment
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Icon(Icons.attach_file_rounded),
                              label: Text(
                                _isOpeningAttachment
                                    ? 'Mengunduh Lampiran...'
                                    : 'Buka / Unduh Lampiran',
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              color: Color(0xFF64748B),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Color(0xFF0F172A),
            ),
          ),
        ],
      ),
    );
  }
}
