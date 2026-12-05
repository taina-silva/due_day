import 'package:due_day/features/statement_import/domain/entities/parsed_statement_transaction.dart';
import 'package:due_day/features/transactions/domain/entities/transaction_entity.dart';
import 'package:equatable/equatable.dart';

enum ImportReviewStatus { pendingNew, alreadyImported }

class ImportReviewItem extends Equatable {
  final ParsedStatementTransaction parsed;
  final ImportReviewStatus status;
  final String? categoryId;
  final String? categoryName;
  final bool selectedForImport;

  /// Normalized memo key (CAT-005); null when the memo has no letters.
  final String? ruleKey;

  /// Scheduled expenses this line may be paying, closest first (IMP-014).
  final List<TransactionEntity> matchCandidates;

  /// The candidate this line pays (IMP-015); null = import as a new
  /// transaction (IMP-016).
  final String? matchedTransactionId;

  const ImportReviewItem({
    required this.parsed,
    required this.status,
    required this.selectedForImport,
    this.categoryId,
    this.categoryName,
    this.ruleKey,
    this.matchCandidates = const [],
    this.matchedTransactionId,
  });

  bool get isNew => status == ImportReviewStatus.pendingNew;

  /// The candidate currently linked, if any.
  TransactionEntity? get matchedTransaction {
    final id = matchedTransactionId;
    if (id == null) return null;
    for (final candidate in matchCandidates) {
      if (candidate.id == id) return candidate;
    }
    return null;
  }

  ImportReviewItem copyWith({
    ParsedStatementTransaction? parsed,
    ImportReviewStatus? status,
    bool? selectedForImport,
    String? categoryId,
    String? categoryName,
    bool clearCategory = false,
    String? ruleKey,
    List<TransactionEntity>? matchCandidates,
    String? matchedTransactionId,
    bool clearMatch = false,
  }) {
    return ImportReviewItem(
      parsed: parsed ?? this.parsed,
      status: status ?? this.status,
      selectedForImport: selectedForImport ?? this.selectedForImport,
      categoryId: clearCategory ? null : (categoryId ?? this.categoryId),
      categoryName: clearCategory ? null : (categoryName ?? this.categoryName),
      ruleKey: ruleKey ?? this.ruleKey,
      matchCandidates: matchCandidates ?? this.matchCandidates,
      matchedTransactionId: clearMatch
          ? null
          : (matchedTransactionId ?? this.matchedTransactionId),
    );
  }

  @override
  List<Object?> get props => [
    parsed,
    status,
    categoryId,
    categoryName,
    selectedForImport,
    ruleKey,
    matchCandidates,
    matchedTransactionId,
  ];
}
