import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/country_model.dart';

final countriesRepositoryProvider = Provider<CountriesRepository>((ref) {
  return CountriesRepository(FirebaseFirestore.instance);
});

final countriesStreamProvider = StreamProvider<List<CountryModel>>((ref) {
  final repo = ref.watch(countriesRepositoryProvider);
  return repo.streamCountries();
});

class CountriesRepository {
  final FirebaseFirestore _firestore;

  CountriesRepository(this._firestore);

  CollectionReference get _collection => _firestore.collection('countries');

  Stream<List<CountryModel>> streamCountries() {
    return _collection.snapshots().map((snapshot) {
      return snapshot.docs.map((doc) => CountryModel.fromMap(doc.data() as Map<String, dynamic>, id: doc.id)).toList();
    });
  }

  Future<void> addCountry(CountryModel country) async {
    final docRef = _collection.doc();
    await docRef.set(country.toMap());
  }

  Future<void> updateCountry(CountryModel country) async {
    await _collection.doc(country.id).update(country.toMap());
  }

  Future<void> deleteCountry(String countryId) async {
    await _collection.doc(countryId).delete();
  }
}
