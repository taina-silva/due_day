import 'package:bloc_test/bloc_test.dart';
import 'package:due_day/core/injection/injection_container.dart';
import 'package:due_day/core/l10n/app_localizations.dart';
import 'package:due_day/core/services/security_service.dart';
import 'package:due_day/core/settings/settings_bloc.dart';
import 'package:due_day/core/settings/settings_event.dart';
import 'package:due_day/core/settings/settings_state.dart';
import 'package:due_day/features/auth/domain/entities/user_entity.dart';
import 'package:due_day/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:due_day/features/auth/presentation/bloc/auth_state.dart';
import 'package:due_day/features/profile/presentation/bloc/user_data_action_bloc.dart';
import 'package:due_day/features/profile/presentation/bloc/user_data_action_event.dart';
import 'package:due_day/features/profile/presentation/bloc/user_data_action_state.dart';
import 'package:due_day/features/profile/presentation/pages/settings_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

import '../../../auth/helpers/auth_test_helpers.dart';

class MockSettingsBloc extends MockBloc<SettingsEvent, SettingsState>
    implements SettingsBloc {}

class MockSecurityService extends Mock implements SecurityService {}

class MockUserDataActionBloc
    extends MockBloc<UserDataActionEvent, UserDataActionState>
    implements UserDataActionBloc {}

void main() {
  late MockAuthBloc mockAuthBloc;
  late MockSettingsBloc mockSettingsBloc;
  late MockSecurityService mockSecurityService;
  late MockUserDataActionBloc mockUserDataActionBloc;

  setUp(() {
    mockUserDataActionBloc = MockUserDataActionBloc();
    when(
      () => mockUserDataActionBloc.state,
    ).thenReturn(const UserDataActionInitial());
    mockAuthBloc = MockAuthBloc();
    mockSettingsBloc = MockSettingsBloc();
    mockSecurityService = MockSecurityService();

    // Setup default states. Uses a user without a photoUrl so ProfileAvatar
    // falls back to rendering initials instead of attempting a real network
    // image load (UserEntity.copyWith can't null out a non-null field).
    final userWithoutPhoto = UserEntity(
      uid: tUserEntity.uid,
      email: tUserEntity.email,
      name: tUserEntity.name,
      createdAt: tUserEntity.createdAt,
      themePreference: tUserEntity.themePreference,
    );
    when(
      () => mockAuthBloc.state,
    ).thenReturn(AuthAuthenticated(user: userWithoutPhoto));
    when(() => mockAuthBloc.stream).thenAnswer((_) => const Stream.empty());

    when(() => mockSettingsBloc.state).thenReturn(
      const SettingsState(
        languageCode: 'en',
        themeMode: ThemeMode.system,
        pushNotificationsEnabled: true,
        isBiometricsEnabled: false,
      ),
    );
    when(() => mockSettingsBloc.stream).thenAnswer((_) => const Stream.empty());

    // Register mocks in service locator
    sl.reset();
    sl.registerLazySingleton<SecurityService>(() => mockSecurityService);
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
    required Widget child,
    required GoRouter router,
  }) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<AuthBloc>.value(value: mockAuthBloc),
        BlocProvider<SettingsBloc>.value(value: mockSettingsBloc),
        BlocProvider<UserDataActionBloc>.value(value: mockUserDataActionBloc),
      ],
      child: MaterialApp.router(
        routerConfig: router,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('en'),
      ),
    );
  }

  Future<GoRouter> pumpSettings(WidgetTester tester) async {
    setupTestWindow(tester);

    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(path: '/', builder: (context, state) => const SettingsPage()),
        GoRoute(
          path: '/settings/accounts',
          builder: (context, state) =>
              const Scaffold(body: Text('accounts page')),
        ),
        GoRoute(
          path: '/settings/categories',
          builder: (context, state) =>
              const Scaffold(body: Text('categories page')),
        ),
      ],
    );

    await tester.pumpWidget(
      buildTestableWidget(child: const SettingsPage(), router: router),
    );
    await tester.pumpAndSettle();
    return router;
  }

  group('SettingsPage Widget Tests', () {
    testWidgets(
      'given SettingsPage loaded when authenticated then render user profile '
      'details',
      (tester) async {
        await pumpSettings(tester);

        // Verify user initials, name, and email
        expect(find.text('TU'), findsOneWidget); // Initials of "Test User"
        expect(find.text('Test User'), findsOneWidget);
        expect(find.text('test@example.com'), findsOneWidget);

        // Verify that Settings sections are displayed
        expect(find.text('Language'), findsOneWidget);
        expect(find.text('Theme'), findsOneWidget);
        expect(find.text('Notifications'), findsOneWidget);
        expect(find.text('Biometric Security'), findsOneWidget);

        // Verify actions
        expect(find.text('Log Out'), findsOneWidget);
        expect(find.text('Delete all my data'), findsOneWidget);
      },
    );

    testWidgets('SET-003: sections appear in the specified order', (
      tester,
    ) async {
      await pumpSettings(tester);

      double top(String text) => tester.getTopLeft(find.text(text)).dy;

      final order = [
        top('Test User'),
        top('My Accounts'),
        top('Categories'),
        top('Notifications'),
        top('Theme'),
        top('Language'),
        top('Biometric Security'),
        top('Delete all my data'),
        top('Log Out'),
      ];
      expect(order, orderedEquals([...order]..sort()));
      expect(find.text('Settings'), findsOneWidget);
    });

    testWidgets('NAV-003: Accounts opens the accounts sub-page', (
      tester,
    ) async {
      await pumpSettings(tester);

      await tester.tap(find.text('My Accounts'));
      await tester.pumpAndSettle();

      expect(find.text('accounts page'), findsOneWidget);
    });

    testWidgets('NAV-003: Categories opens the categories sub-page', (
      tester,
    ) async {
      await pumpSettings(tester);

      await tester.tap(find.text('Categories'));
      await tester.pumpAndSettle();

      expect(find.text('categories page'), findsOneWidget);
    });
  });
}
