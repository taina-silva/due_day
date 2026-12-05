import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:due_day/core/errors/exceptions.dart';
import 'package:due_day/features/transactions/data/models/transaction_model.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:rxdart/rxdart.dart';

abstract class TransactionRemoteDataSource {
  Future<TransactionModel> addTransaction(TransactionModel transaction);
  Future<TransactionModel> updateTransaction(TransactionModel transaction);
  Future<void> deleteTransaction(String transactionId);
  Future<TransactionModel> getTransaction(String transactionId);
  Stream<List<TransactionModel>> getTransactions({
    DateTime? startDate,
    DateTime? endDate,
    String? categoryId,
    String? type,
    String? frequency,
  });
  Future<List<TransactionModel>> addTransactionsBatch(
    List<TransactionModel> transactions,
  );
  Future<Set<String>> findExistingExternalIds(Set<String> externalIds);
  Future<List<TransactionModel>> getUnpaidExpenses();
}

class TransactionRemoteDataSourceImpl implements TransactionRemoteDataSource {
  final FirebaseFirestore firestore;
  final FirebaseAuth firebaseAuth;

  TransactionRemoteDataSourceImpl({
    required this.firestore,
    required this.firebaseAuth,
  });

  String get _userId {
    final user = firebaseAuth.currentUser;
    if (user == null) {
      throw const ServerException('User not authenticated.', 'unauthenticated');
    }
    return user.uid;
  }

  CollectionReference<Map<String, dynamic>> get _collection =>
      firestore.collection('users').doc(_userId).collection('transactions');

  CollectionReference<Map<String, dynamic>> get _categoriesCollection =>
      firestore.collection('users').doc(_userId).collection('categories');

  @override
  Future<TransactionModel> addTransaction(TransactionModel transaction) async {
    try {
      final docRef = _collection.doc(transaction.id);
      final batch = firestore.batch();

      batch.set(docRef, transaction.toJson());

      if (transaction.category != null && transaction.category!.isNotEmpty) {
        final categoryRef = _categoriesCollection.doc(transaction.category);
        batch.update(categoryRef, {
          'transactionCount': FieldValue.increment(1),
        });
      }

      await batch.commit();
      return transaction;
    } on ServerException {
      rethrow;
    } on FirebaseException catch (e) {
      throw ServerException(e.message ?? 'Failed to add transaction.', e.code);
    } catch (e) {
      throw ServerException('Failed to add transaction: $e');
    }
  }

  @override
  Future<TransactionModel> updateTransaction(
    TransactionModel transaction,
  ) async {
    try {
      final oldTransaction = await getTransaction(transaction.id);
      final docRef = _collection.doc(transaction.id);
      final batch = firestore.batch();

      batch.update(docRef, transaction.toJson());

      // Update category counts if the category changed
      if (oldTransaction.category != transaction.category) {
        if (oldTransaction.category != null &&
            oldTransaction.category!.isNotEmpty) {
          final oldCategoryRef = _categoriesCollection.doc(
            oldTransaction.category,
          );
          batch.update(oldCategoryRef, {
            'transactionCount': FieldValue.increment(-1),
          });
        }
        if (transaction.category != null && transaction.category!.isNotEmpty) {
          final newCategoryRef = _categoriesCollection.doc(
            transaction.category,
          );
          batch.update(newCategoryRef, {
            'transactionCount': FieldValue.increment(1),
          });
        }
      }

      await batch.commit();
      return transaction;
    } on ServerException {
      rethrow;
    } on FirebaseException catch (e) {
      throw ServerException(
        e.message ?? 'Failed to update transaction.',
        e.code,
      );
    } catch (e) {
      throw ServerException('Failed to update transaction: $e');
    }
  }

  @override
  Future<void> deleteTransaction(String transactionId) async {
    try {
      final oldTransaction = await getTransaction(transactionId);
      final docRef = _collection.doc(transactionId);
      final batch = firestore.batch();

      batch.delete(docRef);

      if (oldTransaction.category != null &&
          oldTransaction.category!.isNotEmpty) {
        final categoryRef = _categoriesCollection.doc(oldTransaction.category);
        batch.update(categoryRef, {
          'transactionCount': FieldValue.increment(-1),
        });
      }

      await batch.commit();
    } on ServerException {
      rethrow;
    } on FirebaseException catch (e) {
      throw ServerException(
        e.message ?? 'Failed to delete transaction.',
        e.code,
      );
    } catch (e) {
      throw ServerException('Failed to delete transaction: $e');
    }
  }

  @override
  Future<TransactionModel> getTransaction(String transactionId) async {
    try {
      final doc = await _collection.doc(transactionId).get();
      if (!doc.exists) {
        throw const ServerException('Transaction not found.', 'not-found');
      }
      return TransactionModel.fromJson(doc.data()!);
    } on ServerException {
      rethrow;
    } on FirebaseException catch (e) {
      throw ServerException(
        e.message ?? 'Failed to fetch transaction.',
        e.code,
      );
    } catch (e) {
      throw ServerException('Failed to fetch transaction: $e');
    }
  }

