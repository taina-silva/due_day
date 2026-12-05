import 'package:equatable/equatable.dart';

class ImportSummary extends Equatable {
  /// New transactions created.
  final int importedCount;

  /// Scheduled transactions marked as paid by a statement line (IMP-015).
  final int matchedCount;
  final int skippedDuplicateCount;
  final int skippedByUserCount;

  const ImportSummary({
    required this.importedCount,
    required this.matchedCount,
    required this.skippedDuplicateCount,
    required this.skippedByUserCount,
  });

  @override
  List<Object?> get props => [
    importedCount,
    matchedCount,
    skippedDuplicateCount,
    skippedByUserCount,
  ];
}
