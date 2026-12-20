import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../domain/models/absensi_model.dart';
import '../../../../domain/models/riwayat_rekap_model.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/private_image_dialog.dart';
import '../view_models/riwayat_view_model.dart';

class RiwayatRekapScreen extends StatefulWidget {
  const RiwayatRekapScreen({super.key});

  @override
  State<RiwayatRekapScreen> createState() => _RiwayatRekapScreenState();
}

class _RiwayatRekapScreenState extends State<RiwayatRekapScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final vm = context.read<RiwayatViewModel>();
      if (vm.items.isEmpty && !vm.isLoadingRiwayat) {
        vm.loadRiwayat();
      }
      if (vm.rekap == null && !vm.isLoadingRekap) {
        vm.loadRekap();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Riwayat & Rekap'),
          bottom: const TabBar(
            tabs: [
              Tab(key: Key('tab_riwayat'), text: 'Riwayat'),
              Tab(key: Key('tab_rekap'), text: 'Rekap Bulanan'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            _RiwayatTab(),
            _RekapBulananTab(),
          ],
        ),
      ),
    );
  }
}

class _RiwayatTab extends StatefulWidget {
  const _RiwayatTab();

  @override
  State<_RiwayatTab> createState() => _RiwayatTabState();
}

class _RiwayatTabState extends State<_RiwayatTab> {
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    if (position.pixels >= position.maxScrollExtent - 200) {
      context.read<RiwayatViewModel>().loadMoreRiwayat();
    }
  }

  Future<void> _pickDateRange() async {
    final vm = context.read<RiwayatViewModel>();
    final now = DateTime.now();
    final initialStart = _tryParseDate(vm.tanggalDari) ??
        now.subtract(const Duration(days: 30));
    final initialEnd = _tryParseDate(vm.tanggalSampai) ?? now;

    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020, 1, 1),
      lastDate: DateTime(now.year + 1, 12, 31),
      initialDateRange: DateTimeRange(
        start: initialStart.isAfter(initialEnd) ? initialEnd : initialStart,
        end: initialEnd,
      ),
      helpText: 'Pilih Rentang Tanggal',
      saveText: 'Terapkan',
    );

    if (range == null || !mounted) return;
    await vm.setDateFilter(
      tanggalDari: _formatIsoDate(range.start),
      tanggalSampai: _formatIsoDate(range.end),
    );
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<RiwayatViewModel>();

    return Column(
      children: [
        Container(
          color: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  key: const Key('riwayat_filter_button'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 42),
                    alignment: Alignment.centerLeft,
                  ),
                  onPressed: _pickDateRange,
                  icon: const Icon(Icons.date_range_rounded, size: 18),
                  label: Text(
                    vm.hasDateFilter
                        ? '${vm.tanggalDari ?? '...'} s/d ${vm.tanggalSampai ?? '...'}'
                        : 'Filter Rentang Tanggal',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              if (vm.hasDateFilter) ...[
                const SizedBox(width: 8),
                IconButton(
                  key: const Key('riwayat_clear_filter_button'),
                  tooltip: 'Reset filter',
                  onPressed: vm.clearDateFilter,
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () => vm.loadRiwayat(refresh: true),
            child: vm.isLoadingRiwayat && vm.items.isEmpty
                ? const Center(child: CircularProgressIndicator())
                : vm.riwayatError != null && vm.items.isEmpty
                    ? _ErrorRetryList(
                        message: vm.riwayatError!,
                        onRetry: () => vm.loadRiwayat(refresh: true),
                      )
                    : vm.items.isEmpty
                        ? ListView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: const EdgeInsets.all(32),
                            children: const [
                              SizedBox(height: 48),
                              Icon(
                                Icons.history_toggle_off_rounded,
                                size: 48,
                                color: Color(0xFF94A3B8),
                              ),
                              SizedBox(height: 12),
                              Text(
                                'Belum ada data riwayat presensi.',
                                textAlign: TextAlign.center,
                                style: TextStyle(color: Color(0xFF64748B)),
                              ),
                            ],
                          )
                        : ListView.separated(
                            controller: _scrollController,
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: const EdgeInsets.fromLTRB(16, 16, 16, 108),
                            itemCount:
                                vm.items.length + (vm.isLoadingMore ? 1 : 0),
                            separatorBuilder: (context, index) =>
                                const SizedBox(height: 12),
                            itemBuilder: (context, index) {
                              if (index >= vm.items.length) {
                                return const Padding(
                                  padding: EdgeInsets.symmetric(vertical: 16),
                                  child: Center(
                                    child: CircularProgressIndicator(),
                                  ),
                                );
                              }
                              final record = vm.items[index];
                              return _RiwayatItemCard(
                                record: record,
                                onViewPhoto: (title, url) =>
                                    showPrivateImageDialog(
                                  context,
                                  title: title,
                                  imageUrl: url,
                                  loadHeaders: vm.getAuthHeaders,
                                ),
                              );
                            },
                          ),
          ),
        ),
      ],
    );
  }
}

