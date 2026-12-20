import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../domain/models/pengajuan_model.dart';
import '../../../core/routing/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../view_models/pengajuan_view_model.dart';

class PengajuanListScreen extends StatefulWidget {
  const PengajuanListScreen({super.key});

  @override
  State<PengajuanListScreen> createState() => _PengajuanListScreenState();
}

class _PengajuanListScreenState extends State<PengajuanListScreen> {
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final vm = context.read<PengajuanViewModel>();
      if (vm.items.isEmpty && !vm.isLoading) {
        vm.loadPengajuan();
      }
    });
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
      context.read<PengajuanViewModel>().loadMore();
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<PengajuanViewModel>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pengajuan Absensi'),
        actions: [
          if (vm.pendingCount > 0)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Center(
                child: Container(
                  key: const Key('pengajuan_pending_badge'),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.warningColor.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '${vm.pendingCount} Menunggu',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.warningColor,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: 72),
        child: FloatingActionButton.extended(
          key: const Key('pengajuan_create_fab'),
          backgroundColor: AppTheme.primaryColor,
          foregroundColor: Colors.white,
          onPressed: () => context.push(AppRoutes.pengajuanBaru),
          icon: const Icon(Icons.add_rounded),
          label: const Text('Buat Pengajuan'),
        ),
      ),
      body: Column(
        children: [
          _FilterBar(vm: vm),
          const Divider(height: 1),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => vm.loadPengajuan(refresh: true),
              child: vm.isLoading && vm.items.isEmpty
                  ? const Center(child: CircularProgressIndicator())
                  : vm.errorMessage != null && vm.items.isEmpty
                      ? ListView(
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
                              vm.errorMessage!,
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 16),
                            FilledButton.icon(
                              onPressed: () => vm.loadPengajuan(refresh: true),
                              icon: const Icon(Icons.refresh_rounded),
                              label: const Text('Coba Lagi'),
                            ),
                          ],
                        )
                      : vm.items.isEmpty
                          ? ListView(
                              physics: const AlwaysScrollableScrollPhysics(),
                              padding: const EdgeInsets.all(32),
                              children: const [
                                SizedBox(height: 48),
                                Icon(
                                  Icons.assignment_outlined,
                                  size: 48,
                                  color: Color(0xFF94A3B8),
                                ),
                                SizedBox(height: 12),
                                Text(
                                  'Belum ada pengajuan absensi.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(color: Color(0xFF64748B)),
                                ),
                              ],
                            )
                          : ListView.separated(
                              controller: _scrollController,
                              physics: const AlwaysScrollableScrollPhysics(),
                              padding: const EdgeInsets.fromLTRB(16, 16, 16, 164),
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
                                final item = vm.items[index];
                                return _PengajuanItemCard(
                                  item: item,
                                  onTap: () => context.push(
                                    AppRoutes.pengajuanDetailPath(item.id),
                                    extra: item,
                                  ),
                                );
                              },
                            ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterBar extends StatelessWidget {
  const _FilterBar({required this.vm});

  final PengajuanViewModel vm;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          Expanded(
            child: DropdownButtonFormField<String?>(
              key: const Key('pengajuan_status_filter'),
              initialValue: vm.selectedStatus,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Status',
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
              ),
              items: [
                const DropdownMenuItem<String?>(
                  value: null,
                  child: Text('Semua Status'),
                ),
                ...vm.statusOptions.map(
                  (opt) => DropdownMenuItem<String?>(
                    value: opt.value,
                    child: Text(opt.label),
                  ),
                ),
              ],
              onChanged: vm.setStatusFilter,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: DropdownButtonFormField<String?>(
              key: const Key('pengajuan_jenis_filter'),
              initialValue: vm.selectedJenis,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Jenis',
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
              ),
              items: [
                const DropdownMenuItem<String?>(
                  value: null,
                  child: Text('Semua Jenis'),
                ),
                ...vm.jenisOptions.map(
                  (opt) => DropdownMenuItem<String?>(
                    value: opt.value,
                    child: Text(opt.label),
                  ),
                ),
              ],
              onChanged: vm.setJenisFilter,
            ),
          ),
          if (vm.hasActiveFilters) ...[
            const SizedBox(width: 4),
            IconButton(
              tooltip: 'Reset filter',
              onPressed: vm.clearFilters,
              icon: const Icon(Icons.close_rounded),
            ),
          ],
        ],
      ),
    );
  }
}

class _PengajuanItemCard extends StatelessWidget {
  const _PengajuanItemCard({
    required this.item,
    required this.onTap,
  });

  final PengajuanModel item;
  final VoidCallback onTap;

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
    final statusColor = _statusColor(item.status);

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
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
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      item.statusLabel,
                      style: TextStyle(
                        color: statusColor,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(
                    Icons.calendar_today_outlined,
                    size: 15,
                    color: Color(0xFF64748B),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    item.rentangTanggal,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF334155),
                    ),
                  ),
                  if (item.jamKoreksi != null &&
                      item.jamKoreksi!.isNotEmpty) ...[
                    const SizedBox(width: 10),
                    const Icon(
                      Icons.access_time_rounded,
                      size: 15,
                      color: AppTheme.primaryColor,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      item.jamKoreksi!,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.primaryColor,
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 8),
              Text(
                item.alasan,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  color: Color(0xFF475569),
                ),
              ),
              if (item.hasLampiran) ...[
                const SizedBox(height: 8),
                const Row(
                  children: [
                    Icon(
                      Icons.attach_file_rounded,
                      size: 15,
                      color: AppTheme.primaryColor,
                    ),
                    SizedBox(width: 4),
                    Text(
                      'Memiliki lampiran',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.primaryColor,
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
