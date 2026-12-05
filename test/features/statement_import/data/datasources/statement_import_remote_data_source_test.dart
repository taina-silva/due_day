// ignore_for_file: subtype_of_sealed_class

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:due_day/core/errors/exceptions.dart';
import 'package:due_day/features/categories/data/models/category_rule_model.dart';
import 'package:due_day/features/statement_import/data/datasources/statement_import_remote_data_source.dart';
import 'package:due_day/features/transactions/data/models/transaction_model.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockFirebaseAuth extends Mock implements FirebaseAuth {}

class MockFirebaseFirestore extends Mock implements FirebaseFirestore {}

class MockUser extends Mock implements User {}

class MockCollectionReference extends Mock
    implements CollectionReference<Map<String, dynamic>> {}

class MockDocumentReference extends Mock
    implements DocumentReference<Map<String, dynamic>> {}

class MockWriteBatch extends Mock implements WriteBatch {}

/// A write recorded on a fake batch.
class _Write {
  final String op;
  final String path;
  final Map<String, dynamic>? data;

  _Write(this.op, this.path, this.data);
}

void main() {
  late MockFirebaseAuth auth;
  late MockFirebaseFirestore firestore;
  late List<List<_Write>> batches;
  late StatementImportRemoteDataSourceImpl dataSource;

  setUpAll(() {
    registerFallbackValue(MockDocumentReference());
    registerFallbackValue(<String, dynamic>{});
    registerFallbackValue(SetOptions(merge: true));
  });

  MockCollectionReference collection(String name) {
    final collection = MockCollectionReference();
    when(() => collection.doc(any())).thenAnswer((invocation) {
      final doc = MockDocumentReference();
      final id = invocation.positionalArguments.first as String;
      when(() => doc.path).thenReturn('users/user-1/$name/$id');
      return doc;
    });
    return collection;
  }

  setUp(() {
    auth = MockFirebaseAuth();
    firestore = MockFirebaseFirestore();
    batches = [];

    final user = MockUser();
    when(() => auth.currentUser).thenReturn(user);
    when(() => user.uid).thenReturn('user-1');

    final users = MockCollectionReference();
    final userDoc = MockDocumentReference();
    when(() => firestore.collection('users')).thenReturn(users);
    when(() => users.doc('user-1')).thenReturn(userDoc);
    for (final name in ['transactions', 'categories', 'categoryRules']) {
      // Built first: `when` can't be nested inside another stub's arguments.
      final stubbed = collection(name);
      when(() => userDoc.collection(name)).thenReturn(stubbed);
    }

    when(() => firestore.batch()).thenAnswer((_) {
      final writes = <_Write>[];
      batches.add(writes);
      final batch = MockWriteBatch();
      void recordSet(Invocation invocation) {
        final ref = invocation.positionalArguments[0] as DocumentReference;
        writes.add(
          _Write(
            'set',
            ref.path,
            invocation.positionalArguments[1] as Map<String, dynamic>,
          ),
        );
      }

      // `set` has an optional third argument (merge), so both call shapes
      // are stubbed.
      when(
        () => batch.set<Map<String, dynamic>>(any(), any()),
      ).thenAnswer(recordSet);
      when(
        () => batch.set<Map<String, dynamic>>(any(), any(), any()),
      ).thenAnswer(recordSet);
      when(() => batch.update(any(), any())).thenAnswer((invocation) {
        final ref = invocation.positionalArguments[0] as DocumentReference;
        writes.add(
          _Write(
            'update',
            ref.path,
            invocation.positionalArguments[1] as Map<String, dynamic>,
          ),
        );
      });
      when(() => batch.commit()).thenAnswer((_) async {});
      return batch;
    });

    dataSource = StatementImportRemoteDataSourceImpl(
      firestore: firestore,
      firebaseAuth: auth,
    );
  });

  TransactionModel transaction(String id, {String? category}) =>
      TransactionModel(
        id: id,
        userId: 'user-1',
        type: 'expense',
        amount: 10,
        paid: true,
        isRecurring: false,
        category: category,
        createdAt: DateTime(2026, 9, 1),
      );

  CategoryRuleModel rule(String key, String categoryId) => CategoryRuleModel(
    key: key,
    categoryId: categoryId,
    updatedAt: DateTime(2026, 9, 1),
  );

  List<_Write> allWrites() => batches.expand((b) => b).toList();

  test('IMP-010: 28 new items and 2 matches go in one batch, with rules and '
      'no account write', () async {
    await dataSource.confirmImport(
      toCreate: List.generate(28, (i) => transaction('new-$i')),
      toMarkPaid: [
        (transaction: transaction('m-1'), previousCategoryId: null),
        (transaction: transaction('m-2'), previousCategoryId: null),
      ],
      rules: [rule('expense:uber', 'transport')],
    );

    expect(batches, hasLength(1));
    final writes = allWrites();
    expect(
      writes.where((w) => w.op == 'set' && w.path.contains('/transactions/')),
      hasLength(28),
    );
    expect(
      writes.where(
        (w) => w.op == 'update' && w.path.contains('/transactions/'),
      ),
      hasLength(2),
    );
    expect(
      writes.where((w) => w.path == 'users/user-1/categoryRules/expense_uber'),
      hasLength(1),
    );
    expect(writes.where((w) => w.path.contains('/accounts/')), isEmpty);
  });

  test('IMP-012: a rule is written under a slash-free document id', () async {
    await dataSource.confirmImport(
      toCreate: const [],
      toMarkPaid: const [],
      rules: [rule('income:joao da silva', 'salary')],
    );

    final written = allWrites().single;
    expect(written.path, 'users/user-1/categoryRules/income_joao_da_silva');
    expect(written.data?['key'], 'income:joao da silva');
    expect(written.data?['categoryId'], 'salary');
  });

  test('chunks the writes at 450 per batch', () async {
    await dataSource.confirmImport(
      toCreate: List.generate(1000, (i) => transaction('new-$i')),
      toMarkPaid: const [],
      rules: const [],
    );

    expect(batches.map((b) => b.length), [450, 450, 100]);
  });

  test('category counters follow created and re-categorized items', () async {
    await dataSource.confirmImport(
      toCreate: [
        transaction('a', category: 'food'),
        transaction('b', category: 'food'),
      ],
      toMarkPaid: [
        (
          transaction: transaction('m', category: 'leisure'),
          previousCategoryId: 'bills',
        ),
        // Unchanged category: no counter movement.
        (
          transaction: transaction('n', category: 'bills'),
          previousCategoryId: 'bills',
        ),
      ],
      rules: const [],
    );

    final counters = {
      for (final w in allWrites().where((w) => w.path.contains('/categories/')))
        w.path.split('/').last: w.data!['transactionCount'],
    };
    expect(counters.keys, unorderedEquals(['food', 'leisure', 'bills']));
  });

  test('throws ServerException when not signed in', () async {
    when(() => auth.currentUser).thenReturn(null);

    expect(
      () => dataSource.confirmImport(
        toCreate: const [],
        toMarkPaid: const [],
        rules: const [],
      ),
      throwsA(isA<ServerException>()),
    );
  });

  test('maps FirebaseException to ServerException', () async {
    when(
      () => firestore.batch(),
    ).thenThrow(FirebaseException(plugin: 'firestore', code: 'unavailable'));

    expect(
      () => dataSource.confirmImport(
        toCreate: [transaction('a')],
        toMarkPaid: const [],
        rules: const [],
      ),
      throwsA(isA<ServerException>()),
    );
  });
}
