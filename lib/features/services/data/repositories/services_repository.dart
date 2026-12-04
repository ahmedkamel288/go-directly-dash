import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/service_model.dart';

final servicesRepositoryProvider = Provider((ref) => ServicesRepository());

final servicesStreamProvider = StreamProvider<List<ServiceModel>>((ref) {
  final repo = ref.watch(servicesRepositoryProvider);
  return repo.getServices();
});

class ServicesRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Stream<List<ServiceModel>> getServices() {
    return _firestore.collection('services').snapshots().map((snapshot) {
      return snapshot.docs.map((doc) => ServiceModel.fromMap(doc.data(), id: doc.id)).toList();
    });
  }

  Future<void> addService(ServiceModel service) async {
    await _firestore.collection('services').doc(service.id).set(service.toMap());
  }

  Future<void> updateService(ServiceModel service) async {
    await _firestore.collection('services').doc(service.id).update(service.toMap());
  }

  Future<void> deleteService(String id) async {
    await _firestore.collection('services').doc(id).delete();
  }
}
