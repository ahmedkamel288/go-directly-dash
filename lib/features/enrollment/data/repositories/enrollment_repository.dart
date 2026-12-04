import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/enrollment_model.dart';

final enrollmentsRepositoryProvider = Provider<EnrollmentsRepository>((ref) {
  return EnrollmentsRepository(FirebaseFirestore.instance);
});

final enrollmentsStreamProvider = StreamProvider<List<EnrollmentModel>>((ref) {
  final repo = ref.watch(enrollmentsRepositoryProvider);
  return repo.streamEnrollments();
});

final pendingEnrollmentsStreamProvider = StreamProvider<List<EnrollmentModel>>((ref) {
  final repo = ref.watch(enrollmentsRepositoryProvider);
  return repo.streamPendingEnrollments();
});

class EnrollmentsRepository {
  final FirebaseFirestore _firestore;

  EnrollmentsRepository(this._firestore);

  CollectionReference get _collection => _firestore.collection('enrollments');

  Stream<List<EnrollmentModel>> streamEnrollments() {
    return _collection
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) => EnrollmentModel.fromFirestore(doc)).toList();
    });
  }

  Stream<List<EnrollmentModel>> streamPendingEnrollments() {
    return _collection
        .where('status', isEqualTo: 'pending')
        .snapshots()
        .map((snapshot) {
      final list = snapshot.docs.map((doc) => EnrollmentModel.fromFirestore(doc)).toList();
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  Future<void> updateStatus(String enrollmentId, String newStatus, {String? adminNotes}) async {
    final Map<String, dynamic> updateData = {
      'status': newStatus,
      'updatedAt': Timestamp.now(),
    };
    if (adminNotes != null) {
      updateData['adminNotes'] = adminNotes;
    }
    await _collection.doc(enrollmentId).update(updateData);
  }

  Future<void> deleteEnrollment(String enrollmentId) async {
    await _collection.doc(enrollmentId).delete();
  }
}
