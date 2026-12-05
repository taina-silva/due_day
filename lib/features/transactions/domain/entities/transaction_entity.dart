import 'package:equatable/equatable.dart';

enum TransactionType {
  income,
  expense,

  /// Legacy only (TRX-001, TRX-002): still loads from stored documents but
  /// can't be created and counts in no total.
  transfer;

  /// Types the user can create or filter by (TRX-001).
  static const List<TransactionType> selectable = [income, expense];

  static TransactionType fromString(String value) {
    return TransactionType.values.firstWhere(
      (e) => e.name == value,
      orElse: () => TransactionType.expense,
    );
  }
}

enum TransactionFrequency {
  none,
  weekly,
  biWeekly,
  monthly,
  yearly;

  static TransactionFrequency fromString(String? value) {
    return TransactionFrequency.values.firstWhere(
      (e) => e.name == value,
      orElse: () => TransactionFrequency.none,
    );
  }
}

class TransactionEntity extends Equatable {
  final String id;
  final String userId;
  final TransactionType type;
  final double amount; // Always positive; the sign comes from [type].
  final String? category; // reference to categoryId (if income/expense)
  final String? accountFrom; // accountId (if expense or transfer)
  final String? accountTo; // accountId (if income or transfer)
  final DateTime? dueDate;
  final DateTime? paidDate;
  final bool paid;
  final bool isRecurring;
  final TransactionFrequency frequency;
  final String?
  description; // what the item is (TRX-013); legacy items may lack it
  final String? notes;
  final String? parentRecurringId;
  final DateTime createdAt;
  final String?
  externalId; // composite dedup key set only on imported transactions
  final String? importSource; // 'ofx' | 'csv'; null for manual entries

  const TransactionEntity({
    required this.id,
    required this.userId,
    required this.type,
    required this.amount,
    required this.paid,
    required this.isRecurring,
    required this.createdAt,
    this.category,
    this.accountFrom,
    this.accountTo,
    this.dueDate,
    this.paidDate,
    this.frequency = TransactionFrequency.none,
    this.description,
    this.notes,
    this.parentRecurringId,
    this.externalId,
    this.importSource,
  });

  /// The date the transaction belongs to (TRX-003): `paidDate`, else
  /// `dueDate`, else `createdAt`. Month grouping uses this date only.
  DateTime get effectiveDate => paidDate ?? dueDate ?? createdAt;

  /// A recurring template, which is also the series' first occurrence
  /// (TRX-014).
  bool get isTemplate => isRecurring && parentRecurringId == null;

  /// A template that creates occurrences: monthly or yearly (TRX-014).
  bool get generatesOccurrences =>
      isTemplate &&
      (frequency == TransactionFrequency.monthly ||
          frequency == TransactionFrequency.yearly);

  /// A weekly / bi-weekly template from before `0004`: it still loads but
  /// no longer generates occurrences, matches, or counts as a bill.
  bool get isLegacyTemplate => isTemplate && !generatesOccurrences;

  /// The text shown for this transaction (TRX-013): its description, else
  /// its notes (legacy), else [categoryName]. Null when none is available,
  /// so the UI can show its generic "Transaction" label.
  String? displayName({String? categoryName}) {
    for (final text in [description, notes, categoryName]) {
      final trimmed = text?.trim();
      if (trimmed != null && trimmed.isNotEmpty) return trimmed;
    }
    return null;
  }

  TransactionEntity copyWith({
    String? id,
    String? userId,
    TransactionType? type,
    double? amount,
    String? category,
    String? accountFrom,
    String? accountTo,
    DateTime? dueDate,
    DateTime? paidDate,
    bool? paid,
    bool? isRecurring,
    TransactionFrequency? frequency,
    String? description,
    String? notes,
    String? parentRecurringId,
    DateTime? createdAt,
    String? externalId,
    String? importSource,
  }) {
    return TransactionEntity(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      type: type ?? this.type,
      amount: amount ?? this.amount,
      category: category ?? this.category,
      accountFrom: accountFrom ?? this.accountFrom,
      accountTo: accountTo ?? this.accountTo,
      dueDate: dueDate ?? this.dueDate,
      paidDate: paidDate ?? this.paidDate,
      paid: paid ?? this.paid,
      isRecurring: isRecurring ?? this.isRecurring,
      frequency: frequency ?? this.frequency,
      description: description ?? this.description,
      notes: notes ?? this.notes,
      parentRecurringId: parentRecurringId ?? this.parentRecurringId,
      createdAt: createdAt ?? this.createdAt,
      externalId: externalId ?? this.externalId,
      importSource: importSource ?? this.importSource,
    );
  }

  @override
  List<Object?> get props => [
    id,
    userId,
    type,
    amount,
    category,
    accountFrom,
    accountTo,
    dueDate,
    paidDate,
    paid,
    isRecurring,
    frequency,
    description,
    notes,
    parentRecurringId,
    createdAt,
    externalId,
    importSource,
  ];
}
