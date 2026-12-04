import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../institutes/data/models/institute_model.dart';

final housingRepositoryProvider = Provider<HousingRepository>((ref) {
  return HousingRepository(FirebaseFirestore.instance);
});

final housingStreamProvider = StreamProvider<List<HousingOption>>((ref) {
  final repo = ref.watch(housingRepositoryProvider);
  return repo.streamHousingOptions();
});

class HousingRepository {
  final FirebaseFirestore _firestore;

  HousingRepository(this._firestore);

  CollectionReference get _collection => _firestore.collection('housing');

  Stream<List<HousingOption>> streamHousingOptions() {
    return _collection.snapshots().map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        data['key'] = doc.id; // use doc id as key
        return HousingOption.fromMap(data);
      }).toList();
    });
  }

  Future<void> addHousingOption(HousingOption option) async {
    final docRef = _collection.doc();
    final data = option.toMap();
    data['key'] = docRef.id;
    await docRef.set(data);
  }

  Future<void> updateHousingOption(HousingOption option) async {
    await _collection.doc(option.key).update(option.toMap());
  }

  Future<void> deleteHousingOption(String key) async {
    await _collection.doc(key).delete();
  }
}
