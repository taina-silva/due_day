import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:due_day/features/transactions/data/models/transaction_model.dart';
import 'package:due_day/features/transactions/domain/entities/transaction_entity.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Map<String, dynamic> json({Object? description}) => {
    'id': 'tx-1',
    'userId': 'user-1',
    'type': 'expense',
    'amount': 25.9,
    'paid': true,
    'isRecurring': false,
    'createdAt': Timestamp.fromDate(DateTime(2026, 10, 6)),
    'description': ?description,
  };

  test('TRX-013: description round-trips through json and the entity', () {
    final model = TransactionModel.fromJson(json(description: 'Bakery'));

    expect(model.description, 'Bakery');
    expect(model.toJson()['description'], 'Bakery');
    expect(model.toEntity().description, 'Bakery');
    expect(
      TransactionModel.fromEntity(model.toEntity()).toEntity(),
      model.toEntity(),
    );
  });

  test('TRX-013: a document without a description still loads', () {
    final model = TransactionModel.fromJson(json());

    expect(model.description, isNull);
    expect(model.toEntity().description, isNull);
    expect(model.toEntity().type, TransactionType.expense);
  });
}