  @override
  Stream<List<TransactionModel>> getTransactions({
    DateTime? startDate,
    DateTime? endDate,
    String? categoryId,
    String? type,
    String? frequency,
  }) {
    // Switches the underlying Firestore listener to the signed-in user's
    // own collection whenever the auth session changes, so a listener from
    // a previous account never lingers (and never trips permission-denied)
    // after logout/login.
    return firebaseAuth
        .authStateChanges()
        .switchMap((user) {
          if (user == null) {
            return Stream<List<TransactionModel>>.value(const []);
          }

          Query<Map<String, dynamic>> query = firestore
              .collection('users')
              .doc(user.uid)
              .collection('transactions');

          if (startDate != null) {
            query = query.where(
              'createdAt',
              isGreaterThanOrEqualTo: startDate.toIso8601String(),
            );
          }
          if (endDate != null) {
            query = query.where(
              'createdAt',
              isLessThanOrEqualTo: endDate.toIso8601String(),
            );
          }
          if (categoryId != null) {
            query = query.where('category', isEqualTo: categoryId);
          }
          if (type != null) {
            query = query.where('type', isEqualTo: type);
          }
          if (frequency != null) {
            query = query.where('frequency', isEqualTo: frequency);
          }

          return query.snapshots().map((snapshot) {
            return snapshot.docs
                .map((doc) => TransactionModel.fromJson(doc.data()))
                .toList();
          });
        })
        .handleError((Object e) {
          if (e is FirebaseException) {
            throw ServerException(
              e.message ?? 'Failed to fetch transactions.',
              e.code,
            );
          }
          throw ServerException('Failed to fetch transactions: $e');
        });
  }

  @override
  Future<List<TransactionModel>> addTransactionsBatch(
    List<TransactionModel> transactions,
  ) async {
    try {
      const chunkSize =
          450; // headroom under Firestore's 500-writes-per-batch cap
      final categoryDeltas = <String, int>{};

      for (var i = 0; i < transactions.length; i += chunkSize) {
        final end = (i + chunkSize < transactions.length)
            ? i + chunkSize
            : transactions.length;
        final chunk = transactions.sublist(i, end);
        final batch = firestore.batch();

        for (final transaction in chunk) {
          batch.set(_collection.doc(transaction.id), transaction.toJson());
          if (transaction.category != null &&
              transaction.category!.isNotEmpty) {
            categoryDeltas[transaction.category!] =
                (categoryDeltas[transaction.category!] ?? 0) + 1;
          }
        }

        await batch.commit();
      }

      if (categoryDeltas.isNotEmpty) {
        final counterBatch = firestore.batch();
        for (final entry in categoryDeltas.entries) {
          // merge: a missing category doc (e.g. *Ignored* not seeded yet)
          // must not fail an import whose transactions are already written.
          counterBatch.set(_categoriesCollection.doc(entry.key), {
            'transactionCount': FieldValue.increment(entry.value),
          }, SetOptions(merge: true));
        }
        await counterBatch.commit();
      }

      return transactions;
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

  @override
  Future<Set<String>> findExistingExternalIds(Set<String> externalIds) async {
    try {
      final existing = <String>{};
      final idList = externalIds.toList();
      const chunkSize = 30; // Firestore's whereIn limit

      for (var i = 0; i < idList.length; i += chunkSize) {
        final end = (i + chunkSize < idList.length)
            ? i + chunkSize
            : idList.length;
        final chunk = idList.sublist(i, end);
        final snapshot = await _collection
            .where('externalId', whereIn: chunk)
            .get();
        existing.addAll(
          snapshot.docs.map((doc) => doc.data()['externalId'] as String),
        );
      }

      return existing;
    } on ServerException {
      rethrow;
    } on FirebaseException catch (e) {
      throw ServerException(
        e.message ?? 'Failed to check for duplicate transactions.',
        e.code,
      );
    } catch (e) {
      throw ServerException('Failed to check for duplicate transactions: $e');
    }
  }

  @override
  Future<List<TransactionModel>> getUnpaidExpenses() async {
    try {
      // Two equality filters: served by the automatic single-field indexes.
      final snapshot = await _collection
          .where('type', isEqualTo: 'expense')
          .where('paid', isEqualTo: false)
          .get();
      return snapshot.docs
          .map((doc) => TransactionModel.fromJson(doc.data()))
          .toList();
    } on ServerException {
      rethrow;
    } on FirebaseException catch (e) {
      throw ServerException(
        e.message ?? 'Failed to fetch unpaid expenses.',
        e.code,
      );
    } catch (e) {
      throw ServerException('Failed to fetch unpaid expenses: $e');
    }
  }
}
