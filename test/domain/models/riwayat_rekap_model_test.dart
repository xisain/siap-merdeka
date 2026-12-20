import 'package:absen_pkm/domain/models/riwayat_rekap_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Riwayat & Rekap JSON serialization', () {
    test('parses paginated RiwayatPageModel with selfie URLs', () {
      final json = <String, dynamic>{
        'data': [
          {
            'id': 'abs-1',
            'tanggal': '2026-06-10',
            'jam_masuk': '07:25',
            'jam_keluar': '16:05',
            'durasi': '8j 40m',
            'status': 'Hadir',
            'kegiatan_harian': 'Pelayanan pasien poli umum.',
            'lokasi_masuk': 'Puskesmas Merdeka',
            'foto_masuk_url': 'https://example.com/api/v1/absensi/foto/abs-1/masuk',
            'foto_keluar_url': 'https://example.com/api/v1/absensi/foto/abs-1/keluar',
          },
        ],
        'meta': {
          'current_page': 1,
          'last_page': 3,
          'per_page': 15,
          'total': 42,
        },
      };

      final page = RiwayatPageModel.fromJson(json);

      expect(page.items.length, 1);
      expect(page.items.first.fotoMasukUrl, contains('/masuk'));
      expect(page.items.first.fotoKeluarUrl, contains('/keluar'));
      expect(page.meta.currentPage, 1);
      expect(page.meta.lastPage, 3);
      expect(page.meta.hasMore, isTrue);
    });

    test('parses RekapBulananModel with summary and daily records', () {
      final json = <String, dynamic>{
        'bulan': '2026-06',
        'periode_label': 'Juni 2026',
        'summary': {
          'hadir': 18,
          'lengkap': 17,
          'terlambat': 1,
          'pulang_cepat': 0,
          'belum_pulang': 1,
          'tidak_hadir': 0,
          'izin': 1,
          'sakit': 0,
          'cuti': 0,
          'dinas_luar': 1,
          'kinerja_terisi': 17,
        },
        'days': [
          {
            'day': 1,
            'date': '2026-06-01',
            'date_label': '01 Jun 2026',
            'day_name': 'Senin',
            'is_working_day': true,
            'is_sunday': false,
            'is_saturday': false,
            'is_future': false,
            'schedule_label': '07:30 – 16:00',
            'masuk': '07:25',
            'keluar': '16:05',
            'durasi': '8j 40m',
            'status': 'Hadir',
            'status_label': 'Hadir',
            'status_tone': 'emerald',
            'kegiatan_harian': 'Pelayanan pasien...',
            'has_record': true,
          },
        ],
      };

      final rekap = RekapBulananModel.fromJson(json);

      expect(rekap.bulan, '2026-06');
      expect(rekap.periodeLabel, 'Juni 2026');
      expect(rekap.summary.hadir, 18);
      expect(rekap.summary.kinerjaTerisi, 17);
      expect(rekap.days.length, 1);
      expect(rekap.days.first.statusTone, 'emerald');
      expect(rekap.days.first.hasRecord, isTrue);
    });
  });
}
