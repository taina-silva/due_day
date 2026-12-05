import 'package:collection/collection.dart';
import 'package:due_day/core/design_system/components/buttons/app_text_button.dart';
import 'package:due_day/core/design_system/components/messenger/app_messenger.dart';
import 'package:due_day/core/design_system/theme/theme.dart';
import 'package:due_day/core/l10n/app_localizations.dart';
import 'package:due_day/core/l10n/l10n_extension.dart';
import 'package:due_day/core/utils/app_constants.dart';
import 'package:due_day/core/utils/extensions/month_extension.dart';
import 'package:due_day/core/utils/extensions/num_extension.dart';
import 'package:due_day/features/accounts/domain/entities/account_entity.dart';
import 'package:due_day/features/accounts/presentation/bloc/account_load_bloc.dart';
import 'package:due_day/features/accounts/presentation/bloc/account_load_event.dart';
import 'package:due_day/features/accounts/presentation/bloc/account_load_state.dart';
import 'package:due_day/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:due_day/features/auth/presentation/bloc/auth_state.dart';
import 'package:due_day/features/categories/domain/entities/category_entity.dart';
import 'package:due_day/features/categories/presentation/bloc/category_load_bloc.dart';
import 'package:due_day/features/categories/presentation/bloc/category_load_event.dart';
import 'package:due_day/features/categories/presentation/bloc/category_load_state.dart';
import 'package:due_day/features/transactions/domain/entities/transaction_entity.dart';
import 'package:due_day/features/transactions/domain/usecases/resolve_transaction_dates.dart';
import 'package:due_day/features/transactions/presentation/bloc/transaction_action_bloc.dart';
import 'package:due_day/features/transactions/presentation/bloc/transaction_action_event.dart';
import 'package:due_day/features/transactions/presentation/bloc/transaction_action_state.dart';
import 'package:due_day/features/transactions/presentation/bloc/transaction_form_bloc.dart';
import 'package:due_day/features/transactions/presentation/bloc/transaction_form_event.dart';
import 'package:due_day/features/transactions/presentation/bloc/transaction_form_state.dart';
import 'package:due_day/features/transactions/presentation/utils/transaction_failure_extension.dart';
import 'package:due_day/features/transactions/presentation/widgets/bottom_sheets/account_selection_bottom_sheet.dart';
import 'package:due_day/features/transactions/presentation/widgets/bottom_sheets/category_selection_bottom_sheet.dart';
import 'package:due_day/features/transactions/presentation/widgets/bottom_sheets/selection_cleared.dart';
import 'package:due_day/features/transactions/presentation/widgets/form/transaction_amount_input.dart';
import 'package:due_day/features/transactions/presentation/widgets/form/transaction_form_fields.dart';
import 'package:due_day/features/transactions/presentation/widgets/form/transaction_type_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

/// The manual entry form (TRX-008…TRX-012). Needs a [TransactionFormBloc]
/// above it.
class TransactionCreateForm extends StatefulWidget {
  final TransactionEntity? transaction;
  final VoidCallback? onSave;

  const TransactionCreateForm({this.transaction, this.onSave, super.key});

  @override
  State<TransactionCreateForm> createState() => _TransactionCreateFormState();
}

class _TransactionCreateFormState extends State<TransactionCreateForm> {
  static const _resolveDates = ResolveTransactionDates();

  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _notesController = TextEditingController();
  final _amountFocusNode = FocusNode();
  final _descriptionFocusNode = FocusNode();

  TransactionType _selectedType = TransactionType.expense;
  DateTime _selectedDate = DateTime.now().dayOnly;
  CategoryEntity? _selectedCategory;
  AccountEntity? _selectedAccount;
  bool _isPaid = true;
  TransactionFrequency _selectedRepeat = TransactionFrequency.none;

  /// Once the user picks a category by hand, the description stops
  /// suggesting one (TRX-009). An existing transaction keeps its own.
  bool _categoryTouched = false;
  bool _accountTouched = false;

  /// What the user changed in this session. An existing transaction keeps
  /// its stored value for anything not changed, even if the lookup of its
  /// category or account hasn't resolved yet.
  bool _categoryChanged = false;
  bool _accountChanged = false;
  bool _typeChanged = false;
  bool _dateOrPaidChanged = false;

  /// True while the category in the form came from a suggestion, so a later
  /// description without a rule can take it back (TRX-009).
  bool _categoryAutoFilled = false;
  int _appliedSuggestionRevision = 0;
  bool _showAmountError = false;
  bool _isInitialized = false;
  bool _isSubmitting = false;

