import 'package:absen_pkm/data/services/push_notification_service.dart';
import 'package:absen_pkm/ui/core/routing/app_router.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('resolveNotificationRoute', () {
    test('uses explicit whitelisted route from Laravel FCM payload', () {
      expect(
        resolveNotificationRoute({'route': '/presensi/masuk'}),
        AppRoutes.presensiMasuk,
      );
      expect(
        resolveNotificationRoute({'route': '/presensi/keluar'}),
        AppRoutes.presensiKeluar,
      );
      expect(
        resolveNotificationRoute({'route': '/pengajuan/0194-abc'}),
        '/pengajuan/0194-abc',
      );
    });

    test('maps semantic notification types to presensi and pengajuan routes',
        () {
      expect(
        resolveNotificationRoute({'type': 'presensi_masuk'}),
        AppRoutes.presensiMasuk,
      );
      expect(
        resolveNotificationRoute({'type': 'presensi_keluar'}),
        AppRoutes.presensiKeluar,
      );
      expect(
        resolveNotificationRoute({
          'type': 'pengajuan_status',
          'pengajuan_id': 'pgj-42',
        }),
        '/pengajuan/pgj-42',
      );
      expect(
        resolveNotificationRoute({'type': 'riwayat'}),
        AppRoutes.riwayat,
      );
    });

    test('falls back safely to /presensi for unknown route or empty payload',
        () {
      expect(
        resolveNotificationRoute({'route': '/unknown/admin'}),
        AppRoutes.presensi,
      );
      expect(resolveNotificationRoute(const {}), AppRoutes.presensi);
    });
  });
}
