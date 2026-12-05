import 'package:due_day/features/categories/domain/entities/category_entity.dart';
import 'package:due_day/features/categories/domain/entities/category_kind.dart';
import 'package:due_day/features/categories/domain/entities/system_categories.dart';
import 'package:due_day/features/transactions/domain/entities/transaction_entity.dart';

/// Builders shared by the dashboard and history domain tests.
CategoryEntity testCategory(String id, CategoryKind kind) => CategoryEntity(
  id: id,
  userId: 'user-1',
  name: id,
  color: '#000000',
  icon: '0xf624',
  createdAt: DateTime(2026),
  kind: kind,
);

final testFood = testCategory('cat-food', CategoryKind.spending);
final testBills = testCategory('cat-bills', CategoryKind.spending);
final testSalary = testCategory('cat-salary', CategoryKind.spending);
final testInvestment = testCategory(
  SystemCategories.investmentId,
  CategoryKind.investment,
);
final testIgnored = testCategory(
  SystemCategories.ignoredId,
  CategoryKind.ignored,
);
final testCategories = [
  testFood,
  testBills,
  testSalary,
  testInvestment,
  testIgnored,
];

var _seq = 0;

TransactionEntity testTx({
  required TransactionType type,
  required double amount,
  String? categoryId,
  bool paid = true,
  DateTime? paidDate,
  DateTime? dueDate,
  DateTime? createdAt,
  bool isRecurring = false,
  TransactionFrequency frequency = TransactionFrequency.none,
  String? parentRecurringId,
  String? notes,
  String? description,
  String? accountFrom,
  String? accountTo,
  String? id,
}) {
  _seq++;
  return TransactionEntity(
    id: id ?? 'tx-$_seq',
    userId: 'user-1',
    type: type,
    amount: amount,
    paid: paid,
    isRecurring: isRecurring,
    frequency: frequency,
    parentRecurringId: parentRecurringId,
    category: categoryId,
    paidDate: paidDate,
    dueDate: dueDate,
    notes: notes,
    description: description,
    accountFrom: accountFrom,
    accountTo: accountTo,
    createdAt: createdAt ?? DateTime(2026, 10, 4),
  );
}
