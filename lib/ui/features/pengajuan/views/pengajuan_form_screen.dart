import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../data/services/attachment_picker_service.dart';
import '../../../../domain/models/pengajuan_model.dart';
import '../../../core/theme/app_theme.dart';
import '../view_models/pengajuan_view_model.dart';

class PengajuanFormScreen extends StatefulWidget {
  const PengajuanFormScreen({super.key});

  @override
  State<PengajuanFormScreen> createState() => _PengajuanFormScreenState();
}

class _PengajuanFormScreenState extends State<PengajuanFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _alasanController = TextEditingController();

  String? _selectedJenis;
  DateTime _tanggalMulai = DateTime.now();
  DateTime _tanggalSelesai = DateTime.now();
  TimeOfDay? _jamKoreksi;
  AttachmentFileData? _lampiran;
  String? _lampiranError;
  String? _submitError;

  @override
  void initState() {
    super.initState();
    final options = context.read<PengajuanViewModel>().jenisOptions;
    if (options.isNotEmpty) {
      _selectedJenis = options.first.value;
    }
  }

  @override
  void dispose() {
    _alasanController.dispose();
    super.dispose();
  }

  PengajuanOptionModel? _currentOption(List<PengajuanOptionModel> options) {
    for (final opt in options) {
      if (opt.value == _selectedJenis) {
        return opt;
      }
    }
    return options.isNotEmpty ? options.first : null;
  }

  Future<void> _pickStartDate({required bool isKoreksi}) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _tanggalMulai,
      firstDate: DateTime(2020, 1, 1),
      lastDate: DateTime(DateTime.now().year + 2, 12, 31),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _tanggalMulai = picked;
      if (isKoreksi || _tanggalSelesai.isBefore(picked)) {
        _tanggalSelesai = picked;
      }
    });
  }

  Future<void> _pickEndDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate:
          _tanggalSelesai.isBefore(_tanggalMulai) ? _tanggalMulai : _tanggalSelesai,
      firstDate: _tanggalMulai,
      lastDate: DateTime(DateTime.now().year + 2, 12, 31),
    );
    if (picked == null || !mounted) return;
    setState(() => _tanggalSelesai = picked);
  }

  Future<void> _pickJamKoreksi() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _jamKoreksi ?? TimeOfDay.now(),
      builder: (context, child) {
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
          child: child!,
        );
      },
    );
    if (picked == null || !mounted) return;
    setState(() {
      _jamKoreksi = picked;
      _submitError = null;
    });
  }

  Future<void> _pickAttachment() async {
    setState(() => _lampiranError = null);
    try {
      final file = await context.read<PengajuanViewModel>().pickAttachment();
      if (!mounted) return;
      if (file != null) {
        setState(() => _lampiran = file);
      }
    } on AttachmentException catch (e) {
      if (!mounted) return;
      setState(() => _lampiranError = e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _lampiranError = 'Gagal memilih file lampiran.');
    }
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    setState(() => _submitError = null);

    if (!_formKey.currentState!.validate()) {
      return;
    }

    final vm = context.read<PengajuanViewModel>();
    final opt = _currentOption(vm.jenisOptions);
    if (opt == null) return;

    if (opt.isKoreksi && _jamKoreksi == null) {
      setState(() => _submitError = 'Jam koreksi wajib dipilih.');
      return;
    }

    final tanggalMulaiStr = _formatIsoDate(_tanggalMulai);
    final tanggalSelesaiStr =
        opt.isKoreksi ? tanggalMulaiStr : _formatIsoDate(_tanggalSelesai);
    final jamKoreksiStr = opt.isKoreksi && _jamKoreksi != null
        ? _formatTime24(_jamKoreksi!)
        : null;

    final outcome = await vm.createPengajuan(
      jenis: opt.value,
      tanggalMulai: tanggalMulaiStr,
      tanggalSelesai: tanggalSelesaiStr,
      jamKoreksi: jamKoreksiStr,
      alasan: _alasanController.text.trim(),
      lampiran: _lampiran,
    );

    if (!mounted) return;

    if (outcome.success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(outcome.message)),
      );
      context.pop();
    } else {
      setState(() => _submitError = outcome.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<PengajuanViewModel>();
    final options = vm.jenisOptions;
    final currentOpt = _currentOption(options);
    final isKoreksi = currentOpt?.isKoreksi ?? false;

    return Scaffold(
      appBar: AppBar(title: const Text('Buat Pengajuan')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    DropdownButtonFormField<String>(
                      key: const Key('pengajuan_jenis_dropdown'),
                      initialValue: currentOpt?.value,
                      decoration: const InputDecoration(
                        labelText: 'Jenis Pengajuan *',
                      ),
                      items: options
                          .map(
                            (opt) => DropdownMenuItem<String>(
                              value: opt.value,
                              child: Text(opt.label),
                            ),
                          )
                          .toList(),
                      onChanged: vm.isSubmitting
                          ? null
                          : (value) {
                              if (value == null) return;
                              final nextOpt = options.firstWhere(
                                (o) => o.value == value,
                                orElse: () => options.first,
                              );
                              setState(() {
                                _selectedJenis = value;
                                _submitError = null;
                                if (nextOpt.isKoreksi) {
                                  _tanggalSelesai = _tanggalMulai;
                                }
                              });
                            },
                    ),
                    const SizedBox(height: 16),
                    _DatePickerField(
                      key: const Key('pengajuan_tanggal_mulai'),
                      label: isKoreksi ? 'Tanggal Koreksi *' : 'Tanggal Mulai *',
                      value: _formatIsoDate(_tanggalMulai),
                      onTap: vm.isSubmitting
                          ? null
                          : () => _pickStartDate(isKoreksi: isKoreksi),
                    ),
                    if (!isKoreksi) ...[
                      const SizedBox(height: 16),
                      _DatePickerField(
                        key: const Key('pengajuan_tanggal_selesai'),
                        label: 'Tanggal Selesai *',
                        value: _formatIsoDate(_tanggalSelesai),
                        onTap: vm.isSubmitting ? null : _pickEndDate,
                      ),
                    ],
                    if (isKoreksi) ...[
                      const SizedBox(height: 16),
                      _DatePickerField(
                        key: const Key('pengajuan_jam_koreksi'),
                        label: 'Jam Koreksi (HH:mm) *',
                        value: _jamKoreksi != null
                            ? '${_formatTime24(_jamKoreksi!)} WIB'
                            : 'Pilih jam koreksi',
                        icon: Icons.access_time_rounded,
                        onTap: vm.isSubmitting ? null : _pickJamKoreksi,
                      ),
                    ],
                    const SizedBox(height: 16),
                    TextFormField(
                      key: const Key('pengajuan_alasan_field'),
                      controller: _alasanController,
                      enabled: !vm.isSubmitting,
                      minLines: 3,
                      maxLines: 6,
                      maxLength: 1000,
                      decoration: const InputDecoration(
                        labelText: 'Alasan Pengajuan *',
                        hintText: 'Jelaskan alasan pengajuan Anda...',
                        alignLabelWithHint: true,
                      ),
                      validator: (value) {
                        final trimmed = value?.trim() ?? '';
                        if (trimmed.isEmpty) {
                          return 'Alasan pengajuan wajib diisi.';
                        }
                        if (trimmed.length > 1000) {
                          return 'Alasan maksimal 1000 karakter.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Lampiran (Opsional • PDF/JPG/PNG, maks 2 MB)',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF475569),
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (_lampiran != null) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.surfaceBackground,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.insert_drive_file_outlined,
                              color: AppTheme.primaryColor,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                '${_lampiran!.fileName} (${_lampiran!.sizeMb.toStringAsFixed(2)} MB)',
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            IconButton(
                              tooltip: 'Hapus lampiran',
                              onPressed: vm.isSubmitting
                                  ? null
                                  : () => setState(() => _lampiran = null),
                              icon: const Icon(Icons.close_rounded, size: 18),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                    if (_lampiranError != null) ...[
                      Text(
                        _lampiranError!,
                        style: const TextStyle(
                          color: AppTheme.dangerColor,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                    OutlinedButton.icon(
                      key: const Key('pengajuan_pick_lampiran_button'),
                      onPressed: vm.isSubmitting ? null : _pickAttachment,
                      icon: const Icon(Icons.upload_file_rounded),
                      label: Text(
                        _lampiran == null
                            ? 'Pilih File Lampiran'
                            : 'Ganti File Lampiran',
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (_submitError != null) ...[
              const SizedBox(height: 16),
              Container(
                key: const Key('pengajuan_submit_error_box'),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEE2E2),
                  borderRadius: BorderRadius.circular(12),
                ),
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
            const SizedBox(height: 20),
            FilledButton.icon(
              key: const Key('pengajuan_submit_button'),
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
                  : const Icon(Icons.send_rounded),
              label: Text(vm.isSubmitting ? 'Mengirim...' : 'Kirim Pengajuan'),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

class _DatePickerField extends StatelessWidget {
  const _DatePickerField({
    super.key,
    required this.label,
    required this.value,
    this.icon = Icons.calendar_today_outlined,
    required this.onTap,
  });

  final String label;
  final String value;
  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          suffixIcon: Icon(icon, size: 18),
        ),
        child: Text(
          value,
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
        ),
      ),
    );
  }
}

String _formatIsoDate(DateTime dt) {
  final y = dt.year.toString().padLeft(4, '0');
  final m = dt.month.toString().padLeft(2, '0');
  final d = dt.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}

String _formatTime24(TimeOfDay time) {
  final h = time.hour.toString().padLeft(2, '0');
  final m = time.minute.toString().padLeft(2, '0');
  return '$h:$m';
}
