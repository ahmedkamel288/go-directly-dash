import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/institute_model.dart';

final institutesRepositoryProvider = Provider<InstitutesRepository>((ref) {
  return InstitutesRepository(FirebaseFirestore.instance);
});

final institutesStreamProvider = StreamProvider<List<InstituteModel>>((ref) {
  final repo = ref.watch(institutesRepositoryProvider);
  return repo.streamInstitutes();
});

class InstitutesRepository {
  final FirebaseFirestore _firestore;

  InstitutesRepository(this._firestore);

  CollectionReference get _collection => _firestore.collection('institutes');

  Stream<List<InstituteModel>> streamInstitutes() {
    return _collection.snapshots().map((snapshot) {
      return snapshot.docs.map((doc) => InstituteModel.fromFirestore(doc)).toList();
    });
  }

  Future<void> addInstitute(InstituteModel institute) async {
    final docRef = _collection.doc();
    await docRef.set(institute.toMap());
  }

  Future<void> updateInstitute(InstituteModel institute) async {
    await _collection.doc(institute.id).update(institute.toMap());
  }

  /// Partial update for saving specific sections independently (courses, housing, bank details, etc.)
  Future<void> updateInstituteFields(String instituteId, Map<String, dynamic> data) async {
    await _collection.doc(instituteId).update(data);
  }

  Future<void> deleteInstitute(String instituteId) async {
    await _collection.doc(instituteId).delete();
  }

  Future<void> updateContacts(String instituteId, List<InstituteContact> contacts) async {
    await _collection.doc(instituteId).update({
      'contacts': contacts.map((c) => c.toMap()).toList(),
    });
  }

  Future<void> toggleActiveStatus(String instituteId, bool currentStatus) async {
    await _collection.doc(instituteId).update({
      'isActive': !currentStatus,
    });
  }

  /// Deactivates all institutes belonging to a specific country
  Future<void> deactivateInstitutesByCountry(String countryId) async {
    try {
      final query = await _collection.where('countryId', isEqualTo: countryId).get();
      final batch = _firestore.batch();
      for (final doc in query.docs) {
        batch.update(doc.reference, {'isActive': false});
      }
      await batch.commit();
    } catch (_) {}
  }
}
