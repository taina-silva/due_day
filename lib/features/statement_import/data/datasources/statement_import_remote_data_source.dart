import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:due_day/core/errors/exceptions.dart';
import 'package:due_day/features/categories/data/models/category_rule_model.dart';
import 'package:due_day/features/transactions/data/models/transaction_model.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// A scheduled transaction paid by an import line, with the category it had
/// before (for the category counters).
typedef MatchedTransactionWrite = ({
  TransactionModel transaction,
  String? previousCategoryId,
});

abstract class StatementImportRemoteDataSource {
  /// Writes the whole import (IMP-010): creates, matched updates, learned
  /// rules, and category counters, in batches of at most
  /// [maxWritesPerBatch] writes. Never touches accounts.
  Future<void> confirmImport({
    required List<TransactionModel> toCreate,
    required List<MatchedTransactionWrite> toMarkPaid,
    required List<CategoryRuleModel> rules,
  });
}

class StatementImportRemoteDataSourceImpl
    implements StatementImportRemoteDataSource {
  /// Firestore allows 500 writes per batch; stay below it.
  static const int maxWritesPerBatch = 450;

  final FirebaseFirestore firestore;
  final FirebaseAuth firebaseAuth;

  StatementImportRemoteDataSourceImpl({
    required this.firestore,
    required this.firebaseAuth,
  });

  @override
  Future<void> confirmImport({
    required List<TransactionModel> toCreate,
    required List<MatchedTransactionWrite> toMarkPaid,
    required List<CategoryRuleModel> rules,
  }) async {
    try {
      final user = firebaseAuth.currentUser;
      if (user == null) {
        throw const ServerException(
          'User not authenticated.',
          'unauthenticated',
        );
      }
      final userDoc = firestore.collection('users').doc(user.uid);
      final transactions = userDoc.collection('transactions');
      final categories = userDoc.collection('categories');
      final categoryRules = userDoc.collection('categoryRules');

      final writes = <void Function(WriteBatch batch)>[];
      final counterDeltas = <String, int>{};
      void count(String? categoryId, int delta) {
        if (categoryId == null || categoryId.isEmpty) return;
        counterDeltas[categoryId] = (counterDeltas[categoryId] ?? 0) + delta;
      }

      for (final transaction in toCreate) {
        writes.add(
          (batch) =>
              batch.set(transactions.doc(transaction.id), transaction.toJson()),
        );
        count(transaction.category, 1);
      }
      for (final match in toMarkPaid) {
        final transaction = match.transaction;
        writes.add(
          (batch) => batch.update(
            transactions.doc(transaction.id),
            transaction.toJson(),
          ),
        );
        if (match.previousCategoryId != transaction.category) {
          count(match.previousCategoryId, -1);
          count(transaction.category, 1);
        }
      }
      for (final rule in rules) {
        writes.add(
          (batch) => batch.set(
            categoryRules.doc(CategoryRuleModel.docIdFor(rule.key)),
            rule.toJson(),
          ),
        );
      }
      for (final entry in counterDeltas.entries) {
        if (entry.value == 0) continue;
        // merge: a missing category doc (e.g. *Ignored* not seeded yet) must
        // not fail an import.
        writes.add(
          (batch) => batch.set(categories.doc(entry.key), {
            'transactionCount': FieldValue.increment(entry.value),
          }, SetOptions(merge: true)),
        );
      }

      for (var i = 0; i < writes.length; i += maxWritesPerBatch) {
        final end = (i + maxWritesPerBatch).clamp(0, writes.length);
        final batch = firestore.batch();
        for (final write in writes.sublist(i, end)) {
          write(batch);
        }
        await batch.commit();
      }
    } on ServerException {
      rethrow;
    } on FirebaseException catch (e) {
      throw ServerException(
        e.message ?? 'Failed to import transactions.',
        e.code,
      );
    } catch (e) {
      throw ServerException('Failed to import transactions: $e');
    }
  }
}
