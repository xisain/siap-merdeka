import 'package:absen_pkm/domain/models/pengajuan_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('PengajuanModel JSON serialization', () {
    test('parses paginated PengajuanPageModel with dynamic meta options', () {
      final json = <String, dynamic>{
        'data': [
          {
            'id': 'pgj-1',
            'jenis': 'Izin',
            'jenis_label': 'Izin',
            'status': 'Menunggu',
            'status_label': 'Menunggu',
            'tanggal_mulai': '2026-06-15',
            'tanggal_selesai': '2026-06-16',
            'jam_koreksi': null,
            'alasan': 'Urusan keluarga',
            'has_lampiran': true,
            'lampiran_url': 'https://example.com/api/v1/absensi/pengajuan/pgj-1/lampiran',
            'catatan_penyetuju': null,
            'diproses_oleh': null,
            'diproses_pada': null,
            'created_at': '2026-06-10T08:00:00+07:00',
          },
        ],
        'meta': {
          'current_page': 1,
          'last_page': 2,
          'per_page': 15,
          'total': 16,
          'pending_count': 3,
          'jenis_options': [
            {'value': 'Izin', 'label': 'Izin', 'is_koreksi': false},
            {'value': 'Koreksi Masuk', 'label': 'Koreksi Masuk', 'is_koreksi': true},
          ],
          'status_options': [
            {'value': 'Menunggu', 'label': 'Menunggu'},
            {'value': 'Disetujui', 'label': 'Disetujui'},
          ],
        },
      };

      final page = PengajuanPageModel.fromJson(json);

      expect(page.items.length, 1);
      expect(page.items.first.rentangTanggal, '2026-06-15 s/d 2026-06-16');
      expect(page.items.first.hasLampiran, isTrue);
      expect(page.items.first.isKoreksi, isFalse);
      expect(page.meta.pendingCount, 3);
      expect(page.meta.hasMore, isTrue);
      expect(page.meta.jenisOptions.length, 2);
      expect(page.meta.jenisOptions.last.isKoreksi, isTrue);
    });
  });
}
