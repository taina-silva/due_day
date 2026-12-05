import 'package:due_day/core/errors/failures.dart';
import 'package:due_day/features/categories/domain/entities/category_entity.dart';
import 'package:due_day/features/categories/domain/entities/category_rule_entity.dart';
import 'package:due_day/features/categories/domain/entities/system_categories.dart';
import 'package:due_day/features/categories/domain/repositories/category_repository.dart';
import 'package:due_day/features/categories/domain/repositories/category_rule_repository.dart';
import 'package:due_day/features/categories/domain/usecases/suggest_category.dart';
import 'package:due_day/features/transactions/domain/entities/transaction_entity.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';

class MockRuleRepository extends Mock implements CategoryRuleRepository {}

class MockCategoryRepository extends Mock implements CategoryRepository {}

void main() {
  late MockRuleRepository rules;
  late MockCategoryRepository categories;
  late SuggestCategory suggest;

  CategoryEntity category(String id) => CategoryEntity(
    id: id,
    userId: 'user-1',
    name: id,
    icon: 'icon',
    color: '#000000',
    createdAt: DateTime(2026, 1, 1),
  );

  CategoryRuleEntity rule(String key, String categoryId) => CategoryRuleEntity(
    key: key,
    categoryId: categoryId,
    updatedAt: DateTime(2026, 1, 1),
  );

  void stub({
    List<CategoryRuleEntity> ruleList = const [],
    List<CategoryEntity> categoryList = const [],
  }) {
    when(() => rules.getRules()).thenAnswer((_) async => Right(ruleList));
    when(
      () => categories.getCategories(),
    ).thenAnswer((_) => Stream.value(Right(categoryList)));
  }

  setUp(() {
    rules = MockRuleRepository();
    categories = MockCategoryRepository();
    suggest = SuggestCategory(
      ruleRepository: rules,
      categoryRepository: categories,
    );
  });

  test('TRX-009: a known merchant gets its learned category', () async {
    stub(
      ruleList: [rule('expense:padaria sao joao', 'food')],
      categoryList: [category('food')],
    );

    final result = await suggest(
      description: 'Padaria São João',
      type: TransactionType.expense,
    );

    expect(result, 'food');
  });

  test('TRX-009: the rule direction must match the form type', () async {
    stub(
      ruleList: [rule('expense:padaria sao joao', 'food')],
      categoryList: [category('food')],
    );

    final result = await suggest(
      description: 'Padaria São João',
      type: TransactionType.income,
    );

    expect(result, isNull);
  });

  test('TRX-009: no rule means no suggestion', () async {
    stub(categoryList: [category('food')]);

    expect(
      await suggest(
        description: 'Something new',
        type: TransactionType.expense,
      ),
      isNull,
    );
  });

  test('TRX-009: a rule pointing to a deleted category is ignored', () async {
    stub(ruleList: [rule('expense:padaria', 'gone')]);

    expect(
      await suggest(description: 'Padaria', type: TransactionType.expense),
      isNull,
    );
  });

  test('TRX-009: a system category counts as existing', () async {
    stub(
      ruleList: [
        rule('expense:xp investimentos', SystemCategories.investmentId),
      ],
    );

    expect(
      await suggest(
        description: 'XP Investimentos',
        type: TransactionType.expense,
      ),
      SystemCategories.investmentId,
    );
  });

  test('TRX-009: a description with nothing to key on is ignored', () async {
    stub(
      ruleList: [rule('expense:', 'food')],
      categoryList: [category('food')],
    );

    expect(
      await suggest(description: '123 / 456', type: TransactionType.expense),
      isNull,
    );
    verifyNever(() => rules.getRules());
  });

  test('TRX-009: unreadable rules give no suggestion', () async {
    when(
      () => rules.getRules(),
    ).thenAnswer((_) async => const Left(ServerFailure('offline')));

    expect(
      await suggest(description: 'Padaria', type: TransactionType.expense),
      isNull,
    );
  });
}
