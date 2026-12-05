import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:due_day/core/injection/injection_container.dart';
import 'package:due_day/core/l10n/app_localizations.dart';
import 'package:due_day/core/navigation/biometric_lock_overlay.dart';
import 'package:due_day/core/navigation/main_wrapper_page.dart';
import 'package:due_day/core/navigation/pending_import_coordinator.dart';
import 'package:due_day/core/services/incoming_file_service.dart';
import 'package:due_day/core/services/notification_service.dart';
import 'package:due_day/core/services/security_service.dart';
import 'package:due_day/core/settings/settings_bloc.dart';
import 'package:due_day/core/settings/settings_event.dart';
import 'package:due_day/core/settings/settings_state.dart';
import 'package:due_day/features/accounts/presentation/bloc/account_load_bloc.dart';
import 'package:due_day/features/accounts/presentation/bloc/account_load_event.dart';
import 'package:due_day/features/accounts/presentation/bloc/account_load_state.dart';
import 'package:due_day/features/categories/presentation/bloc/category_load_bloc.dart';
import 'package:due_day/features/categories/presentation/bloc/category_load_event.dart';
import 'package:due_day/features/categories/presentation/bloc/category_load_state.dart';
import 'package:due_day/features/notifications/presentation/bloc/notifications_load_bloc.dart';
import 'package:due_day/features/notifications/presentation/bloc/notifications_load_event.dart';
import 'package:due_day/features/notifications/presentation/bloc/notifications_load_state.dart';
import 'package:due_day/features/statement_import/domain/entities/picked_statement_file.dart';
import 'package:due_day/features/transactions/presentation/bloc/transaction_load_bloc.dart';
import 'package:due_day/features/transactions/presentation/bloc/transaction_load_event.dart';
import 'package:due_day/features/transactions/presentation/bloc/transaction_load_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

class MockAccountLoadBloc extends MockBloc<AccountLoadEvent, AccountLoadState>
    implements AccountLoadBloc {}

class MockCategoryLoadBloc
    extends MockBloc<CategoryLoadEvent, CategoryLoadState>
    implements CategoryLoadBloc {}

class MockTransactionLoadBloc
    extends MockBloc<TransactionLoadEvent, TransactionLoadState>
    implements TransactionLoadBloc {}

class MockNotificationsLoadBloc
    extends MockBloc<NotificationsLoadEvent, NotificationsLoadState>
    implements NotificationsLoadBloc {}

class MockSettingsBloc extends MockBloc<SettingsEvent, SettingsState>
    implements SettingsBloc {}

class MockSecurityService extends Mock implements SecurityService {}

class MockNotificationService extends Mock implements NotificationService {}

/// An [IncomingFileService] the test can push files through.
class FakeIncomingFileService implements IncomingFileService {
  final StreamController<PickedStatementFile> controller =
      StreamController<PickedStatementFile>.broadcast();
  PickedStatementFile? initialFile;

  @override
  Stream<PickedStatementFile> get files => controller.stream;

  @override
  Future<PickedStatementFile?> getInitialFile() async => initialFile;
}

