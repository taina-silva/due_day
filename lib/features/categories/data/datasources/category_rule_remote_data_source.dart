import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:due_day/core/errors/exceptions.dart';
import 'package:due_day/features/categories/data/models/category_rule_model.dart';
import 'package:firebase_auth/firebase_auth.dart';

abstract class CategoryRuleRemoteDataSource {
  /// All of the signed-in user's rules at `/users/{uid}/categoryRules`.
  Future<List<CategoryRuleModel>> getRules();
}

class CategoryRuleRemoteDataSourceImpl implements CategoryRuleRemoteDataSource {
  final FirebaseFirestore firestore;
  final FirebaseAuth firebaseAuth;

  CategoryRuleRemoteDataSourceImpl({
    required this.firestore,
    required this.firebaseAuth,
  });

  @override
  Future<List<CategoryRuleModel>> getRules() async {
    try {
      final user = firebaseAuth.currentUser;
      if (user == null) {
        throw const ServerException(
          'User not authenticated.',
          'unauthenticated',
        );
      }
      final snapshot = await firestore
          .collection('users')
          .doc(user.uid)
          .collection('categoryRules')
          .get();
      return snapshot.docs
          .map((doc) => CategoryRuleModel.fromJson(doc.data()))
          .toList();
    } on ServerException {
      rethrow;
    } on FirebaseException catch (e) {
      throw ServerException(e.message ?? 'Failed to fetch rules.', e.code);
    } catch (e) {
      throw ServerException('Failed to fetch rules: $e');
    }
  }
}
