import 'package:absen_pkm/domain/models/absensi_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AbsensiStatusModel JSON serialization', () {
    test('parses complete /absensi/status response', () {
      final json = <String, dynamic>{
        'today': '2026-06-10',
        'server_time': '2026-06-10T07:25:00+07:00',
        'absensi_hari_ini': null,
        'jadwal_hari_ini': {
          'is_working_day': true,
          'jam_masuk': '07:30:00',
          'jam_pulang': '16:00:00',
          'batas_terlambat': '07:45:00',
          'keterangan': 'Senin – Kamis',
        },
        'pengaturan': {
          'wajib_selfie': true,
          'maks_akurasi_gps_meter': 50,
          'wajib_wifi_kantor': false,
          'batas_awal_masuk': '06:00',
          'batas_akhir_pulang': '18:00',
          'toleransi_terlambat_menit': 15,
        },
        'lokasi_terdaftar': [
          {
            'id': 'loc-1',
            'nama_lokasi': 'Puskesmas Merdeka',
            'alamat': 'Jl. Merdeka No. 1',
            'latitude': -2.9761,
            'longitude': 104.7754,
            'radius_meter': 100,
          },
        ],
        'riwayat_terbaru': [
          {
            'id': 'abs-1',
            'tanggal': '2026-06-09',
            'jam_masuk': '07:20',
            'jam_keluar': '16:05',
            'durasi': '8j 45m',
            'status': 'Hadir',
          },
        ],
      };

      final model = AbsensiStatusModel.fromJson(json);

      expect(model.today, '2026-06-10');
      expect(model.formattedServerTimeWib, '07:25 WIB');
      expect(model.absensiHariIni, isNull);
      expect(model.jadwalHariIni?.isWorkingDay, isTrue);
      expect(model.jadwalHariIni?.jamMasuk, '07:30:00');
      expect(model.pengaturan.wajibSelfie, isTrue);
      expect(model.pengaturan.maksAkurasiGpsMeter, 50);
      expect(model.lokasiTerdaftar.length, 1);
      expect(model.lokasiTerdaftar.first.namaLokasi, 'Puskesmas Merdeka');
      expect(model.riwayatTerbaru.length, 1);
      expect(model.riwayatTerbaru.first.durasi, '8j 45m');
    });

    test('parses CekLokasiResultModel for valid and out-of-radius responses', () {
      final valid = CekLokasiResultModel.fromJson({
        'valid': true,
        'dinas_luar': false,
        'lokasi_id': 'loc-1',
        'lokasi': 'Puskesmas Merdeka',
        'jarak': 15,
        'radius': 100,
        'message': 'Lokasi terverifikasi di Puskesmas Merdeka.',
      });
      expect(valid.valid, isTrue);
      expect(valid.jarak, 15);
      expect(valid.radius, 100);

      final invalid = CekLokasiResultModel.fromJson({
        'valid': false,
        'lokasi_id': 'loc-1',
        'lokasi': 'Puskesmas Merdeka',
        'jarak': 350,
        'radius': 100,
        'message': 'Anda berada 350 meter dari Puskesmas Merdeka.',
      });
      expect(invalid.valid, isFalse);
      expect(invalid.jarak, 350);
    });
  });
}
