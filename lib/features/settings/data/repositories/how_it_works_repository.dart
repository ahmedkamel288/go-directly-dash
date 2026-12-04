import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/how_it_works_model.dart';

final howItWorksStreamProvider = StreamProvider<HowItWorksModel?>((ref) {
  return FirebaseFirestore.instance
      .collection('settings')
      .doc('how_it_works')
      .snapshots()
      .map((doc) {
    if (doc.exists) {
      return HowItWorksModel.fromFirestore(doc);
    }
    return null;
  });
});

final howItWorksRepositoryProvider = Provider((ref) => HowItWorksRepository());

class HowItWorksRepository {
  final _firestore = FirebaseFirestore.instance;

  Future<void> saveHowItWorks(HowItWorksModel model) async {
    await _firestore.collection('settings').doc('how_it_works').set(model.toMap());
  }
}
