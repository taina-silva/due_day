import 'package:equatable/equatable.dart';

class TransactionFormState extends Equatable {
  /// The account of the last manual save on this device, if any.
  final String? lastUsedAccountId;

  /// The category suggested for the typed description, if any.
  final String? suggestedCategoryId;

  /// Counts the suggestions found, so two equal suggestions in a row still
  /// reach a listener.
  final int suggestionRevision;

  const TransactionFormState({
    this.lastUsedAccountId,
    this.suggestedCategoryId,
    this.suggestionRevision = 0,
  });

  TransactionFormState copyWith({
    String? lastUsedAccountId,
    String? suggestedCategoryId,
    int? suggestionRevision,
  }) {
    return TransactionFormState(
      lastUsedAccountId: lastUsedAccountId ?? this.lastUsedAccountId,
      suggestedCategoryId: suggestedCategoryId ?? this.suggestedCategoryId,
      suggestionRevision: suggestionRevision ?? this.suggestionRevision,
    );
  }

  @override
  List<Object?> get props => [
    lastUsedAccountId,
    suggestedCategoryId,
    suggestionRevision,
  ];
}
