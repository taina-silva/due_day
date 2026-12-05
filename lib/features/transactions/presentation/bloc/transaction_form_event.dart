import 'package:due_day/features/transactions/domain/entities/transaction_entity.dart';
import 'package:equatable/equatable.dart';

abstract class TransactionFormEvent extends Equatable {
  const TransactionFormEvent();

  @override
  List<Object?> get props => [];
}

/// The form opened: look up the last used account (TRX-012).
class TransactionFormStarted extends TransactionFormEvent {
  const TransactionFormStarted();
}

/// The user finished typing the description: look up a category for it
/// (TRX-009).
class TransactionFormDescriptionCommitted extends TransactionFormEvent {
  final String description;
  final TransactionType type;

  const TransactionFormDescriptionCommitted({
    required this.description,
    required this.type,
  });

  @override
  List<Object?> get props => [description, type];
}

/// A manual save succeeded: remember its account for the next form
/// (TRX-012).
class TransactionFormAccountRemembered extends TransactionFormEvent {
  final String accountId;

  const TransactionFormAccountRemembered(this.accountId);

  @override
  List<Object?> get props => [accountId];
}
