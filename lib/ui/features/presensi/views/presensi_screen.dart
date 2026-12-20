import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../domain/models/absensi_model.dart';
import '../../../../domain/models/user_model.dart';
import '../../../core/routing/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../auth/view_models/auth_view_model.dart';
import '../view_models/presensi_view_model.dart';

class PresensiScreen extends StatefulWidget {
  const PresensiScreen({super.key});

  @override
  State<PresensiScreen> createState() => _PresensiScreenState();
}

class _PresensiScreenState extends State<PresensiScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final vm = context.read<PresensiViewModel>();
      if (vm.status == null && !vm.isLoading) {
        vm.loadStatus();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthViewModel>().user;
    final vm = context.watch<PresensiViewModel>();
    final statusData = vm.status;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Presensi Harian'),
        
        actions: [
          IconButton(
            tooltip: 'Muat ulang',
            onPressed: vm.isLoading ? null : vm.loadStatus,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: vm.loadStatus,
        child: vm.isLoading && statusData == null
            ? const Center(child: CircularProgressIndicator())
            : vm.errorMessage != null && statusData == null
                ? _ErrorStateView(
                    message: vm.errorMessage!,
                    onRetry: vm.loadStatus,
                  )
                : ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 108),
                    children: [
                      _GreetingHeaderCard(
                        user: user,
                        statusData: statusData,
                      ),
                      const SizedBox(height: 16),
                      if (statusData != null) ...[
                        _TodayScheduleCard(jadwal: statusData.jadwalHariIni),
                        const SizedBox(height: 16),
                        _TodayAttendanceCard(vm: vm),
                        const SizedBox(height: 16),
                        _SecurityPolicyBadges(
                          pengaturan: statusData.pengaturan,
                        ),
                        const SizedBox(height: 16),
                        _LocationCheckCard(
                          vm: vm,
                          lokasiTerdaftar: statusData.lokasiTerdaftar,
                        ),
                        const SizedBox(height: 16),
                        _RecentHistorySection(
                          records: statusData.riwayatTerbaru,
                        ),
                      ],
                    ],
                  ),
      ),
    );
  }
}

class _GreetingHeaderCard extends StatelessWidget {
  const _GreetingHeaderCard({
    required this.user,
    required this.statusData,
  });

  final UserModel? user;
  final AbsensiStatusModel? statusData;

