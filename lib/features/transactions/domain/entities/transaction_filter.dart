import 'package:due_day/features/transactions/domain/entities/transaction_entity.dart';
import 'package:equatable/equatable.dart';

/// The History filters (TRX-006) and search (TRX-007).
class TransactionFilter extends Equatable {
  /// Any day of the month to show; null means "All months".
  final DateTime? month;
  final String? categoryId;

  /// Only transactions without a category (or with a deleted one).
  final bool uncategorizedOnly;

  /// Matches the account the money left from or arrived in.
  final String? accountId;

  /// Income or expense (TRX-001); null shows every type.
  final TransactionType? type;
  final String query;

  const TransactionFilter({
    this.month,
    this.categoryId,
    this.uncategorizedOnly = false,
    this.accountId,
    this.type,
    this.query = '',
  });

  /// The default view: [month] only, nothing else (TRX-005).
  factory TransactionFilter.forMonth(DateTime month) =>
      TransactionFilter(month: DateTime(month.year, month.month));

  /// Whether anything other than the month is set.
  bool get hasExtraFilters =>
      categoryId != null ||
      uncategorizedOnly ||
      accountId != null ||
      type != null ||
      query.trim().isNotEmpty;

  TransactionFilter copyWith({
    DateTime? month,
    bool clearMonth = false,
    String? categoryId,
    bool clearCategory = false,
    bool? uncategorizedOnly,
    String? accountId,
    bool clearAccount = false,
    TransactionType? type,
    bool clearType = false,
    String? query,
  }) {
    return TransactionFilter(
      month: clearMonth ? null : (month ?? this.month),
      categoryId: clearCategory ? null : (categoryId ?? this.categoryId),
      uncategorizedOnly: uncategorizedOnly ?? this.uncategorizedOnly,
      accountId: clearAccount ? null : (accountId ?? this.accountId),
      type: clearType ? null : (type ?? this.type),
      query: query ?? this.query,
    );
  }

  @override
  List<Object?> get props => [
    month,
    categoryId,
    uncategorizedOnly,
    accountId,
    type,
    query,
  ];
}
