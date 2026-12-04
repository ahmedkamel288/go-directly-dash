import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/admin_user_model.dart';
import '../../../../core/providers/auth_provider.dart';

final adminsRepositoryProvider = Provider<AdminsRepository>((ref) {
  return AdminsRepository(
    firestore: FirebaseFirestore.instance,
    auth: FirebaseAuth.instance,
  );
});

final adminsStreamProvider = StreamProvider<List<AdminUserModel>>((ref) {
  final repo = ref.watch(adminsRepositoryProvider);
  return repo.streamAdmins();
});

/// Streams the currently logged in admin's profile document from 'users' collection
final currentAdminModelProvider = StreamProvider<AdminUserModel?>((ref) {
  final authUser = ref.watch(authStateProvider).value;
  if (authUser == null) return Stream.value(null);

  final repo = ref.watch(adminsRepositoryProvider);
  return repo.streamAdmin(authUser.uid);
});

class AdminsRepository {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  AdminsRepository({
    required FirebaseFirestore firestore,
    required FirebaseAuth auth,
  })  : _firestore = firestore,
        _auth = auth;

  CollectionReference get _usersCol => _firestore.collection('users');

  /// Streams all admin accounts in the 'users' collection (excluding deleted accounts)
  Stream<List<AdminUserModel>> streamAdmins() {
    return _usersCol
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map((doc) => AdminUserModel.fromFirestore(doc))
          .where((admin) => !admin.isDeleted)
          .toList();
    });
  }

  /// Streams a single admin user by UID
  Stream<AdminUserModel?> streamAdmin(String uid) {
    return _usersCol.doc(uid).snapshots().map((doc) {
      if (!doc.exists) return null;
      final admin = AdminUserModel.fromFirestore(doc);
      if (admin.isDeleted) return null;
      return admin;
    });
  }

  /// Fetches an admin user once by UID
  Future<AdminUserModel?> getAdmin(String uid) async {
    final doc = await _usersCol.doc(uid).get();
    if (!doc.exists) return null;
    final admin = AdminUserModel.fromFirestore(doc);
    if (admin.isDeleted) return null;
    return admin;
  }

  /// Ensures current logged in user has a valid doc in 'users'.
  /// Rejects deleted or inactive users immediately.
  Future<AdminUserModel> ensureCurrentUserSynced(User user) async {
    final doc = await _usersCol.doc(user.uid).get();
    if (!doc.exists) {
      await _auth.signOut();
      throw Exception('هذا الحساب تم حذفه أو غير مصرح له كمسؤول.');
    }
    final admin = AdminUserModel.fromFirestore(doc);
    if (admin.isDeleted || !admin.isActive) {
      await _auth.signOut();
      throw Exception('هذا الحساب معطل أو تم حذفه.');
    }
    // Update lastLoginAt
    await _usersCol.doc(user.uid).update({
      'lastLoginAt': FieldValue.serverTimestamp(),
    });
    return admin;
  }

  /// Creates a new Admin or Super Admin account without signing out the current admin.
  /// Uses a temporary FirebaseApp instance to create credentials safely.
  Future<AdminUserModel> createAdminAccount({
    required String name,
    required String email,
    required String password,
    required String role, // 'super_admin' | 'admin'
    required String creatorEmail,
    bool creatorIsSuperAdmin = true,
  }) async {
    if (role == 'super_admin' && !creatorIsSuperAdmin) {
      throw Exception('عفواً، لا يملك الأدمن العادي صلاحية إنشاء حساب سوبر أدمن.');
    }

    final appName = 'AdminCreatorApp_${DateTime.now().millisecondsSinceEpoch}';
    FirebaseApp? tempApp;

    try {
      tempApp = await Firebase.initializeApp(
        name: appName,
        options: Firebase.app().options,
      );

      final tempAuth = FirebaseAuth.instanceFor(app: tempApp);
      final cred = await tempAuth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password.trim(),
      );

      final uid = cred.user!.uid;
      await tempAuth.signOut();

      final newAdmin = AdminUserModel(
        id: uid,
        email: email.trim(),
        name: name.trim(),
        role: role,
        isActive: true,
        createdAt: DateTime.now(),
        createdBy: creatorEmail,
      );

      // Write to the main Firestore 'users' collection
      await _usersCol.doc(uid).set(newAdmin.toMap());
      return newAdmin;
    } finally {
      if (tempApp != null) {
        await tempApp.delete();
      }
    }
  }

  /// Updates an admin's role
  Future<void> updateAdminRole(String uid, String newRole) async {
    await _usersCol.doc(uid).update({
      'role': newRole,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Toggles an admin active status with permission checks
  Future<void> toggleAdminStatus({
    required String targetUid,
    required bool isActive,
    required bool currentIsSuperAdmin,
  }) async {
    final doc = await _usersCol.doc(targetUid).get();
    if (!doc.exists) return;
    final target = AdminUserModel.fromFirestore(doc);

    // Rule: Regular Admin CANNOT deactivate or toggle a Super Admin
    if (target.isSuperAdmin && !currentIsSuperAdmin) {
      throw Exception('عفواً، لا يملك الأدمن العادي صلاحية تعطيل أو تعديل حساب سوبر أدمن.');
    }

    await _usersCol.doc(targetUid).update({
      'isActive': isActive,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Deletes an admin with strict permission enforcement:
  /// - A Regular Admin CANNOT delete a Super Admin.
  /// - A Super Admin CAN delete a Regular Admin.
  /// - Cannot delete your own currently logged in account.
  /// - Cannot delete the last Super Admin in the system.
  Future<void> deleteAdmin({
    required String targetUid,
    required String currentAdminUid,
    required bool currentIsSuperAdmin,
  }) async {
    if (targetUid == currentAdminUid) {
      throw Exception('لا يمكنك حذف حسابك الحالي المسجل به الدخول.');
    }

    final targetDoc = await _usersCol.doc(targetUid).get();
    if (!targetDoc.exists) {
      throw Exception('حساب الأدمن المراد حذفه غير موجود.');
    }

    final targetAdmin = AdminUserModel.fromFirestore(targetDoc);

    // Rule: Regular Admin cannot delete Super Admin
    if (targetAdmin.isSuperAdmin && !currentIsSuperAdmin) {
      throw Exception('عفواً، لا يملك الأدمن العادي صلاحية حذف حساب سوبر أدمن.');
    }

    // Rule: Cannot delete the last remaining active Super Admin
    if (targetAdmin.isSuperAdmin) {
      final superAdminsSnap = await _usersCol.where('role', isEqualTo: 'super_admin').get();
      final activeSuperAdmins = superAdminsSnap.docs
          .map((d) => AdminUserModel.fromFirestore(d))
          .where((a) => !a.isDeleted)
          .toList();
      if (activeSuperAdmins.length <= 1) {
        throw Exception('لا يمكن حذف آخر حساب سوبر أدمن في النظام لحماية الوصول.');
      }
    }

    // Fetch deleting admin's identity for audit trail
    final currentAdminDoc = await _usersCol.doc(currentAdminUid).get();
    final currentEmail = (currentAdminDoc.data() as Map<String, dynamic>?)?['email'] ?? 'Super Admin';

    // Soft-delete / Tombstone: Revoke all privileges permanently
    await _usersCol.doc(targetUid).set({
      'isDeleted': true,
      'isActive': false,
      'role': 'revoked',
      'deletedAt': FieldValue.serverTimestamp(),
      'deletedBy': currentEmail,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  /// Sends a password reset email to the admin with permission check
  Future<void> sendPasswordReset({
    required String targetEmail,
    required bool targetIsSuperAdmin,
    required bool currentIsSuperAdmin,
  }) async {
    if (targetIsSuperAdmin && !currentIsSuperAdmin) {
      throw Exception('عفواً، لا يملك الأدمن العادي صلاحية طلب إعادة تعيين كلمة مرور سوبر أدمن.');
    }
    await _auth.sendPasswordResetEmail(email: targetEmail.trim());
  }
}
