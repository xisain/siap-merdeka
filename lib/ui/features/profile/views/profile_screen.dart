import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/config/app_config.dart';
import '../../../../data/services/push_notification_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../auth/view_models/auth_view_model.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  Future<void> _handleRefresh(BuildContext context) async {
    final error = await context.read<AuthViewModel>().refreshProfile();
    if (error != null && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error)),
      );
    }
  }

  Future<void> _handleLogout(BuildContext context) async {
    final authVm = context.read<AuthViewModel>();
    final message = await authVm.logout();
    if (message != null && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
    }
  }

  Future<void> _confirmLogoutAll(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Keluar dari Semua Perangkat?'),
          content: const Text(
            'Tindakan ini akan mencabut sesi login Anda di seluruh ponsel '
            'atau perangkat lain yang sedang aktif.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Batal'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AppTheme.dangerColor,
                minimumSize: const Size(0, 42),
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Keluar Semua'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !context.mounted) return;
    final message = await context.read<AuthViewModel>().logoutAll();
    if (message != null && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final authVm = context.watch<AuthViewModel>();
    final pushService = context.watch<PushNotificationService?>();
    final user = authVm.user;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profil Pegawai'),
        actions: [
          IconButton(
            tooltip: 'Muat ulang profil',
            onPressed: authVm.isRefreshingProfile
                ? null
                : () => _handleRefresh(context),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => _handleRefresh(context),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 108),
          children: [
            if (AppConfig.isStaging) ...[
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF3C7),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFF59E0B)),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.science_outlined,
                      size: 18,
                      color: Color(0xFFB45309),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Mode Staging (${Uri.tryParse(AppConfig.apiBaseUrl)?.host ?? AppConfig.apiBaseUrl})',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF92400E),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 30,
                      backgroundColor:
                          AppTheme.primaryColor.withValues(alpha: 0.14),
                      child: Text(
                        user?.initials ?? 'U',
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.primaryColor,
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            user?.displayName ?? '-',
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '@${user?.username ?? '-'}',
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium
                                ?.copyWith(color: const Color(0xFF64748B)),
                          ),
                          if (user?.role != null) ...[
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: AppTheme.primaryColor
                                    .withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                user!.role!.nama,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: AppTheme.primaryColor,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Column(
                  children: [
                    _ProfileDetailTile(
                      icon: Icons.badge_outlined,
                      label: 'NIP',
                      value: user?.pegawai?.nip,
                    ),
                    const Divider(height: 1),
                    _ProfileDetailTile(
                      icon: Icons.work_outline_rounded,
                      label: 'Jabatan',
                      value: user?.pegawai?.jabatan?.namaJabatan,
                    ),
                    const Divider(height: 1),
                    _ProfileDetailTile(
                      icon: Icons.apartment_rounded,
                      label: 'Unit',
                      value: user?.pegawai?.unit?.namaUnit,
                    ),
                    const Divider(height: 1),
                    _ProfileDetailTile(
                      icon: Icons.schedule_rounded,
                      label: 'Shift',
                      value: user?.pegawai?.shiftTimLabel ??
                          user?.pegawai?.shiftTim,
                    ),
                    const Divider(height: 1),
                    _ProfileDetailTile(
                      icon: Icons.email_outlined,
                      label: 'Email',
                      value: user?.email,
                    ),
                  ],
                ),
              ),
            ),
            if (pushService != null) ...[
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(
                            Icons.notifications_active_outlined,
                            color: AppTheme.primaryColor,
                            size: 20,
                          ),
                          SizedBox(width: 8),
                          Text(
                            'Notifikasi Presensi',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        '${kIsWeb ? "Izin Browser" : "Izin OS"}: ${pushService.isPermissionGranted ? "Aktif" : "Belum diizinkan"}',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Status FCM: ${pushService.syncStatus}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF475569),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(0, 40),
                              ),
                              onPressed: () async {
                                await pushService.requestPermissions();
                                final ok =
                                    await pushService.syncTokenToBackend();
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        ok
                                            ? 'Token FCM tersinkronisasi.'
                                            : pushService.syncStatus,
                                      ),
                                    ),
                                  );
                                }
                              },
                              child: const Text('Sinkronkan'),
                            ),
                          ),
                          if (!kIsWeb) ...[
                            const SizedBox(width: 10),
                            Expanded(
                              child: OutlinedButton(
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size(0, 40),
                                ),
                                onPressed: () =>
                                    pushService.showTestLocalNotification(),
                                child: const Text('Tes Notifikasi'),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 24),
            OutlinedButton.icon(
              key: const Key('profile_logout_button'),
              onPressed:
                  authVm.isSubmitting ? null : () => _handleLogout(context),
              icon: const Icon(Icons.logout_rounded),
              label: const Text('Keluar (Perangkat Ini)'),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              key: const Key('profile_logout_all_button'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppTheme.dangerColor,
                side: const BorderSide(color: AppTheme.dangerColor),
              ),
              onPressed:
                  authVm.isSubmitting ? null : () => _confirmLogoutAll(context),
              icon: const Icon(Icons.devices_other_rounded),
              label: const Text('Keluar dari Semua Perangkat'),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileDetailTile extends StatelessWidget {
  const _ProfileDetailTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String? value;

  @override
  Widget build(BuildContext context) {
    final displayValue =
        (value == null || value!.trim().isEmpty) ? '-' : value!.trim();
    return ListTile(
      leading: Icon(icon, color: AppTheme.primaryColor),
      title: Text(
        label,
        style: const TextStyle(
          fontSize: 12,
          color: Color(0xFF64748B),
        ),
      ),
      subtitle: Text(
        displayValue,
        style: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w600,
          color: Color(0xFF0F172A),
        ),
      ),
    );
  }
}