  bool get _isEditing => widget.transaction != null;

  @override
  void initState() {
    super.initState();

    context.read<CategoryLoadBloc>().add(const LoadCategories());
    context.read<AccountLoadBloc>().add(LoadAccounts());
    context.read<TransactionFormBloc>().add(const TransactionFormStarted());

    final t = widget.transaction;
    if (t != null) {
      _selectedType = t.type == TransactionType.income
          ? TransactionType.income
          : TransactionType.expense;
      // An imported or legacy item has its text in the notes (TRX-013).
      _descriptionController.text = t.description?.trim().isNotEmpty == true
          ? t.description!
          : (t.notes ?? '');
      _notesController.text = t.notes ?? '';
      _selectedDate = t.effectiveDate;
      _isPaid = t.paid;
      _selectedRepeat = t.generatesOccurrences
          ? t.frequency
          : TransactionFrequency.none;
      _categoryTouched = true;
      _accountTouched = true;
    }

    _descriptionFocusNode.addListener(() {
      if (!_descriptionFocusNode.hasFocus) _commitDescription();
    });

    if (!_isEditing) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _amountFocusNode.requestFocus();
      });
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_isInitialized && !_isEditing) {
      _isInitialized = true;
      _applyLastUsedAccount();
    }
    if (!_isInitialized && _isEditing) {
      _isInitialized = true;
      final numberFormat = NumberFormat.currency(
        locale: context.localeString,
        symbol: '',
        decimalDigits: 2,
      );
      _amountController.text = numberFormat
          .format(widget.transaction!.amount)
          .trim();
      _updateEntitiesFromState();
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    _descriptionController.dispose();
    _notesController.dispose();
    _amountFocusNode.dispose();
    _descriptionFocusNode.dispose();
    super.dispose();
  }

  /// Looks up the stored category and account of the transaction being
  /// edited.
  void _updateEntitiesFromState() {
    final t = widget.transaction;
    if (t == null) return;

    final categoryState = context.read<CategoryLoadBloc>().state;
    if (categoryState is CategoryLoaded && t.category != null) {
      _selectedCategory = categoryState.categories.firstWhereOrNull(
        (c) => c.id == t.category,
      );
    }

    final accountState = context.read<AccountLoadBloc>().state;
    if (accountState is AccountLoaded) {
      final accountId = t.type == TransactionType.income
          ? (t.accountTo ?? t.accountFrom)
          : (t.accountFrom ?? t.accountTo);
      if (accountId != null) {
        _selectedAccount = accountState.accounts.firstWhereOrNull(
          (a) => a.id == accountId,
        );
      }
    }
  }

  /// A new form starts with the account of the last manual save, while the
  /// user hasn't chosen one and it still exists (TRX-012).
  void _applyLastUsedAccount() {
    if (_isEditing || _accountTouched || _selectedAccount != null) return;
    final lastUsedId = context
        .read<TransactionFormBloc>()
        .state
        .lastUsedAccountId;
    final accountState = context.read<AccountLoadBloc>().state;
    if (lastUsedId == null || accountState is! AccountLoaded) return;

    final account = accountState.activeAccounts.firstWhereOrNull(
      (a) => a.id == lastUsedId,
    );
    if (account != null) _selectedAccount = account;
  }

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;
    final l10n = AppLocalizations.of(context);

    return MultiBlocListener(
      listeners: [
        BlocListener<CategoryLoadBloc, CategoryLoadState>(
          listener: (context, state) {
            if (state is CategoryLoaded) {
              setState(_updateEntitiesFromState);
            }
          },
        ),
        BlocListener<AccountLoadBloc, AccountLoadState>(
          listener: (context, state) {
            if (state is AccountLoaded) {
              setState(() {
                _updateEntitiesFromState();
                _applyLastUsedAccount();
              });
            }
          },
        ),
        BlocListener<TransactionFormBloc, TransactionFormState>(
          listener: (context, state) {
            setState(() {
              _applyLastUsedAccount();
              _applySuggestedCategory(state);
            });
          },
        ),
        BlocListener<TransactionActionBloc, TransactionActionState>(
          listener: (context, state) {
            if (!_isSubmitting) return;

            if (state is TransactionActionError) {
              setState(() => _isSubmitting = false);
              AppMessenger.showError(
                context,
                state.failure.toLocalizedString(context),
              );
            } else if (state is TransactionActionSuccess) {
              _isSubmitting = false;
              _onSaveSuccess(context);
            }
          },
        ),
      ],
      child: Form(
        key: _formKey,
        child: ListView(
          padding: EdgeInsets.fromLTRB(
            spacing.largeExtraLarge.width,
            0,
            spacing.largeExtraLarge.width,
            AppConstants.bottomSafeArea(
              context,
              padding: spacing.largeExtraLarge.height,
            ),
          ),
          children: [
            SizedBox(height: spacing.twoExtraLarge.height),
            TransactionTypeSelector(
              selectedType: _selectedType,
              onTypeChanged: (type) => setState(() {
                _selectedType = type;
                _typeChanged = true;
              }),
            ),
            SizedBox(height: spacing.twoExtraLarge.height),
            TransactionAmountInput(
              selectedType: _selectedType,
              controller: _amountController,
              focusNode: _amountFocusNode,
              onFieldSubmitted: (_) => _descriptionFocusNode.requestFocus(),
              errorText: _showAmountError
                  ? l10n.transactionsAmountRequired
                  : null,
              l10n: l10n,
            ),
            SizedBox(height: spacing.twoExtraLarge.height),
            TransactionFormFields(
              selectedDate: _selectedDate,
              selectedCategory: _selectedCategory,
              selectedAccount: _selectedAccount,
              isPaid: _isPaid,
              selectedRepeat: _selectedRepeat,
              descriptionController: _descriptionController,
              descriptionFocusNode: _descriptionFocusNode,
              notesController: _notesController,
              moreOptionsInitiallyExpanded: _notesController.text.isNotEmpty,
              l10n: l10n,
              onDescriptionDone: _commitDescription,
              onSelectDate: _handleSelectDate,
              onSelectCategory: _handleSelectCategory,
              onSelectAccount: _handleSelectAccount,
              onIsPaidChanged: (value) => setState(() {
                _isPaid = value;
                _dateOrPaidChanged = true;
              }),
              onRepeatChanged: (value) =>
                  setState(() => _selectedRepeat = value),
            ),
            SizedBox(height: spacing.twoExtraLarge.height),
            AppTextButtonPrimary(
              label: l10n.transactionsSave,
              onPressed: _submit,
            ),
            SizedBox(
              height:
                  AppConstants.bottomNavHeight +
                  AppConstants.bottomSafeArea(
                    context,
                    padding: spacing.twoExtraLarge.height,
                  ),
            ),
          ],
        ),
      ),
    );
  }

  // --- Handlers ---

  /// Asks for a category suggestion once the description is finished
  /// (TRX-009).
  void _commitDescription() {
    final description = _descriptionController.text.trim();
    if (_categoryTouched || description.isEmpty) return;
    context.read<TransactionFormBloc>().add(
      TransactionFormDescriptionCommitted(
        description: description,
        type: _selectedType,
      ),
    );
  }

  /// Applies each suggestion once. A description with no rule takes back a
  /// category an earlier suggestion filled in.
  void _applySuggestedCategory(TransactionFormState state) {
    if (state.suggestionRevision == _appliedSuggestionRevision) return;
    _appliedSuggestionRevision = state.suggestionRevision;
    if (_categoryTouched) return;

    final suggestedId = state.suggestedCategoryId;
    if (suggestedId == null) {
      if (_categoryAutoFilled) {
        _selectedCategory = null;
        _categoryAutoFilled = false;
      }
      return;
    }
    final categoryState = context.read<CategoryLoadBloc>().state;
    if (categoryState is! CategoryLoaded) return;
    final category = categoryState.categories.firstWhereOrNull(
      (c) => c.id == suggestedId,
    );
    if (category != null) {
      _selectedCategory = category;
      _categoryAutoFilled = true;
    }
  }

  Future<void> _handleSelectDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (date != null) {
      setState(() {
        _selectedDate = date;
        _dateOrPaidChanged = true;
        // Paid follows the date: today or earlier is paid, later is
        // scheduled (TRX-010).
        _isPaid = _resolveDates.defaultPaid(date, today: DateTime.now());
      });
    }
  }

  Future<void> _handleSelectCategory() async {
    final result = await showModalBottomSheet<Object>(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      builder: (context) => CategorySelectionBottomSheet(
        selectedCategoryId: _selectedCategory?.id,
        allowClear: true,
      ),
    );
    if (result is CategoryEntity) {
      setState(() {
        _selectedCategory = result;
        _categoryTouched = true;
        _categoryChanged = true;
        _categoryAutoFilled = false;
      });
    } else if (result is SelectionCleared) {
      setState(() {
        _selectedCategory = null;
        _categoryTouched = true;
        _categoryChanged = true;
        _categoryAutoFilled = false;
      });
    }
  }

  Future<void> _handleSelectAccount() async {
    final result = await showModalBottomSheet<Object>(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      builder: (context) => const AccountSelectionBottomSheet(allowClear: true),
    );
    if (result is AccountEntity) {
      setState(() {
        _selectedAccount = result;
        _accountTouched = true;
        _accountChanged = true;
      });
    } else if (result is SelectionCleared) {
      setState(() {
        _selectedAccount = null;
        _accountTouched = true;
        _accountChanged = true;
      });
    }
  }

  void _submit() {
    if (_isSubmitting) return;

    // Remove all non-numeric characters and parse as cents.
    final digitsOnly = _amountController.text.replaceAll(RegExp(r'[^0-9]'), '');
    final cents = double.tryParse(digitsOnly) ?? 0;
    final hasAmount = cents > 0;
    setState(() => _showAmountError = !hasAmount);

    // Validate both before returning so each field shows its own error.
    final hasDescription = _formKey.currentState?.validate() ?? false;
    if (!hasAmount || !hasDescription) return;

    final authState = context.read<AuthBloc>().state;
    final userId =
        widget.transaction?.userId ??
        (authState is AuthAuthenticated ? authState.user.uid : 'guest');

    final existing = widget.transaction;

    // Until the user changes the date or the Paid switch, an existing
    // transaction keeps its stored dates: rewriting them could move an
    // occurrence out of its month and have it created again (TRX-014).
    final ResolvedTransactionDates dates =
        existing != null && !_dateOrPaidChanged
        ? (
            dueDate: existing.dueDate ?? _selectedDate,
            paid: existing.paid,
            paidDate: existing.paidDate,
          )
        : _resolveDates(date: _selectedDate, paid: _isPaid);

    // A legacy transfer stays one until its type is changed.
    final keepsTransfer =
        existing?.type == TransactionType.transfer && !_typeChanged;
    final type = keepsTransfer ? TransactionType.transfer : _selectedType;
    final isExpense = type == TransactionType.expense;

    // Whatever the user didn't change keeps its stored value, even when the
    // lookup of its category or account hasn't resolved.
    final storedAccountId = existing == null
        ? null
        : (existing.type == TransactionType.income
              ? (existing.accountTo ?? existing.accountFrom)
              : (existing.accountFrom ?? existing.accountTo));
    final accountId = _accountChanged
        ? _selectedAccount?.id
        : (_selectedAccount?.id ?? storedAccountId);
    final categoryId = _categoryChanged
        ? _selectedCategory?.id
        : (_selectedCategory?.id ?? existing?.category);

    final notes = _notesController.text.trim();
    final repeats = _selectedRepeat != TransactionFrequency.none;

    // The account is stored on the side that matches the type; the other
    // side is cleared (TRX-008).
    final transaction = TransactionEntity(
      id: existing?.id ?? const Uuid().v4(),
      userId: userId,
      type: type,
      amount: cents / 100,
      description: _descriptionController.text.trim(),
      category: categoryId,
      accountFrom: keepsTransfer
          ? (_accountChanged ? accountId : existing!.accountFrom)
          : (isExpense ? accountId : null),
      accountTo: keepsTransfer
          ? existing!.accountTo
          : (isExpense ? null : accountId),
      dueDate: dates.dueDate,
      paid: dates.paid,
      paidDate: dates.paidDate,
      isRecurring: repeats,
      frequency: _selectedRepeat,
      notes: notes.isEmpty ? null : notes,
      // A repeating item is its own template, never another one's occurrence.
      parentRecurringId: repeats ? null : existing?.parentRecurringId,
      createdAt: existing?.createdAt ?? DateTime.now(),
      externalId: existing?.externalId,
      importSource: existing?.importSource,
    );

    setState(() => _isSubmitting = true);

    final bloc = context.read<TransactionActionBloc>();
    bloc.add(
      _isEditing
          ? UpdateTransactionEvent(transaction)
          : AddTransactionEvent(transaction),
    );
  }

  void _onSaveSuccess(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    AppMessenger.showSuccess(context, l10n.transactionsSavedSuccess);

    final accountId = _selectedAccount?.id;
    if (accountId != null) {
      context.read<TransactionFormBloc>().add(
        TransactionFormAccountRemembered(accountId),
      );
    }

    widget.onSave?.call();
  }
}
