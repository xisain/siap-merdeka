class RoleModel {
  const RoleModel({
    required this.id,
    required this.nama,
    required this.slug,
  });

  final String id;
  final String nama;
  final String slug;

  factory RoleModel.fromJson(Map<String, dynamic> json) {
    return RoleModel(
      id: (json['id'] ?? '').toString(),
      nama: (json['nama'] ?? '').toString(),
      slug: (json['slug'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'nama': nama,
      'slug': slug,
    };
  }
}

class JabatanModel {
  const JabatanModel({
    required this.id,
    required this.namaJabatan,
  });

  final String id;
  final String namaJabatan;

  factory JabatanModel.fromJson(Map<String, dynamic> json) {
    return JabatanModel(
      id: (json['id'] ?? '').toString(),
      namaJabatan: (json['nama_jabatan'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'nama_jabatan': namaJabatan,
    };
  }
}

class UnitModel {
  const UnitModel({
    required this.id,
    required this.namaUnit,
  });

  final String id;
  final String namaUnit;

  factory UnitModel.fromJson(Map<String, dynamic> json) {
    return UnitModel(
      id: (json['id'] ?? '').toString(),
      namaUnit: (json['nama_unit'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'nama_unit': namaUnit,
    };
  }
}

class PegawaiModel {
  const PegawaiModel({
    required this.id,
    required this.nama,
    this.nip,
    this.shiftTim,
    this.shiftTimLabel,
    this.jabatan,
    this.unit,
  });

  final String id;
  final String nama;
  final String? nip;
  final String? shiftTim;
  final String? shiftTimLabel;
  final JabatanModel? jabatan;
  final UnitModel? unit;

  factory PegawaiModel.fromJson(Map<String, dynamic> json) {
    return PegawaiModel(
      id: (json['id'] ?? '').toString(),
      nama: (json['nama'] ?? '').toString(),
      nip: json['nip']?.toString(),
      shiftTim: json['shift_tim']?.toString(),
      shiftTimLabel: json['shift_tim_label']?.toString(),
      jabatan: json['jabatan'] is Map<String, dynamic>
          ? JabatanModel.fromJson(json['jabatan'] as Map<String, dynamic>)
          : null,
      unit: json['unit'] is Map<String, dynamic>
          ? UnitModel.fromJson(json['unit'] as Map<String, dynamic>)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'nama': nama,
      'nip': nip,
      'shift_tim': shiftTim,
      'shift_tim_label': shiftTimLabel,
      'jabatan': jabatan?.toJson(),
      'unit': unit?.toJson(),
    };
  }
}

class UserModel {
  const UserModel({
    required this.id,
    required this.name,
    required this.username,
    this.email,
    this.role,
    this.pegawai,
  });

  final String id;
  final String name;
  final String username;
  final String? email;
  final RoleModel? role;
  final PegawaiModel? pegawai;

  String get displayName {
    final pegawaiName = pegawai?.nama.trim();
    if (pegawaiName != null && pegawaiName.isNotEmpty) {
      return pegawaiName;
    }
    return name;
  }

  String get initials {
    final parts = displayName
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'U';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      username: (json['username'] ?? '').toString(),
      email: json['email']?.toString(),
      role: json['role'] is Map<String, dynamic>
          ? RoleModel.fromJson(json['role'] as Map<String, dynamic>)
          : null,
      pegawai: json['pegawai'] is Map<String, dynamic>
          ? PegawaiModel.fromJson(json['pegawai'] as Map<String, dynamic>)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'username': username,
      'email': email,
      'role': role?.toJson(),
      'pegawai': pegawai?.toJson(),
    };
  }
}

class LoginResult {
  const LoginResult({
    required this.token,
    required this.user,
    required this.message,
  });

  final String token;
  final UserModel user;
  final String message;
}
