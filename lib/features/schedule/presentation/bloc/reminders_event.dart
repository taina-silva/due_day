import 'package:due_day/features/accounts/domain/entities/account_entity.dart';
import 'package:due_day/features/categories/domain/entities/category_entity.dart';
import 'package:due_day/features/transactions/domain/entities/transaction_entity.dart';
import 'package:equatable/equatable.dart';

sealed class RemindersEvent extends Equatable {
  const RemindersEvent();

  @override
  List<Object?> get props => [];
}

/// A user signed in: start following their data (SCH-006).
class RemindersStarted extends RemindersEvent {
  final String userId;

  const RemindersStarted(this.userId);

  @override
  List<Object?> get props => [userId];
}

/// The user signed out: stop following and cancel every reminder (SCH-006).
class RemindersStopped extends RemindersEvent {
  const RemindersStopped();
}

/// A stream emitted new data. A null list means the read failed; the last
/// known data is kept.
class RemindersTransactionsChanged extends RemindersEvent {
  final List<TransactionEntity>? transactions;

  const RemindersTransactionsChanged(this.transactions);

  @override
  List<Object?> get props => [transactions];
}

class RemindersAccountsChanged extends RemindersEvent {
  final List<AccountEntity>? accounts;

  const RemindersAccountsChanged(this.accounts);

  @override
  List<Object?> get props => [accounts];
}

class RemindersCategoriesChanged extends RemindersEvent {
  final List<CategoryEntity>? categories;

  const RemindersCategoriesChanged(this.categories);

  @override
  List<Object?> get props => [categories];
}

/// The app language or the push alerts switch changed.
class RemindersSettingsChanged extends RemindersEvent {
  const RemindersSettingsChanged();
}