  @override
  Widget build(BuildContext context) {
    final pegawai = user?.pegawai;
    final subtitleParts = <String>[
      if (pegawai?.jabatan?.namaJabatan.isNotEmpty ?? false)
        pegawai!.jabatan!.namaJabatan,
      if (pegawai?.unit?.namaUnit.isNotEmpty ?? false)
        pegawai!.unit!.namaUnit,
    ];
    final shiftLabel = pegawai?.shiftTimLabel ?? pegawai?.shiftTim;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppTheme.primaryColor, AppTheme.secondaryColor],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
      ),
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
                      'Halo, ${user?.displayName ?? 'Pegawai'}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (subtitleParts.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        subtitleParts.join(' • '),
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.9),
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (shiftLabel != null && shiftLabel.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    shiftLabel,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
          if (statusData != null) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.calendar_today_rounded,
                    color: Colors.white,
                    size: 16,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      statusData!.today,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  const Icon(
                    Icons.access_time_rounded,
                    color: Colors.white,
                    size: 16,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    statusData!.formattedServerTimeWib,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _TodayScheduleCard extends StatelessWidget {
  const _TodayScheduleCard({required this.jadwal});

  final JadwalHariIniModel? jadwal;

  @override
  Widget build(BuildContext context) {
    final isWorkingDay = jadwal?.isWorkingDay ?? false;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.event_note_rounded,
                  color: AppTheme.primaryColor,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Text(
                  'Jadwal Hari Ini',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const Spacer(),
                _StatusPill(
                  label: isWorkingDay ? 'Hari Kerja' : 'Libur',
                  color: isWorkingDay
                      ? AppTheme.primaryColor
                      : const Color(0xFF64748B),
                ),
              ],
            ),
            if (jadwal?.keterangan != null &&
                jadwal!.keterangan!.trim().isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                jadwal!.keterangan!,
                style: const TextStyle(
                  fontSize: 13,
                  color: Color(0xFF475569),
                ),
              ),
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _ScheduleTimeTile(
                    label: 'Jam Masuk',
                    value: jadwal?.jamMasuk ?? '-',
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _ScheduleTimeTile(
                    label: 'Batas Terlambat',
                    value: jadwal?.batasTerlambat ?? '-',
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _ScheduleTimeTile(
                    label: 'Jam Pulang',
                    value: jadwal?.jamPulang ?? '-',
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ScheduleTimeTile extends StatelessWidget {
  const _ScheduleTimeTile({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
      decoration: BoxDecoration(
        color: AppTheme.surfaceBackground,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              color: Color(0xFF64748B),
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: Color(0xFF0F172A),
            ),
          ),
        ],
      ),
    );
  }
}

class _TodayAttendanceCard extends StatelessWidget {
  const _TodayAttendanceCard({required this.vm});

  final PresensiViewModel vm;

  @override
  Widget build(BuildContext context) {
    final record = vm.todayRecord;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.fingerprint_rounded,
                  color: AppTheme.primaryColor,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Text(
                  'Status Presensi Hari Ini',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const Spacer(),
                if (record != null)
                  _StatusPill(
                    label: record.status,
                    color: record.isNonHadir
                        ? AppTheme.warningColor
                        : record.isDinasLuar
                            ? const Color(0xFF2563EB)
                            : AppTheme.secondaryColor,
                  ),
              ],
            ),
            const SizedBox(height: 12),
            if (vm.isNonHadirToday) ...[
              Container(
                key: const Key('presensi_non_hadir_banner'),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF3C7),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: const Color(0xFFF59E0B).withValues(alpha: 0.6),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.info_outline_rounded,
                      color: Color(0xFF92400E),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Status hari ini tercatat sebagai ${record!.status}. '
                        'Presensi masuk dan keluar dinonaktifkan.',
                        style: const TextStyle(
                          color: Color(0xFF92400E),
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ] else if (vm.isCompletedToday) ...[
              _CompletedSummary(record: record!),
            ] else if (vm.canCheckOut) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFECFDF5),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.login_rounded,
                      color: AppTheme.secondaryColor,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Sudah Presensi Masuk pukul ${record!.jamMasuk} WIB',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF065F46),
                            ),
                          ),
                          if (record.lokasiMasuk != null)
                            Text(
                              record.lokasiMasuk!,
                              style: const TextStyle(
                                fontSize: 12,
                                color: Color(0xFF047857),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              FilledButton.icon(
                key: const Key('presensi_keluar_button'),
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF0284C7),
                ),
                onPressed: () => context.push(AppRoutes.presensiKeluar),
                icon: const Icon(Icons.logout_rounded),
                label: const Text('Presensi Keluar'),
              ),
            ] else ...[
              if (vm.isDinasLuarReadyToCheckIn) ...[
                Container(
                  key: const Key('presensi_dinas_luar_badge'),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEFF6FF),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: const Color(0xFF3B82F6).withValues(alpha: 0.5),
                    ),
                  ),
                  child: const Row(
                    children: [
                      Icon(
                        Icons.public_rounded,
                        color: Color(0xFF1D4ED8),
                      ),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Mode Dinas Luar (Bebas Radius) aktif. '
                          'Silakan lakukan Presensi Masuk untuk pembuktian lokasi.',
                          style: TextStyle(
                            color: Color(0xFF1E40AF),
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
              ] else ...[
                const Text(
                  'Anda belum melakukan presensi masuk hari ini.',
                  style: TextStyle(
                    fontSize: 13,
                    color: Color(0xFF475569),
                  ),
                ),
                const SizedBox(height: 14),
              ],
              FilledButton.icon(
                key: const Key('presensi_masuk_button'),
                onPressed: () => context.push(AppRoutes.presensiMasuk),
                icon: const Icon(Icons.login_rounded),
                label: const Text('Presensi Masuk'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _CompletedSummary extends StatelessWidget {
  const _CompletedSummary({required this.record});

  final AbsensiRecordModel record;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: _ScheduleTimeTile(
                label: 'Masuk',
                value: record.jamMasuk ?? '-',
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _ScheduleTimeTile(
                label: 'Keluar',
                value: record.jamKeluar ?? '-',
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _ScheduleTimeTile(
                label: 'Durasi',
                value: record.durasi ?? '-',
              ),
            ),
          ],
        ),
        if (record.kegiatanHarian != null &&
            record.kegiatanHarian!.trim().isNotEmpty) ...[
          const SizedBox(height: 12),
          const Text(
            'Kegiatan Harian',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Color(0xFF64748B),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            record.kegiatanHarian!,
            style: const TextStyle(
              fontSize: 13,
              color: Color(0xFF0F172A),
            ),
          ),
        ],
      ],
    );
  }
}

class _SecurityPolicyBadges extends StatelessWidget {
  const _SecurityPolicyBadges({required this.pengaturan});

  final PengaturanAbsensiModel pengaturan;

  @override
  Widget build(BuildContext context) {
    final badges = <Widget>[
      if (pengaturan.wajibSelfie)
        const _PolicyChip(
          icon: Icons.camera_front_rounded,
          label: 'Wajib Selfie',
        ),
      if (pengaturan.wajibWifiKantor)
        const _PolicyChip(
          icon: Icons.wifi_rounded,
          label: 'Wajib WiFi Kantor',
        ),
      if (pengaturan.maksAkurasiGpsMeter != null)
        _PolicyChip(
          icon: Icons.gps_fixed_rounded,
          label: 'Akurasi GPS ≤ ${pengaturan.maksAkurasiGpsMeter}m',
        ),
    ];

    if (badges.isEmpty) {
      return const SizedBox.shrink();
    }

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: badges,
    );
  }
}

