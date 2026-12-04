import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/company_info_model.dart';

final companyInfoStreamProvider = StreamProvider<CompanyInfoModel>((ref) {
  return FirebaseFirestore.instance
      .collection('settings')
      .doc('company_info')
      .snapshots()
      .map((doc) => CompanyInfoModel.fromFirestore(doc));
});

final companyInfoRepositoryProvider = Provider((ref) => CompanyInfoRepository());

class CompanyInfoRepository {
  final _firestore = FirebaseFirestore.instance;

  Future<CompanyInfoModel> getCompanyInfo() async {
    final doc = await _firestore.collection('settings').doc('company_info').get();
    return CompanyInfoModel.fromFirestore(doc);
  }

  Future<void> saveCompanyInfo(CompanyInfoModel info) async {
    await _firestore
        .collection('settings')
        .doc('company_info')
        .set(info.toMap(), SetOptions(merge: true));
  }
}
