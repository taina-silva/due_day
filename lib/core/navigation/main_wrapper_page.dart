import 'package:due_day/core/design_system/components/navbar/floating_bottom_nav.dart';
import 'package:due_day/core/injection/injection_container.dart';
import 'package:due_day/core/l10n/app_localizations.dart';
import 'package:due_day/core/l10n/l10n_resolver.dart';
import 'package:due_day/core/navigation/add_action_sheet.dart';
import 'package:due_day/core/navigation/biometric_lock_overlay.dart';
import 'package:due_day/core/navigation/pending_import_coordinator.dart';
import 'package:due_day/core/services/security_service.dart';
import 'package:due_day/core/settings/settings_bloc.dart';
import 'package:due_day/core/settings/settings_state.dart';
import 'package:due_day/features/accounts/presentation/bloc/account_load_bloc.dart';
import 'package:due_day/features/accounts/presentation/bloc/account_load_event.dart';
import 'package:due_day/features/categories/presentation/bloc/category_load_bloc.dart';
import 'package:due_day/features/categories/presentation/bloc/category_load_event.dart';
import 'package:due_day/features/categories/presentation/utils/category_l10n_extension.dart';
import 'package:due_day/features/notifications/presentation/bloc/notifications_load_bloc.dart';
import 'package:due_day/features/notifications/presentation/bloc/notifications_load_event.dart';
import 'package:due_day/features/transactions/presentation/bloc/transaction_load_bloc.dart';
import 'package:due_day/features/transactions/presentation/bloc/transaction_load_event.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

class MainWrapperPage extends StatefulWidget {
  final StatefulNavigationShell navigationShell;

  const MainWrapperPage({required this.navigationShell, super.key});

  @override
  State<MainWrapperPage> createState() => _MainWrapperPageState();
}

class _MainWrapperPageState extends State<MainWrapperPage>
    with WidgetsBindingObserver {
  bool _isLocked = false;
  bool _isAuthenticating = false;
  BiometricAuthResult? _lastAuthResult;
  AppLifecycleState? _lastLifecycleState;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    // Dispatch initial load events to (re)subscribe to the signed-in user's
    // streams. These blocs live for the whole app session, so re-firing
    // here on every mount (i.e. every fresh login) is what keeps them from
    // serving stale data left over from a previous account.
    context.read<AccountLoadBloc>().add(LoadAccounts());
    final l10n = resolveLocalizations(
      context.read<SettingsBloc>().state.languageCode,
    );
    context.read<CategoryLoadBloc>().add(
      LoadCategories(defaultNames: l10n.defaultCategoryNames),
    );
    context.read<TransactionLoadBloc>()
      ..add(const LoadTransactions())
      // Missing occurrences of recurring bills, once per session (TRX-014).
      ..add(SyncRecurringTransactionsRequested());
    context.read<NotificationsLoadBloc>().add(LoadNotifications());

    _checkInitialLock();

    // A statement opened/shared with the app, or the weekly reminder tap:
    // held until the app is unlocked (IMP-017, SCH-001).
    sl<PendingImportCoordinator>().addListener(_schedulePendingImport);
    _schedulePendingImport();
  }

  void _schedulePendingImport() {
    final binding = WidgetsBinding.instance;
    binding.addPostFrameCallback((_) => _openPendingImport());
    // An idle app draws no frames; without this the callback would wait for
    // the next unrelated redraw.
    binding.ensureVisualUpdate();
  }

  void _openPendingImport() {
    if (!mounted || _isLocked) return;
    // Null on a cold start before the first lifecycle message.
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    if (lifecycle != null && lifecycle != AppLifecycleState.resumed) {
      return; // Retried when the app resumes.
    }
    final pending = sl<PendingImportCoordinator>().take();
    if (pending == null) return;
    context.push('/transactions/import', extra: pending.file);
  }

  @override
  void dispose() {
    sl<PendingImportCoordinator>().removeListener(_schedulePendingImport);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _checkInitialLock() async {
    final settingsBloc = context.read<SettingsBloc>();
    if (settingsBloc.state.isBiometricsEnabled) {
      setState(() {
        _isLocked = true;
      });
      _authenticate();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final AppLifecycleState? previousState = _lastLifecycleState;
    _lastLifecycleState = state;

    // Runs after the lock decision below has been applied.
    if (state == AppLifecycleState.resumed) _schedulePendingImport();

    if (state != AppLifecycleState.resumed ||
        previousState != AppLifecycleState.paused) {
      return;
    }

    final settingsBloc = context.read<SettingsBloc>();
    if (settingsBloc.state.isBiometricsEnabled &&
        !settingsBloc.state.isTogglingBiometrics) {
      setState(() {
        _isLocked = true;
      });
      _authenticate();
    }
  }

  Future<void> _authenticate() async {
    if (_isAuthenticating) return;
    setState(() {
      _isAuthenticating = true;
      _lastAuthResult = null;
    });

    try {
      final securityService = sl<SecurityService>();
      final bool canAuth = await securityService.canAuthenticate();
      if (!canAuth) {
        // No biometrics available on the device: stay locked instead of
        // granting access without authentication.
        return;
      }

      final result = await securityService.authenticate();
      if (!mounted) return;
      if (result == BiometricAuthResult.success) {
        setState(() {
          _isLocked = false;
        });
        _schedulePendingImport();
      } else {
        setState(() {
          _lastAuthResult = result;
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _isAuthenticating = false;
        });
      } else {
        _isAuthenticating = false;
      }
    }
  }

  String? _errorMessageFor(BiometricAuthResult? result) {
    if (result == null) return null;
    final l10n = AppLocalizations.of(context);
    switch (result) {
      case BiometricAuthResult.lockedOut:
        return l10n.profileBiometricsLockedOut;
      case BiometricAuthResult.notEnrolled:
        return l10n.profileBiometricsNotEnrolled;
      case BiometricAuthResult.notAvailable:
        return l10n.profileBiometricsNotSupported;
      case BiometricAuthResult.success:
      case BiometricAuthResult.canceled:
      case BiometricAuthResult.error:
        return l10n.profileBiometricsAuthFailed;
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SettingsBloc, SettingsState>(
      builder: (context, state) {
        return Scaffold(
          body: Stack(
            children: [
              widget.navigationShell,
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: FloatingBottomNav(
                  currentIndex: widget.navigationShell.currentIndex,
                  onAddTap: () => showAddActionSheet(context),
                  onTap: (index) {
                    widget.navigationShell.goBranch(
                      index,
                      initialLocation:
                          index == widget.navigationShell.currentIndex,
                    );
                  },
                ),
              ),
              if (_isLocked && state.isBiometricsEnabled)
                Positioned.fill(
                  child: BiometricLockOverlay(
                    onAuthenticate: _authenticate,
                    isAuthenticating: _isAuthenticating,
                    errorMessage: _errorMessageFor(_lastAuthResult),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