class _PolicyChip extends StatelessWidget {
  const _PolicyChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFCBD5E1)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: AppTheme.primaryColor),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Color(0xFF334155),
            ),
          ),
        ],
      ),
    );
  }
}

class _LocationCheckCard extends StatelessWidget {
  const _LocationCheckCard({
    required this.vm,
    required this.lokasiTerdaftar,
  });

  final PresensiViewModel vm;
  final List<LokasiTerdaftarModel> lokasiTerdaftar;

  @override
  Widget build(BuildContext context) {
    final result = vm.locationResult;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.location_on_outlined,
                  color: AppTheme.primaryColor,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Text(
                  'Verifikasi Lokasi GPS',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (vm.locationError != null) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEE2E2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      vm.locationError!,
                      style: const TextStyle(
                        color: Color(0xFF991B1B),
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    if (vm.isLocationServiceDisabled) ...[
                      const SizedBox(height: 8),
                      TextButton(
                        onPressed: vm.openLocationSettings,
                        child: const Text('Buka Pengaturan GPS'),
                      ),
                    ],
                    if (vm.isPermissionDeniedForever) ...[
                      const SizedBox(height: 8),
                      TextButton(
                        onPressed: vm.openAppSettings,
                        child: const Text('Buka Pengaturan Aplikasi'),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],
            if (result != null) ...[
              Container(
                key: const Key('cek_lokasi_result_box'),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: result.valid
                      ? const Color(0xFFECFDF5)
                      : const Color(0xFFFEF2F2),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: result.valid
                        ? AppTheme.secondaryColor.withValues(alpha: 0.4)
                        : AppTheme.dangerColor.withValues(alpha: 0.4),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          result.valid
                              ? Icons.check_circle_rounded
                              : Icons.cancel_rounded,
                          color: result.valid
                              ? AppTheme.secondaryColor
                              : AppTheme.dangerColor,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            result.dinasLuar
                                ? 'Mode Dinas Luar (Bebas Radius)'
                                : (result.lokasi ?? 'Lokasi Terdekat'),
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      result.message,
                      style: const TextStyle(fontSize: 13),
                    ),
                    if (result.jarak != null && result.radius != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        'Jarak: ${result.jarak} m • Batas radius: ${result.radius} m'
                        '${vm.lastPosition != null ? ' • Akurasi GPS: ${vm.lastPosition!.accuracy.round()} m' : ''}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF475569),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],
            OutlinedButton.icon(
              key: const Key('cek_lokasi_button'),
              onPressed: vm.isCheckingLocation ? null : vm.checkLocation,
              icon: vm.isCheckingLocation
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.my_location_rounded),
              label: Text(
                vm.isCheckingLocation
                    ? 'Memeriksa Lokasi...'
                    : 'Cek Lokasi Sekarang',
              ),
            ),
            if (lokasiTerdaftar.isNotEmpty) ...[
              const SizedBox(height: 12),
              const Divider(height: 1),
              const SizedBox(height: 10),
              const Text(
                'Lokasi Terdaftar',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF64748B),
                ),
              ),
              const SizedBox(height: 6),
              ...lokasiTerdaftar.map(
                (loc) => Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.place_rounded,
                        size: 16,
                        color: AppTheme.primaryColor,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          '${loc.namaLokasi} (radius ${loc.radiusMeter} m)',
                          style: const TextStyle(fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _RecentHistorySection extends StatelessWidget {
  const _RecentHistorySection({required this.records});

  final List<AbsensiRecordModel> records;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '5 Riwayat Terbaru',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 12),
            if (records.isEmpty)
              const Text(
                'Belum ada riwayat presensi terbaru.',
                style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
              )
            else
              ...records.map(
                (item) => Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppTheme.surfaceBackground,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.tanggal,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Masuk: ${item.jamMasuk ?? '-'} • Keluar: ${item.jamKeluar ?? '-'}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: Color(0xFF475569),
                              ),
                            ),
                          ],
                        ),
                      ),
                      _StatusPill(
                        label: item.status,
                        color: item.isNonHadir
                            ? AppTheme.warningColor
                            : AppTheme.primaryColor,
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _ErrorStateView extends StatelessWidget {
  const _ErrorStateView({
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
        const SizedBox(height: 60),
        const Icon(
          Icons.cloud_off_rounded,
          size: 48,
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
