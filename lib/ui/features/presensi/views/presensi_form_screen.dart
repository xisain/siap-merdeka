import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../data/services/camera_selfie_service.dart';
import '../../../core/theme/app_theme.dart';
import '../view_models/presensi_view_model.dart';
import 'live_selfie_camera_screen.dart';

enum PresensiMode { masuk, keluar }

class PresensiFormScreen extends StatefulWidget {
  const PresensiFormScreen({
    super.key,
    required this.mode,
  });

  final PresensiMode mode;

  @override
  State<PresensiFormScreen> createState() => _PresensiFormScreenState();
}

class _PresensiFormScreenState extends State<PresensiFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _kegiatanController = TextEditingController();
  final _keteranganController = TextEditingController();

  SelfieFileData? _selfie;
  String? _selfieError;
  String? _submitError;

  bool get _isKeluar => widget.mode == PresensiMode.keluar;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<PresensiViewModel>().checkLocation();
    });
  }

  @override
  void dispose() {
    _kegiatanController.dispose();
    _keteranganController.dispose();
    super.dispose();
  }

  Future<void> _takeSelfie() async {
    setState(() {
      _selfieError = null;
      _submitError = null;
    });

    try {
      final file = await Navigator.of(context).push<SelfieFileData>(
        MaterialPageRoute<SelfieFileData>(
          builder: (_) => const LiveSelfieCameraScreen(),
        ),
      );
      if (!mounted) return;
      if (file != null) {
        setState(() => _selfie = file);
      }
    } on SelfieException catch (e) {
      if (!mounted) return;
      setState(() => _selfieError = e.message);
    } catch (_) {
      if (!mounted) return;
      setState(
        () => _selfieError = 'Gagal membuka kamera depan. Periksa izin kamera.',
      );
    }
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _submitError = null;
      _selfieError = null;
    });

    if (!_formKey.currentState!.validate()) {
      return;
    }

    final vm = context.read<PresensiViewModel>();
    final position = vm.lastPosition;
    if (position == null) {
      setState(
        () => _submitError =
            'Koordinat GPS belum tersedia. Tekan tombol "Perbarui Lokasi GPS" terlebih dahulu.',
      );
      return;
    }

    if (vm.wajibSelfie && _selfie == null) {
      setState(
        () => _selfieError =
            'Foto selfie langsung dari kamera depan wajib diambil sebelum mengirim presensi.',
      );
      return;
    }

    final outcome = _isKeluar
        ? await vm.submitKeluar(
            position: position,
            kegiatanHarian: _kegiatanController.text.trim(),
            keterangan: _keteranganController.text.trim(),
            selfie: _selfie,
          )
        : await vm.submitMasuk(
            position: position,
            keterangan: _keteranganController.text.trim(),
            selfie: _selfie,
          );

    if (!mounted) return;

    if (outcome.success) {
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(
            _isKeluar
                ? 'Presensi Keluar Berhasil'
                : 'Presensi Masuk Berhasil',
          ),
          content: Text(outcome.message),
          actions: [
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('OK'),
            ),
          ],
        ),
      );
      if (mounted) {
        context.pop();
      }
    } else {
      setState(() => _submitError = outcome.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<PresensiViewModel>();
    final result = vm.locationResult;
    final position = vm.lastPosition;

    return Scaffold(
      appBar: AppBar(
        title: Text(_isKeluar ? 'Presensi Keluar' : 'Presensi Masuk'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Step 1: GPS & Radius Verification
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.gps_fixed_rounded,
                          color: AppTheme.primaryColor,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        const Expanded(
                          child: Text(
                            '1. Posisi GPS & Radius',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                            ),
                          ),
                        ),
                        TextButton.icon(
                          onPressed:
                              vm.isCheckingLocation ? null : vm.checkLocation,
                          icon: const Icon(Icons.refresh_rounded, size: 18),
                          label: const Text('Perbarui'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (vm.isCheckingLocation)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 12),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                            SizedBox(width: 12),
                            Text('Mengambil koordinat GPS akurasi tinggi...'),
                          ],
                        ),
                      )
                    else if (vm.locationError != null)
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEE2E2),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              vm.locationError!,
                              style: const TextStyle(
                                color: Color(0xFF991B1B),
                                fontSize: 13,
                              ),
                            ),
                            if (vm.isLocationServiceDisabled)
                              TextButton(
                                onPressed: vm.openLocationSettings,
                                child: const Text('Buka Pengaturan GPS'),
                              ),
                            if (vm.isPermissionDeniedForever)
                              TextButton(
                                onPressed: vm.openAppSettings,
                                child: const Text('Buka Pengaturan Aplikasi'),
                              ),
                          ],
                        ),
                      )
                    else if (position != null) ...[
                      if (result != null)
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: result.valid
                                ? const Color(0xFFECFDF5)
                                : const Color(0xFFFEF2F2),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                result.valid
                                    ? Icons.check_circle_rounded
                                    : Icons.warning_amber_rounded,
                                color: result.valid
                                    ? AppTheme.secondaryColor
                                    : AppTheme.dangerColor,
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  result.message,
                                  style: const TextStyle(fontSize: 13),
                                ),
                              ),
                            ],
                          ),
                        ),
                      const SizedBox(height: 8),
                      Text(
                        'Koordinat: ${position.latitude.toStringAsFixed(6)}, '
                        '${position.longitude.toStringAsFixed(6)} '
                        '(akurasi ±${position.accuracy.round()} m)',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF64748B),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Step 2: Live Selfie
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.camera_front_rounded,
                          color: AppTheme.primaryColor,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            vm.wajibSelfie
                                ? '2. Verifikasi Wajah & Selfie (Wajib)'
                                : '2. Verifikasi Wajah & Selfie (Opsional)',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (_selfie != null) ...[
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: _selfie!.bytes != null
                            ? Image.memory(
                                _selfie!.bytes!,
                                height: 220,
                                width: double.infinity,
                                fit: BoxFit.cover,
                              )
                            : (!kIsWeb && File(_selfie!.path).existsSync())
                                ? Image.file(
                                    File(_selfie!.path),
                                    height: 220,
                                    width: double.infinity,
                                    fit: BoxFit.cover,
                                  )
                                : Container(
                                    height: 120,
                                    width: double.infinity,
                                    color: AppTheme.surfaceBackground,
                                    alignment: Alignment.center,
                                    child: Text(_selfie!.fileName),
                                  ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          if (_selfie!.isLivenessVerified) ...[
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: AppTheme.secondaryColor
                                    .withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.verified_user_rounded,
                                    size: 14,
                                    color: AppTheme.secondaryColor,
                                  ),
                                  SizedBox(width: 4),
                                  Text(
                                    'Liveness Terverifikasi',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: AppTheme.secondaryColor,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                          ],
                          Expanded(
                            child: Text(
                              '${_selfie!.fileName} (${_selfie!.sizeMb.toStringAsFixed(2)} MB)',
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                color: Color(0xFF475569),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                    ],
                    if (_selfieError != null) ...[
                      Text(
                        _selfieError!,
                        style: const TextStyle(
                          color: AppTheme.dangerColor,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],
                    OutlinedButton.icon(
                      key: const Key('presensi_take_selfie_button'),
                      onPressed: vm.isSubmitting ? null : _takeSelfie,
                      icon: const Icon(Icons.face_retouching_natural),
                      label: Text(
                        _selfie == null
                            ? 'Verifikasi Wajah & Ambil Selfie'
                            : 'Verifikasi Ulang Selfie',
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Step 3: Kegiatan Harian (keluar only) & Keterangan
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _isKeluar
                          ? '3. Kegiatan Hari Ini & Keterangan'
                          : '3. Keterangan (Opsional)',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (_isKeluar) ...[
                      TextFormField(
                        key: const Key('presensi_kegiatan_field'),
                        controller: _kegiatanController,
                        enabled: !vm.isSubmitting,
                        minLines: 4,
                        maxLines: 7,
                        maxLength: 2000,
                        decoration: const InputDecoration(
                          labelText: 'Kegiatan Hari Ini *',
                          hintText:
                              'Tuliskan ringkasan kegiatan kerja Anda hari ini (minimal 10 karakter)...',
                          alignLabelWithHint: true,
                        ),
                        validator: (value) {
                          final trimmed = value?.trim() ?? '';
                          if (trimmed.isEmpty) {
                            return 'Kegiatan harian wajib diisi.';
                          }
                          if (trimmed.length < 10) {
                            return 'Kegiatan harian minimal 10 karakter.';
                          }
                          if (trimmed.length > 2000) {
                            return 'Kegiatan harian maksimal 2000 karakter.';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),
                    ],
                    TextFormField(
                      key: const Key('presensi_keterangan_field'),
                      controller: _keteranganController,
                      enabled: !vm.isSubmitting,
                      minLines: 2,
                      maxLines: 4,
                      maxLength: 500,
                      decoration: const InputDecoration(
                        labelText: 'Keterangan (Opsional)',
                        hintText: 'Catatan tambahan jika diperlukan...',
                        alignLabelWithHint: true,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            if (_submitError != null) ...[
              const SizedBox(height: 16),
              Container(
                key: const Key('presensi_submit_error_box'),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEE2E2),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppTheme.dangerColor.withValues(alpha: 0.5),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.error_outline_rounded,
                      color: Color(0xFF991B1B),
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _submitError!,
                        style: const TextStyle(
                          color: Color(0xFF991B1B),
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 20),
            FilledButton.icon(
              key: const Key('presensi_submit_button'),
              onPressed: vm.isSubmitting ? null : _submit,
              icon: vm.isSubmitting
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: Colors.white,
                      ),
                    )
                  : Icon(_isKeluar ? Icons.logout_rounded : Icons.login_rounded),
              label: Text(
                vm.isSubmitting
                    ? 'Mengirim...'
                    : (_isKeluar
                        ? 'Kirim Presensi Keluar'
                        : 'Kirim Presensi Masuk'),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}
