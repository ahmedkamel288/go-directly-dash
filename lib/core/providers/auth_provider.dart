import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:flutter_riverpod/flutter_riverpod.dart';

final authStateProvider = StreamProvider<fb.User?>((ref) {
  return fb.FirebaseAuth.instance.authStateChanges();
});

class AuthController extends StateNotifier<AsyncValue<fb.User?>> {
  final fb.FirebaseAuth _auth = fb.FirebaseAuth.instance;

  AuthController() : super(const AsyncValue.loading()) {
    _auth.authStateChanges().listen((user) {
      state = AsyncValue.data(user);
    });
  }

  Future<void> login(String email, String password) async {
    state = const AsyncValue.loading();
    try {
      final cred = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password.trim(),
      );
      final user = cred.user;
      if (user == null) {
        throw Exception('فشل تسجيل الدخول.');
      }

      // Sync & verify with Firestore 'users' collection
      final userDocRef = FirebaseFirestore.instance.collection('users').doc(user.uid);
      final doc = await userDocRef.get();

      if (!doc.exists) {
        // Zero-Trust verification: If system has existing admins, this account is missing/deleted!
        final existingAdmins = await FirebaseFirestore.instance.collection('users').limit(1).get();
        if (existingAdmins.docs.isEmpty) {
          // First-ever bootstrap only when the collection is completely empty
          await userDocRef.set({
            'email': user.email ?? email.trim(),
            'name': user.displayName?.isNotEmpty == true ? user.displayName! : 'Super Admin',
            'role': 'super_admin',
            'isActive': true,
            'isDeleted': false,
            'createdAt': FieldValue.serverTimestamp(),
            'lastLoginAt': FieldValue.serverTimestamp(),
            'createdBy': 'Initial System Setup',
          });
          return;
        }

        // Account was deleted or not registered as an admin -> reject and revoke session immediately
        await _auth.signOut();
        throw Exception('هذا الحساب تم حذفه نهائياً أو غير مصرح له كمسؤول.');
      }

      final data = doc.data()!;
      final isDeleted = data['isDeleted'] as bool? ?? false;
      if (isDeleted) {
        await _auth.signOut();
        throw Exception('تم حذف هذا الحساب نهائياً ولا يملك صلاحية الدخول للنظام.');
      }

      final isActive = data['isActive'] as bool? ?? true;
      if (!isActive) {
        await _auth.signOut();
        throw Exception('تم إيقاف هذا الحساب مؤقتاً. يرجى التواصل مع إدارة النظام.');
      }

      final role = data['role'] as String? ?? '';
      if (role != 'super_admin' && role != 'admin') {
        await _auth.signOut();
        throw Exception('هذا الحساب لا يملك صلاحيات مسؤول للدخول إلى لوحة التحكم.');
      }

      // Active & verified admin -> record login timestamp
      await userDocRef.update({
        'lastLoginAt': FieldValue.serverTimestamp(),
      });
    } catch (e, st) {
      if (_auth.currentUser != null) {
        try {
          await _auth.signOut();
        } catch (_) {}
      }
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> logout() async {
    await _auth.signOut();
  }
}

final authControllerProvider = StateNotifierProvider<AuthController, AsyncValue<fb.User?>>((ref) {
  return AuthController();
});

String getAuthErrorMessage(dynamic error, bool isAr) {
  if (error is fb.FirebaseAuthException) {
    switch (error.code) {
      case 'user-not-found':
        return isAr ? 'لا يوجد حساب مسجل بهذا البريد الإلكتروني' : 'No user found for this email';
      case 'wrong-password':
      case 'invalid-credential':
        return isAr ? 'كلمة المرور أو البريد الإلكتروني غير صحيح' : 'Invalid email or password';
      case 'email-already-in-use':
        return isAr ? 'البريد الإلكتروني مسجل مسبقاً' : 'Email is already in use';
      case 'weak-password':
        return isAr ? 'كلمة المرور ضعيفة، يجب أن تكون 6 خانات على الأقل' : 'Password is too weak (minimum 6 characters)';
      case 'invalid-email':
        return isAr ? 'صيغة البريد الإلكتروني غير صحيحة' : 'Invalid email format';
      case 'network-request-failed':
        return isAr ? 'فشل الاتصال بالإنترنت، يرجى التحقق من الشبكة' : 'Network error, please check connection';
      default:
        return error.message ?? (isAr ? 'حدث خطأ أثناء العملية' : 'An error occurred');
    }
  }
  final msg = error.toString();
  if (msg.contains('Invalid passcode')) {
    return isAr ? 'رمز الأدمن السري غير صحيح' : 'Invalid Admin Passcode';
  }
  return msg.replaceAll('Exception:', '').trim();
}