void main() {
  late MockAccountLoadBloc mockAccountBloc;
  late MockCategoryLoadBloc mockCategoryLoadBloc;
  late MockTransactionLoadBloc mockTransactionBloc;
  late MockNotificationsLoadBloc mockNotificationsBloc;
  late MockSettingsBloc mockSettingsBloc;
  late MockSecurityService mockSecurityService;
  late MockNotificationService mockNotificationService;
  late FakeIncomingFileService incomingFiles;
  late PendingImportCoordinator coordinator;

  setUp(() async {
    mockAccountBloc = MockAccountLoadBloc();
    mockCategoryLoadBloc = MockCategoryLoadBloc();
    mockTransactionBloc = MockTransactionLoadBloc();
    mockNotificationsBloc = MockNotificationsLoadBloc();
    mockSettingsBloc = MockSettingsBloc();
    mockSecurityService = MockSecurityService();

    when(() => mockAccountBloc.state).thenReturn(AccountInitial());
    when(() => mockCategoryLoadBloc.state).thenReturn(CategoryInitial());
    when(() => mockTransactionBloc.state).thenReturn(TransactionInitial());
    when(() => mockNotificationsBloc.state).thenReturn(NotificationsInitial());

    // GetIt.reset() is asynchronous; awaiting it avoids a race where its
    // deferred clear() runs after registerLazySingleton and wipes it out.
    await sl.reset();
    sl.registerLazySingleton<SecurityService>(() => mockSecurityService);

    mockNotificationService = MockNotificationService();
    when(
      () => mockNotificationService.getLaunchPayload(),
    ).thenAnswer((_) async => null);
    when(
      () => mockNotificationService.payloads,
    ).thenAnswer((_) => const Stream.empty());
    incomingFiles = FakeIncomingFileService();
    coordinator = PendingImportCoordinator(
      notificationService: mockNotificationService,
      incomingFileService: incomingFiles,
    );
    sl.registerSingleton<PendingImportCoordinator>(coordinator);
  });

  void setupTestWindow(WidgetTester tester) {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  }

  Widget buildTestableWidget({
    required bool biometricsEnabled,
    List<StatefulShellBranch>? branches,
  }) {
    when(
      () => mockSettingsBloc.state,
    ).thenReturn(SettingsState(isBiometricsEnabled: biometricsEnabled));
    when(() => mockSettingsBloc.stream).thenAnswer((_) => const Stream.empty());

    final router = GoRouter(
      initialLocation: '/home',
      routes: [
        StatefulShellRoute.indexedStack(
          builder: (context, state, navigationShell) =>
              MainWrapperPage(navigationShell: navigationShell),
          branches:
              branches ??
              [
                StatefulShellBranch(
                  routes: [
                    GoRoute(
                      path: '/home',
                      builder: (context, state) => const Text('Home'),
                    ),
                  ],
                ),
              ],
        ),
        GoRoute(
          path: '/transactions/import',
          builder: (context, state) => Text(
            'Import page ${(state.extra as PickedStatementFile?)?.fileName}',
          ),
        ),
      ],
    );

    return MultiBlocProvider(
      providers: [
        BlocProvider<AccountLoadBloc>.value(value: mockAccountBloc),
        BlocProvider<CategoryLoadBloc>.value(value: mockCategoryLoadBloc),
        BlocProvider<TransactionLoadBloc>.value(value: mockTransactionBloc),
        BlocProvider<NotificationsLoadBloc>.value(value: mockNotificationsBloc),
        BlocProvider<SettingsBloc>.value(value: mockSettingsBloc),
      ],
      child: MaterialApp.router(
        routerConfig: router,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('en'),
      ),
    );
  }

  group('MainWrapperPage biometric lock', () {
    testWidgets(
      'given biometrics enabled then the lock overlay shows immediately on load',
      (tester) async {
        setupTestWindow(tester);
        final canAuthCompleter = Completer<bool>();
        when(
          () => mockSecurityService.canAuthenticate(),
        ).thenAnswer((_) => canAuthCompleter.future);
        when(
          () => mockSecurityService.authenticate(),
        ).thenAnswer((_) async => BiometricAuthResult.success);

        await tester.pumpWidget(buildTestableWidget(biometricsEnabled: true));
        await tester.pump();

        expect(find.byType(BiometricLockOverlay), findsOneWidget);

        canAuthCompleter.complete(true);
        await tester.pumpAndSettle();
      },
    );

    testWidgets(
      'given successful authentication then the lock overlay is dismissed',
      (tester) async {
        setupTestWindow(tester);
        when(
          () => mockSecurityService.canAuthenticate(),
        ).thenAnswer((_) async => true);
        when(
          () => mockSecurityService.authenticate(),
        ).thenAnswer((_) async => BiometricAuthResult.success);

        await tester.pumpWidget(buildTestableWidget(biometricsEnabled: true));
        await tester.pumpAndSettle();

        expect(find.byType(BiometricLockOverlay), findsNothing);
      },
    );

    testWidgets(
      'given the device has no biometrics available then the app stays '
      'locked instead of bypassing authentication',
      (tester) async {
        setupTestWindow(tester);
        when(
          () => mockSecurityService.canAuthenticate(),
        ).thenAnswer((_) async => false);

        await tester.pumpWidget(buildTestableWidget(biometricsEnabled: true));
        await tester.pumpAndSettle();

        expect(find.byType(BiometricLockOverlay), findsOneWidget);
        verifyNever(() => mockSecurityService.authenticate());
      },
    );

    testWidgets(
      'given an authentication already in progress then extra app-resumed '
      'lifecycle events do not trigger a second concurrent authenticate() call',
      (tester) async {
        setupTestWindow(tester);
        when(
          () => mockSecurityService.canAuthenticate(),
        ).thenAnswer((_) async => true);

        final authenticateCompleter = Completer<BiometricAuthResult>();
        when(
          () => mockSecurityService.authenticate(),
        ).thenAnswer((_) => authenticateCompleter.future);

        await tester.pumpWidget(buildTestableWidget(biometricsEnabled: true));
        // Lets the initial _checkInitialLock -> _authenticate() call reach
        // and block on the pending authenticate() future, mirroring how the
        // native biometric prompt itself causes extra resumed events before
        // the first authenticate() call ever resolves.
        await tester.pump();
        await tester.pump();

        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await tester.pump();
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await tester.pump();

        authenticateCompleter.complete(BiometricAuthResult.success);
        await tester.pumpAndSettle();

        verify(() => mockSecurityService.authenticate()).called(1);
      },
    );

    testWidgets(
      'given authentication in progress then the unlock button shows a '
      'loading indicator and is disabled',
      (tester) async {
        setupTestWindow(tester);
        when(
          () => mockSecurityService.canAuthenticate(),
        ).thenAnswer((_) async => true);

        final authenticateCompleter = Completer<BiometricAuthResult>();
        when(
          () => mockSecurityService.authenticate(),
        ).thenAnswer((_) => authenticateCompleter.future);

        await tester.pumpWidget(buildTestableWidget(biometricsEnabled: true));
        await tester.pump();
        await tester.pump();

        final button = tester.widget<InkWell>(
          find.byKey(const Key('biometric_unlock_button')),
        );
        expect(button.onTap, isNull);
        expect(find.byType(CircularProgressIndicator), findsOneWidget);
        expect(find.text('Unlock App'), findsNothing);

        authenticateCompleter.complete(BiometricAuthResult.success);
        await tester.pumpAndSettle();
      },
    );

    testWidgets('given the biometric prompt blips the lifecycle through '
        'inactive/resumed without true backgrounding then it does not '
        'retrigger authenticate()', (tester) async {
      setupTestWindow(tester);
      when(
        () => mockSecurityService.canAuthenticate(),
      ).thenAnswer((_) async => true);
      when(
        () => mockSecurityService.authenticate(),
      ).thenAnswer((_) async => BiometricAuthResult.success);

      await tester.pumpWidget(buildTestableWidget(biometricsEnabled: true));
      await tester.pumpAndSettle();

      expect(find.byType(BiometricLockOverlay), findsNothing);

      // Mirrors the transient inactive -> resumed blip the system
      // biometric prompt itself causes, without ever truly backgrounding
      // the app (i.e. no `paused` state in between).
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pump();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();

      expect(find.byType(BiometricLockOverlay), findsNothing);
      verify(() => mockSecurityService.authenticate()).called(1);
    });

    testWidgets(
      'given the app is genuinely backgrounded and resumed then it re-locks '
      'and calls authenticate() again',
      (tester) async {
        setupTestWindow(tester);
        when(
          () => mockSecurityService.canAuthenticate(),
        ).thenAnswer((_) async => true);
        when(
          () => mockSecurityService.authenticate(),
        ).thenAnswer((_) async => BiometricAuthResult.success);

        await tester.pumpWidget(buildTestableWidget(biometricsEnabled: true));
        await tester.pumpAndSettle();
        expect(find.byType(BiometricLockOverlay), findsNothing);

        final secondAuthCompleter = Completer<BiometricAuthResult>();
        when(
          () => mockSecurityService.authenticate(),
        ).thenAnswer((_) => secondAuthCompleter.future);

        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        await tester.pump();
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await tester.pump();

        expect(find.byType(BiometricLockOverlay), findsOneWidget);

        secondAuthCompleter.complete(BiometricAuthResult.success);
        await tester.pumpAndSettle();

        expect(find.byType(BiometricLockOverlay), findsNothing);
        verify(() => mockSecurityService.authenticate()).called(2);
      },
    );

    testWidgets(
      'given the settings toggle already owns an in-flight authentication '
      'then a genuine app resume does not start a competing '
      'authenticate() call',
      (tester) async {
        setupTestWindow(tester);
        when(
          () => mockSecurityService.canAuthenticate(),
        ).thenAnswer((_) async => true);
        when(
          () => mockSecurityService.authenticate(),
        ).thenAnswer((_) async => BiometricAuthResult.success);

        await tester.pumpWidget(buildTestableWidget(biometricsEnabled: true));
        await tester.pumpAndSettle();
        clearInteractions(mockSecurityService);

        when(() => mockSettingsBloc.state).thenReturn(
          const SettingsState(
            isBiometricsEnabled: true,
            isTogglingBiometrics: true,
          ),
        );

        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        await tester.pump();
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await tester.pump();

        verifyNever(() => mockSecurityService.authenticate());
      },
    );

    testWidgets(
      'given a temporary lockout then the overlay shows the localized '
      'lockout message',
      (tester) async {
        setupTestWindow(tester);
        when(
          () => mockSecurityService.canAuthenticate(),
        ).thenAnswer((_) async => true);
        when(
          () => mockSecurityService.authenticate(),
        ).thenAnswer((_) async => BiometricAuthResult.lockedOut);

        await tester.pumpWidget(buildTestableWidget(biometricsEnabled: true));
        await tester.pumpAndSettle();

        expect(find.byType(BiometricLockOverlay), findsOneWidget);
        expect(
          find.text(
            'Too many failed attempts. Biometric authentication has been '
            'temporarily locked.',
          ),
          findsOneWidget,
        );
      },
    );
  });

  group('tabs (NAV-001, NAV-002)', () {
    List<StatefulShellBranch> tabBranches() => [
      for (final tab in ['home', 'transactions', 'schedule', 'settings'])
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/$tab',
              builder: (context, state) => _TabProbe(name: tab),
            ),
          ],
        ),
    ];

    Future<void> pumpTabs(WidgetTester tester) async {
      setupTestWindow(tester);
      await tester.pumpWidget(
        buildTestableWidget(biometricsEnabled: false, branches: tabBranches()),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('NAV-001: the bar offers four tabs and the central +', (
      tester,
    ) async {
      await pumpTabs(tester);

      // The selected tab shows its label; the others show only icons.
      expect(find.text('Home'), findsWidgets);
      expect(find.bySemanticsLabel('Transactions'), findsOneWidget);
      expect(find.bySemanticsLabel('Schedule'), findsOneWidget);
      expect(find.bySemanticsLabel('Settings'), findsOneWidget);
      expect(find.bySemanticsLabel('Add'), findsOneWidget);
      expect(find.byIcon(Icons.add_rounded), findsOneWidget);
      expect(find.text('probe home'), findsOneWidget);
    });

    testWidgets('NAV-001: a tab keeps its state when switching', (
      tester,
    ) async {
      await pumpTabs(tester);

      await tester.tap(find.bySemanticsLabel('Transactions'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Food');
      await tester.pump();

      await tester.tap(find.bySemanticsLabel('Settings'));
      await tester.pumpAndSettle();
      expect(find.text('probe settings'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('Transactions'));
      await tester.pumpAndSettle();

      expect(find.text('Food'), findsOneWidget);
    });

    testWidgets('NAV-002: + opens the sheet and keeps the current tab', (
      tester,
    ) async {
      await pumpTabs(tester);
      await tester.tap(find.bySemanticsLabel('Schedule'));
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.add_rounded));
      await tester.pumpAndSettle();

      expect(find.text('Import statement'), findsOneWidget);
      expect(find.text('Add manually'), findsOneWidget);
      // Import comes first.
      expect(
        tester.getTopLeft(find.text('Import statement')).dy,
        lessThan(tester.getTopLeft(find.text('Add manually')).dy),
      );

      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();

      expect(find.text('Import statement'), findsNothing);
      expect(find.text('probe schedule'), findsOneWidget);
    });

    testWidgets('NAV-002: Import statement opens the import screen', (
      tester,
    ) async {
      await pumpTabs(tester);

      await tester.tap(find.byIcon(Icons.add_rounded));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Import statement'));
      await tester.pumpAndSettle();

      expect(find.text('Import page null'), findsOneWidget);
    });
  });

  group('pending import (IMP-017, SCH-001)', () {
    const file = PickedStatementFile(fileName: 'nubank.ofx', content: 'x');

    testWidgets('a file that launched the app opens the import with it', (
      tester,
    ) async {
      setupTestWindow(tester);
      incomingFiles.initialFile = file;
      await coordinator.start();

      await tester.pumpWidget(buildTestableWidget(biometricsEnabled: false));
      await tester.pumpAndSettle();

      expect(find.text('Import page nubank.ofx'), findsOneWidget);
      expect(coordinator.hasPending, isFalse);
    });

    testWidgets('a file shared while the app runs opens the import', (
      tester,
    ) async {
      setupTestWindow(tester);
      await coordinator.start();
      await tester.pumpWidget(buildTestableWidget(biometricsEnabled: false));
      await tester.pumpAndSettle();
      expect(find.textContaining('Import page'), findsNothing);

      incomingFiles.controller.add(file);
      await tester.pumpAndSettle();

      expect(find.text('Import page nubank.ofx'), findsOneWidget);
    });

    testWidgets('a tapped reminder opens the import without a file', (
      tester,
    ) async {
      setupTestWindow(tester);
      when(
        () => mockNotificationService.getLaunchPayload(),
      ).thenAnswer((_) async => NotificationService.importPayload);
      await coordinator.start();

      await tester.pumpWidget(buildTestableWidget(biometricsEnabled: false));
      await tester.pumpAndSettle();

      expect(find.text('Import page null'), findsOneWidget);
    });

    testWidgets('the import waits while the app is locked, then opens', (
      tester,
    ) async {
      setupTestWindow(tester);
      final unlock = Completer<BiometricAuthResult>();
      when(
        () => mockSecurityService.canAuthenticate(),
      ).thenAnswer((_) async => true);
      when(
        () => mockSecurityService.authenticate(),
      ).thenAnswer((_) => unlock.future);
      incomingFiles.initialFile = file;
      await coordinator.start();

      await tester.pumpWidget(buildTestableWidget(biometricsEnabled: true));
      await tester.pump();
      await tester.pump();

      expect(find.byType(BiometricLockOverlay), findsOneWidget);
      expect(find.text('Import page nubank.ofx'), findsNothing);
      expect(coordinator.hasPending, isTrue);

      unlock.complete(BiometricAuthResult.success);
      await tester.pumpAndSettle();

      expect(find.text('Import page nubank.ofx'), findsOneWidget);
    });
  });
}

/// A tab body with its own state, to prove tabs are kept alive.
class _TabProbe extends StatelessWidget {
  final String name;

  const _TabProbe({required this.name});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text('probe $name'),
        if (name == 'transactions') const TextField(),
      ],
    );
  }
}
