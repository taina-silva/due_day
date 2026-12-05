import 'package:due_day/features/accounts/domain/entities/account_entity.dart';
import 'package:due_day/features/categories/domain/entities/category_entity.dart';
import 'package:due_day/features/statement_import/domain/entities/picked_statement_file.dart';
import 'package:equatable/equatable.dart';

abstract class StatementImportEvent extends Equatable {
  const StatementImportEvent();

  @override
  List<Object?> get props => [];
}

class PickFileRequested extends StatementImportEvent {
  const PickFileRequested();
}

/// A statement opened or shared with the app: starts at parsing, skipping
/// the file picker (IMP-017).
class IncomingFileReceived extends StatementImportEvent {
  final PickedStatementFile file;

  const IncomingFileReceived(this.file);

  @override
  List<Object?> get props => [file];
}

class AccountSelected extends StatementImportEvent {
  final AccountEntity account;

  const AccountSelected(this.account);

  @override
  List<Object?> get props => [account];
}

class ItemCategoryAssigned extends StatementImportEvent {
  final int itemIndex;
  final CategoryEntity? category;

  const ItemCategoryAssigned(this.itemIndex, this.category);

  @override
  List<Object?> get props => [itemIndex, category];
}

/// Links an item to one of its candidates, or to none ("Not this one",
/// IMP-016). [category] is the chosen candidate's category, when it has one.
class ItemMatchChanged extends StatementImportEvent {
  final int itemIndex;
  final String? transactionId;
  final CategoryEntity? category;

  const ItemMatchChanged(this.itemIndex, this.transactionId, {this.category});

  @override
  List<Object?> get props => [itemIndex, transactionId, category];
}

class ItemSelectionToggled extends StatementImportEvent {
  final int itemIndex;

  const ItemSelectionToggled(this.itemIndex);

  @override
  List<Object?> get props => [itemIndex];
}

class ConfirmImportRequested extends StatementImportEvent {
  const ConfirmImportRequested();
}

class ImportFlowReset extends StatementImportEvent {
  const ImportFlowReset();
}
