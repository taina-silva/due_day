import 'package:bloc_test/bloc_test.dart';
import 'package:due_day/core/errors/failures.dart';
import 'package:due_day/features/dashboard/presentation/bloc/category_detail_bloc.dart';
import 'package:due_day/features/dashboard/presentation/bloc/category_detail_event.dart';
import 'package:due_day/features/dashboard/presentation/bloc/category_detail_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/dashboard_test_helpers.dart';

void main() {
  late MockGetCategoryDetail mockGetCategoryDetail;
  late MockGetTransactions mockGetTransactions;
  late MockGetCategories mockGetCategories;

  final tNow = DateTime(2026, 7, 20);
  final tJuly = DateTime(2026, 7);

  setUpAll(() => registerFallbackValue(DateTime(2000)));

  setUp(() {
    mockGetCategoryDetail = MockGetCategoryDetail();
    mockGetTransactions = MockGetTransactions();
    mockGetCategories = MockGetCategories();
    when(
      () => mockGetTransactions(),
    ).thenAnswer((_) => Stream.value(Right([tExpenseTx])));
    when(
      () => mockGetCategories(),
    ).thenAnswer((_) => Stream.value(Right([tCategory1])));
    when(
      () => mockGetCategoryDetail(
        month: any(named: 'month'),
        today: any(named: 'today'),
        categoryId: any(named: 'categoryId'),
        transactions: any(named: 'transactions'),
        categories: any(named: 'categories'),
      ),
    ).thenReturn(tCategoryDetail);
  });

  CategoryDetailBloc build() => CategoryDetailBloc(
    getCategoryDetail: mockGetCategoryDetail,
    getTransactions: mockGetTransactions,
    getCategories: mockGetCategories,
    now: () => tNow,
  );

  blocTest<CategoryDetailBloc, CategoryDetailState>(
    'DSH-014: emits [Loading, Loaded] for the requested group and month',
    build: build,
    act: (bloc) => bloc.add(
      CategoryDetailLoadRequested(month: tJuly, categoryId: 'cat-1'),
    ),
    expect: () => [
      CategoryDetailLoading(),
      CategoryDetailLoaded(tCategoryDetail),
    ],
    verify: (_) {
      verify(
        () => mockGetCategoryDetail(
          month: tJuly,
          today: tNow,
          categoryId: 'cat-1',
          transactions: [tExpenseTx],
          categories: [tCategory1],
        ),
      ).called(1);
    },
  );

  blocTest<CategoryDetailBloc, CategoryDetailState>(
    'DSH-014: the Uncategorized group is requested with a null id',
    build: build,
    act: (bloc) =>
        bloc.add(CategoryDetailLoadRequested(month: tJuly, categoryId: null)),
    verify: (_) {
      verify(
        () => mockGetCategoryDetail(
          month: tJuly,
          today: tNow,
          categoryId: null,
          transactions: any(named: 'transactions'),
          categories: any(named: 'categories'),
        ),
      ).called(1);
    },
  );

  blocTest<CategoryDetailBloc, CategoryDetailState>(
    'emits [Loading, Error] when the transactions stream fails',
    build: () {
      when(() => mockGetTransactions()).thenAnswer(
        (_) => Stream.value(const Left(ServerFailure('Transactions error'))),
      );
      return build();
    },
    act: (bloc) => bloc.add(
      CategoryDetailLoadRequested(month: tJuly, categoryId: 'cat-1'),
    ),
    expect: () => [
      CategoryDetailLoading(),
      const CategoryDetailError(ServerFailure('Transactions error')),
    ],
  );
}
