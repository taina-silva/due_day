import 'package:bloc_test/bloc_test.dart';
import 'package:due_day/features/categories/domain/usecases/suggest_category.dart';
import 'package:due_day/features/transactions/domain/entities/transaction_entity.dart';
import 'package:due_day/features/transactions/domain/repositories/last_used_account_settings.dart';
import 'package:due_day/features/transactions/presentation/bloc/transaction_form_bloc.dart';
import 'package:due_day/features/transactions/presentation/bloc/transaction_form_event.dart';
import 'package:due_day/features/transactions/presentation/bloc/transaction_form_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockSuggestCategory extends Mock implements SuggestCategory {}

class MockLastUsedAccountSettings extends Mock
    implements LastUsedAccountSettings {}

void main() {
  late MockSuggestCategory suggestCategory;
  late MockLastUsedAccountSettings settings;

  setUpAll(() {
    registerFallbackValue(TransactionType.expense);
    registerFallbackValue('');
  });

  setUp(() {
    suggestCategory = MockSuggestCategory();
    settings = MockLastUsedAccountSettings();
  });

  TransactionFormBloc build() => TransactionFormBloc(
    suggestCategory: suggestCategory,
    lastUsedAccountSettings: settings,
  );

  blocTest<TransactionFormBloc, TransactionFormState>(
    'TRX-012: starting loads the last used account',
    build: () {
      when(() => settings.get()).thenAnswer((_) async => 'acc-1');
      return build();
    },
    act: (bloc) => bloc.add(const TransactionFormStarted()),
    expect: () => [const TransactionFormState(lastUsedAccountId: 'acc-1')],
  );

  blocTest<TransactionFormBloc, TransactionFormState>(
    'TRX-012: no stored account leaves the state as it was',
    build: () {
      when(() => settings.get()).thenAnswer((_) async => null);
      return build();
    },
    act: (bloc) => bloc.add(const TransactionFormStarted()),
    expect: () => <TransactionFormState>[],
  );

  blocTest<TransactionFormBloc, TransactionFormState>(
    'TRX-009: a known description emits the suggested category',
    build: () {
      when(
        () => suggestCategory(
          description: 'Padaria São João',
          type: TransactionType.expense,
        ),
      ).thenAnswer((_) async => 'food');
      return build();
    },
    act: (bloc) => bloc.add(
      const TransactionFormDescriptionCommitted(
        description: 'Padaria São João',
        type: TransactionType.expense,
      ),
    ),
    expect: () => [
      const TransactionFormState(
        suggestedCategoryId: 'food',
        suggestionRevision: 1,
      ),
    ],
  );

  blocTest<TransactionFormBloc, TransactionFormState>(
    'TRX-009: the same suggestion twice still reaches listeners',
    build: () {
      when(
        () => suggestCategory(
          description: any(named: 'description'),
          type: any(named: 'type'),
        ),
      ).thenAnswer((_) async => 'food');
      return build();
    },
    act: (bloc) async {
      const event = TransactionFormDescriptionCommitted(
        description: 'Padaria',
        type: TransactionType.expense,
      );
      bloc.add(event);
      await Future<void>.delayed(Duration.zero);
      bloc.add(event);
    },
    expect: () => [
      const TransactionFormState(
        suggestedCategoryId: 'food',
        suggestionRevision: 1,
      ),
      const TransactionFormState(
        suggestedCategoryId: 'food',
        suggestionRevision: 2,
      ),
    ],
  );

  blocTest<TransactionFormBloc, TransactionFormState>(
    'TRX-009: no rule reports a null suggestion',
    build: () {
      when(
        () => suggestCategory(
          description: any(named: 'description'),
          type: any(named: 'type'),
        ),
      ).thenAnswer((_) async => null);
      return build();
    },
    act: (bloc) => bloc.add(
      const TransactionFormDescriptionCommitted(
        description: 'Something new',
        type: TransactionType.expense,
      ),
    ),
    expect: () => [const TransactionFormState(suggestionRevision: 1)],
  );

  blocTest<TransactionFormBloc, TransactionFormState>(
    'TRX-012: a saved account is remembered',
    build: () {
      when(() => settings.set(any())).thenAnswer((_) async {});
      return build();
    },
    act: (bloc) => bloc.add(const TransactionFormAccountRemembered('acc-2')),
    expect: () => [const TransactionFormState(lastUsedAccountId: 'acc-2')],
    verify: (_) => verify(() => settings.set('acc-2')).called(1),
  );
}
