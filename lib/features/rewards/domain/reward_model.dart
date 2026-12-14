class RewardModel {
  final String id;
  final String name;
  final String? description;
  final String? imagePath;
  final int pointsCost;
  final int stock;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;

  const RewardModel({
    required this.id,
    required this.name,
    this.description,
    this.imagePath,
    required this.pointsCost,
    required this.stock,
    this.isActive = true,
    required this.createdAt,
    required this.updatedAt,
  });

  bool get isAvailable => isActive && stock > 0;

  String get stockDisplay {
    if (stock <= 0) return 'Stok Habis';
    if (stock <= 5) return 'Sisa $stock pcs';
    return 'Tersedia ($stock pcs)';
  }

  factory RewardModel.fromJson(Map<String, dynamic> json) {
    return RewardModel(
      id: json['id'] as String,
      name: json['name'] as String? ?? 'Hadiah Kampus',
      description: json['description'] as String?,
      imagePath: json['image_path'] as String?,
      pointsCost: (json['points_cost'] as num?)?.toInt() ?? 50,
      stock: (json['stock'] as num?)?.toInt() ?? 0,
      isActive: json['is_active'] as bool? ?? true,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : DateTime.now(),
      updatedAt: json['updated_at'] != null
          ? DateTime.parse(json['updated_at'] as String)
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      if (description != null) 'description': description,
      if (imagePath != null) 'image_path': imagePath,
      'points_cost': pointsCost,
      'stock': stock,
      'is_active': isActive,
    };
  }
}
