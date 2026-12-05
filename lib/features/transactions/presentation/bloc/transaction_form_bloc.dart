import 'package:due_day/features/categories/domain/usecases/suggest_category.dart';
import 'package:due_day/features/transactions/domain/repositories/last_used_account_settings.dart';
import 'package:due_day/features/transactions/presentation/bloc/transaction_form_event.dart';
import 'package:due_day/features/transactions/presentation/bloc/transaction_form_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rxdart/rxdart.dart';

/// Helpers of the manual entry form: the category suggested from the
/// description (TRX-009) and the last used account (TRX-012). Saving the
/// transaction itself stays with `TransactionActionBloc`.
class TransactionFormBloc
    extends Bloc<TransactionFormEvent, TransactionFormState> {
  final SuggestCategory suggestCategory;
  final LastUsedAccountSettings lastUsedAccountSettings;

  TransactionFormBloc({
    required this.suggestCategory,
    required this.lastUsedAccountSettings,
  }) : super(const TransactionFormState()) {
    on<TransactionFormStarted>(_onStarted);
    // A newer description replaces a slower, older lookup.
    on<TransactionFormDescriptionCommitted>(
      _onDescriptionCommitted,
      transformer: (events, mapper) => events.switchMap(mapper),
    );
    on<TransactionFormAccountRemembered>(_onAccountRemembered);
  }

  Future<void> _onStarted(
    TransactionFormStarted event,
    Emitter<TransactionFormState> emit,
  ) async {
    final accountId = await lastUsedAccountSettings.get();
    if (accountId == null) return;
    emit(state.copyWith(lastUsedAccountId: accountId));
  }

  Future<void> _onDescriptionCommitted(
    TransactionFormDescriptionCommitted event,
    Emitter<TransactionFormState> emit,
  ) async {
    final categoryId = await suggestCategory(
      description: event.description,
      type: event.type,
    );
    // A description without a rule is reported too (a null suggestion), so
    // the form can take back what an earlier description filled in.
    emit(
      TransactionFormState(
        lastUsedAccountId: state.lastUsedAccountId,
        suggestedCategoryId: categoryId,
        suggestionRevision: state.suggestionRevision + 1,
      ),
    );
  }

  Future<void> _onAccountRemembered(
    TransactionFormAccountRemembered event,
    Emitter<TransactionFormState> emit,
  ) async {
    await lastUsedAccountSettings.set(event.accountId);
    emit(state.copyWith(lastUsedAccountId: event.accountId));
  }
}
