import 'package:cloud_firestore/cloud_firestore.dart';

/// Admin User Model representing accounts stored in the 'users' collection
class AdminUserModel {
  final String id;
  final String email;
  final String name;
  final String role; // 'super_admin' | 'admin'
  final bool isActive;
  final bool isDeleted;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final DateTime? lastLoginAt;
  final DateTime? deletedAt;
  final String? createdBy;
  final String? deletedBy;

  const AdminUserModel({
    required this.id,
    required this.email,
    required this.name,
    required this.role,
    this.isActive = true,
    this.isDeleted = false,
    required this.createdAt,
    this.updatedAt,
    this.lastLoginAt,
    this.deletedAt,
    this.createdBy,
    this.deletedBy,
  });

  bool get isSuperAdmin => role == 'super_admin';
  bool get isAdmin => role == 'admin';

  String localizedRoleName(bool isAr) {
    if (isSuperAdmin) {
      return isAr ? 'سوبر أدمن' : 'Super Admin';
    }
    return isAr ? 'أدمن عادي' : 'Admin';
  }

  factory AdminUserModel.fromFirestore(DocumentSnapshot doc) {
    final data = (doc.data() as Map<String, dynamic>?) ?? {};
    return AdminUserModel.fromMap(data, id: doc.id);
  }

  factory AdminUserModel.fromMap(Map<String, dynamic> map, {required String id}) {
    DateTime parseDate(dynamic val) {
      if (val is Timestamp) return val.toDate();
      if (val is String) return DateTime.tryParse(val) ?? DateTime.now();
      return DateTime.now();
    }

    return AdminUserModel(
      id: id,
      email: map['email'] as String? ?? '',
      name: map['name'] as String? ?? (map['displayName'] as String? ?? ''),
      role: map['role'] as String? ?? 'admin',
      isActive: map['isActive'] as bool? ?? true,
      isDeleted: map['isDeleted'] as bool? ?? false,
      createdAt: map['createdAt'] != null ? parseDate(map['createdAt']) : DateTime.now(),
      updatedAt: map['updatedAt'] != null ? parseDate(map['updatedAt']) : null,
      lastLoginAt: map['lastLoginAt'] != null ? parseDate(map['lastLoginAt']) : null,
      deletedAt: map['deletedAt'] != null ? parseDate(map['deletedAt']) : null,
      createdBy: map['createdBy'] as String?,
      deletedBy: map['deletedBy'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'email': email,
      'name': name,
      'role': role,
      'isActive': isActive,
      'isDeleted': isDeleted,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': updatedAt != null ? Timestamp.fromDate(updatedAt!) : FieldValue.serverTimestamp(),
      'lastLoginAt': lastLoginAt != null ? Timestamp.fromDate(lastLoginAt!) : null,
      'deletedAt': deletedAt != null ? Timestamp.fromDate(deletedAt!) : null,
      'createdBy': createdBy,
      'deletedBy': deletedBy,
    };
  }

  AdminUserModel copyWith({
    String? id,
    String? email,
    String? name,
    String? role,
    bool? isActive,
    bool? isDeleted,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? lastLoginAt,
    DateTime? deletedAt,
    String? createdBy,
    String? deletedBy,
  }) {
    return AdminUserModel(
      id: id ?? this.id,
      email: email ?? this.email,
      name: name ?? this.name,
      role: role ?? this.role,
      isActive: isActive ?? this.isActive,
      isDeleted: isDeleted ?? this.isDeleted,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      lastLoginAt: lastLoginAt ?? this.lastLoginAt,
      deletedAt: deletedAt ?? this.deletedAt,
      createdBy: createdBy ?? this.createdBy,
      deletedBy: deletedBy ?? this.deletedBy,
    );
  }
}
