import 'package:absen_pkm/domain/models/user_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('UserModel JSON serialization', () {
    test('parses complete user payload from API', () {
      final json = <String, dynamic>{
        'id': '0194-user',
        'name': 'Budi Santoso',
        'username': 'budi.santoso',
        'email': 'budi@pkm-merdeka.go.id',
        'role': {
          'id': '0194-role',
          'nama': 'Pegawai',
          'slug': 'pegawai',
        },
        'pegawai': {
          'id': '0194-pegawai',
          'nama': 'Budi Santoso, S.Kep',
          'nip': '199001012020011001',
          'shift_tim': 'A',
          'shift_tim_label': 'Tim A',
          'jabatan': {'id': '0194-jab', 'nama_jabatan': 'Perawat'},
          'unit': {'id': '0194-unit', 'nama_unit': 'Poli Umum'},
        },
      };

      final user = UserModel.fromJson(json);

      expect(user.id, '0194-user');
      expect(user.username, 'budi.santoso');
      expect(user.email, 'budi@pkm-merdeka.go.id');
      expect(user.role?.nama, 'Pegawai');
      expect(user.pegawai?.nip, '199001012020011001');
      expect(user.pegawai?.shiftTimLabel, 'Tim A');
      expect(user.pegawai?.jabatan?.namaJabatan, 'Perawat');
      expect(user.pegawai?.unit?.namaUnit, 'Poli Umum');
      expect(user.displayName, 'Budi Santoso, S.Kep');
      expect(user.initials, 'BS');

      final serialized = user.toJson();
      expect(serialized['username'], 'budi.santoso');
      expect((serialized['role'] as Map<String, dynamic>)['slug'], 'pegawai');
    });

    test('handles nullable role, pegawai, jabatan, and unit gracefully', () {
      final json = <String, dynamic>{
        'id': '0194-user',
        'name': 'Admin Sistem',
        'username': 'admin',
        'email': null,
        'role': null,
        'pegawai': null,
      };

      final user = UserModel.fromJson(json);

      expect(user.role, isNull);
      expect(user.pegawai, isNull);
      expect(user.email, isNull);
      expect(user.displayName, 'Admin Sistem');
      expect(user.initials, 'AS');
    });
  });
}