class _RiwayatItemCard extends StatelessWidget {
  const _RiwayatItemCard({
    required this.record,
    required this.onViewPhoto,
  });

  final AbsensiRecordModel record;
  final void Function(String title, String url) onViewPhoto;

  @override
  Widget build(BuildContext context) {
    final badgeColor = record.isNonHadir
        ? AppTheme.warningColor
        : record.isDinasLuar
            ? const Color(0xFF2563EB)
            : AppTheme.secondaryColor;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  record.tanggal,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: badgeColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    record.status,
                    style: TextStyle(
                      color: badgeColor,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _MiniMetric(
                    label: 'Masuk',
                    value: record.jamMasuk ?? '-',
                  ),
                ),
                Expanded(
                  child: _MiniMetric(
                    label: 'Keluar',
                    value: record.jamKeluar ?? '-',
                  ),
                ),
                Expanded(
                  child: _MiniMetric(
                    label: 'Durasi',
                    value: record.durasi ?? '-',
                  ),
                ),
              ],
            ),
            if (record.lokasiMasuk != null || record.lokasiKeluar != null) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  const Icon(
                    Icons.place_outlined,
                    size: 16,
                    color: Color(0xFF64748B),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      record.lokasiMasuk ?? record.lokasiKeluar ?? '-',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF475569),
                      ),
                    ),
                  ),
                ],
              ),
            ],
            if (record.kegiatanHarian != null &&
                record.kegiatanHarian!.trim().isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceBackground,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Kegiatan Harian',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF64748B),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      record.kegiatanHarian!,
                      style: const TextStyle(fontSize: 13),
                    ),
                  ],
                ),
              ),
            ],
            if (record.fotoMasukUrl != null ||
                record.fotoKeluarUrl != null) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (record.fotoMasukUrl != null)
                    OutlinedButton.icon(
                      key: Key('foto_masuk_${record.id}'),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 36),
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                      ),
                      onPressed: () => onViewPhoto(
                        'Selfie Masuk • ${record.tanggal}',
                        record.fotoMasukUrl!,
                      ),
                      icon: const Icon(Icons.photo_camera_front, size: 16),
                      label: const Text('Foto Masuk'),
                    ),
                  if (record.fotoKeluarUrl != null)
                    OutlinedButton.icon(
                      key: Key('foto_keluar_${record.id}'),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 36),
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                      ),
                      onPressed: () => onViewPhoto(
                        'Selfie Keluar • ${record.tanggal}',
                        record.fotoKeluarUrl!,
                      ),
                      icon: const Icon(Icons.photo_camera_front, size: 16),
                      label: const Text('Foto Keluar'),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _MiniMetric extends StatelessWidget {
  const _MiniMetric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
        ),
      ],
    );
  }
}

class _RekapBulananTab extends StatelessWidget {
  const _RekapBulananTab();

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<RiwayatViewModel>();
    final rekap = vm.rekap;

    return Column(
      children: [
        Container(
          color: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            children: [
              IconButton(
                key: const Key('rekap_prev_month'),
                tooltip: 'Bulan sebelumnya',
                onPressed: vm.isLoadingRekap ? null : vm.previousMonth,
                icon: const Icon(Icons.chevron_left_rounded),
              ),
              Expanded(
                child: Text(
                  rekap?.periodeLabel.isNotEmpty == true
                      ? rekap!.periodeLabel
                      : vm.selectedBulanParam,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
              ),
              IconButton(
                key: const Key('rekap_next_month'),
                tooltip: 'Bulan berikutnya',
                onPressed: vm.isLoadingRekap ? null : vm.nextMonth,
                icon: const Icon(Icons.chevron_right_rounded),
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () => vm.loadRekap(),
            child: vm.isLoadingRekap && rekap == null
                ? const Center(child: CircularProgressIndicator())
                : vm.rekapError != null && rekap == null
                    ? _ErrorRetryList(
                        message: vm.rekapError!,
                        onRetry: () => vm.loadRekap(),
                      )
                    : rekap == null
                        ? const SizedBox.shrink()
                        : ListView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: const EdgeInsets.fromLTRB(16, 16, 16, 108),
                            children: [
                              _RekapSummaryCard(summary: rekap.summary),
                              const SizedBox(height: 16),
                              Text(
                                'Rekap Harian (${rekap.days.length} hari)',
                                style: Theme.of(context)
                                    .textTheme
                                    .titleSmall
                                    ?.copyWith(fontWeight: FontWeight.w700),
                              ),
                              const SizedBox(height: 10),
                              ...rekap.days.map(
                                (day) => Padding(
                                  padding: const EdgeInsets.only(bottom: 10),
                                  child: _RekapDayCard(day: day),
                                ),
                              ),
                            ],
                          ),
          ),
        ),
      ],
    );
  }
}

