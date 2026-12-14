class UserProfile {
  final String id;
  final String fullName;
  final String? nim;
  final String? email;
  final String? avatarUrl;
  final String? jurusan;
  final String role; // 'user' | 'admin'
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const UserProfile({
    required this.id,
    required this.fullName,
    this.nim,
    this.email,
    this.avatarUrl,
    this.jurusan,
    this.role = 'user',
    this.createdAt,
    this.updatedAt,
  });

  bool get isAdmin => role.toLowerCase() == 'admin';

  /// Singkatan jurusan untuk KTM card (maks 3 kata)
  String get jurusanShort {
    if (jurusan == null || jurusan!.isEmpty) return 'UBSI Kaliabang';
    final parts = jurusan!.split(' ');
    if (parts.length <= 3) return jurusan!;
    return '${parts.take(3).join(' ')}…';
  }

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      id: json['id'] as String,
      fullName: json['full_name'] as String? ?? 'Pengguna',
      nim: json['nim'] as String?,
      email: json['email'] as String?,
      avatarUrl: json['avatar_url'] as String?,
      jurusan: json['jurusan'] as String?,
      role: json['role'] as String? ?? 'user',
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'] as String)
          : null,
      updatedAt: json['updated_at'] != null
          ? DateTime.tryParse(json['updated_at'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'full_name': fullName,
      'nim': nim,
      'email': email,
      'avatar_url': avatarUrl,
      'jurusan': jurusan,
      'role': role,
    };
  }

  UserProfile copyWith({
    String? id,
    String? fullName,
    String? nim,
    String? email,
    String? avatarUrl,
    String? jurusan,
    String? role,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return UserProfile(
      id: id ?? this.id,
      fullName: fullName ?? this.fullName,
      nim: nim ?? this.nim,
      email: email ?? this.email,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      jurusan: jurusan ?? this.jurusan,
      role: role ?? this.role,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