class _RekapSummaryCard extends StatelessWidget {
  const _RekapSummaryCard({required this.summary});

  final RekapSummaryModel summary;

  @override
  Widget build(BuildContext context) {
    final items = <(String, int, Color)>[
      ('Hadir', summary.hadir, const Color(0xFF059669)),
      ('Lengkap', summary.lengkap, const Color(0xFF0F766E)),
      ('Terlambat', summary.terlambat, const Color(0xFFD97706)),
      ('Pulang Cepat', summary.pulangCepat, const Color(0xFFEA580C)),
      ('Belum Pulang', summary.belumPulang, const Color(0xFF0284C7)),
      ('Tidak Hadir', summary.tidakHadir, const Color(0xFFDC2626)),
      ('Izin', summary.izin, const Color(0xFF7C3AED)),
      ('Sakit', summary.sakit, const Color(0xFFDB2777)),
      ('Cuti', summary.cuti, const Color(0xFF4F46E5)),
      ('Dinas Luar', summary.dinasLuar, const Color(0xFF2563EB)),
      ('Kinerja Terisi', summary.kinerjaTerisi, const Color(0xFF0D9488)),
    ];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Ringkasan Bulanan',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: items
                  .map(
                    (item) => Container(
                      width: 98,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: item.$3.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: item.$3.withValues(alpha: 0.25),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${item.$2}',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: item.$3,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            item.$1,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF334155),
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                  .toList(),
            ),
          ],
        ),
      ),
    );
  }
}

class _RekapDayCard extends StatelessWidget {
  const _RekapDayCard({required this.day});

  final RekapDayModel day;

  Color _toneColor(String tone) {
    switch (tone.toLowerCase()) {
      case 'emerald':
      case 'green':
        return const Color(0xFF059669);
      case 'amber':
      case 'yellow':
      case 'orange':
        return const Color(0xFFD97706);
      case 'rose':
      case 'red':
        return const Color(0xFFDC2626);
      case 'sky':
      case 'blue':
      case 'indigo':
        return const Color(0xFF2563EB);
      case 'purple':
      case 'violet':
        return const Color(0xFF7C3AED);
      default:
        return const Color(0xFF64748B);
    }
  }

  @override
  Widget build(BuildContext context) {
    final toneColor = _toneColor(day.statusTone);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${day.dayName}, ${day.dateLabel}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                      if (day.scheduleLabel != null &&
                          day.scheduleLabel!.isNotEmpty)
                        Text(
                          'Jadwal: ${day.scheduleLabel}',
                          style: const TextStyle(
                            fontSize: 11,
                            color: Color(0xFF64748B),
                          ),
                        ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: toneColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    day.statusLabel,
                    style: TextStyle(
                      color: toneColor,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            if (day.hasRecord || day.masuk != null || day.keluar != null) ...[
              const SizedBox(height: 8),
              Text(
                'Masuk: ${day.masuk ?? '-'} • Keluar: ${day.keluar ?? '-'}'
                '${day.durasi != null ? ' • ${day.durasi}' : ''}',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF334155),
                ),
              ),
            ],
            if (day.kegiatanHarian != null &&
                day.kegiatanHarian!.trim().isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                day.kegiatanHarian!,
                style: const TextStyle(
                  fontSize: 12,
                  color: Color(0xFF475569),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ErrorRetryList extends StatelessWidget {
  const _ErrorRetryList({
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(24),
      children: [
        const SizedBox(height: 48),
        const Icon(
          Icons.cloud_off_rounded,
          size: 44,
          color: AppTheme.warningColor,
        ),
        const SizedBox(height: 12),
        Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 14, color: Color(0xFF334155)),
        ),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: onRetry,
          icon: const Icon(Icons.refresh_rounded),
          label: const Text('Coba Lagi'),
        ),
      ],
    );
  }
}

DateTime? _tryParseDate(String? raw) {
  if (raw == null || raw.isEmpty) return null;
  return DateTime.tryParse(raw);
}

String _formatIsoDate(DateTime dt) {
  final y = dt.year.toString().padLeft(4, '0');
  final m = dt.month.toString().padLeft(2, '0');
  final d = dt.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}
