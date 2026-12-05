import 'package:bloc_test/bloc_test.dart';
import 'package:due_day/core/services/security_service.dart';
import 'package:due_day/core/settings/settings_bloc.dart';
import 'package:due_day/core/settings/settings_event.dart';
import 'package:due_day/core/settings/settings_state.dart';
import 'package:due_day/features/auth/presentation/bloc/auth_state.dart';
import 'package:due_day/features/schedule/domain/repositories/import_reminder_settings.dart';
import 'package:due_day/features/schedule/domain/usecases/import_reminder_usecases.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../features/auth/helpers/auth_test_helpers.dart';

class MockSecurityService extends Mock implements SecurityService {}

class MockImportReminderSettings extends Mock
    implements ImportReminderSettings {}

class MockScheduleImportReminder extends Mock
    implements ScheduleImportReminder {}

class MockCancelImportReminder extends Mock implements CancelImportReminder {}

class MockRequestNotificationPermission extends Mock
    implements RequestNotificationPermission {}

void main() {
  late MockUpdateUser mockUpdateUser;
  late MockAuthBloc mockAuthBloc;
  late MockSecurityService mockSecurityService;
  late MockImportReminderSettings reminderSettings;
  late MockScheduleImportReminder scheduleReminder;
  late MockCancelImportReminder cancelReminder;
  late MockRequestNotificationPermission requestPermission;

  setUp(() {
    mockUpdateUser = MockUpdateUser();
    mockAuthBloc = MockAuthBloc();
    mockSecurityService = MockSecurityService();
    reminderSettings = MockImportReminderSettings();
    scheduleReminder = MockScheduleImportReminder();
    cancelReminder = MockCancelImportReminder();
    requestPermission = MockRequestNotificationPermission();

    when(() => reminderSettings.isEnabled()).thenAnswer((_) async => true);
    when(() => reminderSettings.setEnabled(any())).thenAnswer((_) async {});
    when(
      () => reminderSettings.wasPermissionRequested(),
    ).thenAnswer((_) async => false);
    when(
      () => reminderSettings.markPermissionRequested(),
    ).thenAnswer((_) async {});
    when(
      () => scheduleReminder(
        title: any(named: 'title'),
        body: any(named: 'body'),
        channelName: any(named: 'channelName'),
        channelDescription: any(named: 'channelDescription'),
      ),
    ).thenAnswer((_) async {});
    when(() => cancelReminder()).thenAnswer((_) async {});
    when(() => requestPermission()).thenAnswer((_) async => true);

    when(() => mockAuthBloc.state).thenReturn(AuthUnauthenticated());
    when(() => mockAuthBloc.stream).thenAnswer((_) => const Stream.empty());
    when(
      () => mockSecurityService.isBiometricsEnabled(),
    ).thenAnswer((_) async => false);
  });

  SettingsBloc buildBloc() {
    return SettingsBloc(
      updateUser: mockUpdateUser,
      authBloc: mockAuthBloc,
      securityService: mockSecurityService,
      importReminderSettings: reminderSettings,
      scheduleImportReminder: scheduleReminder,
      cancelImportReminder: cancelReminder,
      requestNotificationPermission: requestPermission,
    );
  }

  void verifyScheduled(int times) => verify(
    () => scheduleReminder(
      title: any(named: 'title'),
      body: any(named: 'body'),
      channelName: any(named: 'channelName'),
      channelDescription: any(named: 'channelDescription'),
    ),
  ).called(times);

  test(
    'given SettingsBloc is created then it loads the persisted biometric preference',
    () async {
      when(
        () => mockSecurityService.isBiometricsEnabled(),
      ).thenAnswer((_) async => true);

      final bloc = buildBloc();
      await Future<void>.delayed(Duration.zero);

      expect(bloc.state.isBiometricsEnabled, isTrue);
      await bloc.close();
    },
  );

  group('ToggleBiometricsEvent', () {
    blocTest<SettingsBloc, SettingsState>(
      'given device supports biometrics and user authenticates then persist the preference and emit enabled state',
      build: () {
        when(
          () => mockSecurityService.canAuthenticate(),
        ).thenAnswer((_) async => true);
        when(
          () => mockSecurityService.authenticate(),
        ).thenAnswer((_) async => BiometricAuthResult.success);
        when(
          () => mockSecurityService.setBiometricsEnabled(true),
        ).thenAnswer((_) async {});
        return buildBloc();
      },
      // Normalizes the bloc's initial-emission quirk so the constructor's own
      // LoadBiometricsSettingsEvent (fired on startup) doesn't leak into the
      // states asserted below.
      seed: () => const SettingsState(),
      act: (bloc) => bloc.add(const ToggleBiometricsEvent(true)),
      expect: () => [
        const SettingsState(isTogglingBiometrics: true),
        const SettingsState(isBiometricsEnabled: true),
      ],
      verify: (_) {
        verify(() => mockSecurityService.setBiometricsEnabled(true)).called(1);
      },
    );

    blocTest<SettingsBloc, SettingsState>(
      'given device supports biometrics and user authenticates then persist the preference and emit disabled state',
      seed: () => const SettingsState(isBiometricsEnabled: true),
      build: () {
        // Aligns the constructor's own LoadBiometricsSettingsEvent result with
        // the seeded state, so its concurrent emission is a no-op (equal
        // states are deduped by Bloc) instead of racing with the toggle flow.
        when(
          () => mockSecurityService.isBiometricsEnabled(),
        ).thenAnswer((_) async => true);
        when(
          () => mockSecurityService.canAuthenticate(),
        ).thenAnswer((_) async => true);
        when(
          () => mockSecurityService.authenticate(),
        ).thenAnswer((_) async => BiometricAuthResult.success);
        when(
          () => mockSecurityService.setBiometricsEnabled(false),
        ).thenAnswer((_) async {});
        return buildBloc();
      },
      act: (bloc) => bloc.add(const ToggleBiometricsEvent(false)),
      expect: () => [
        const SettingsState(
          isBiometricsEnabled: true,
          isTogglingBiometrics: true,
        ),
        const SettingsState(isBiometricsEnabled: false),
      ],
      verify: (_) {
        verify(() => mockSecurityService.setBiometricsEnabled(false)).called(1);
      },
    );

    blocTest<SettingsBloc, SettingsState>(
      'given device does not support biometrics then emit a notAvailable error and never persist',
      seed: () => const SettingsState(),
      build: () {
        when(
          () => mockSecurityService.canAuthenticate(),
        ).thenAnswer((_) async => false);
        return buildBloc();
      },
      act: (bloc) => bloc.add(const ToggleBiometricsEvent(true)),
      expect: () => [
        const SettingsState(isTogglingBiometrics: true),
        const SettingsState(
          biometricsToggleError: BiometricAuthResult.notAvailable,
        ),
      ],
      verify: (_) {
        verifyNever(() => mockSecurityService.setBiometricsEnabled(any()));
      },
    );

    blocTest<SettingsBloc, SettingsState>(
      'given user fails biometric authentication then emit the failure result and never persist',
      seed: () => const SettingsState(),
      build: () {
        when(
          () => mockSecurityService.canAuthenticate(),
        ).thenAnswer((_) async => true);
        when(
          () => mockSecurityService.authenticate(),
        ).thenAnswer((_) async => BiometricAuthResult.lockedOut);
        return buildBloc();
      },
      act: (bloc) => bloc.add(const ToggleBiometricsEvent(true)),
      expect: () => [
        const SettingsState(isTogglingBiometrics: true),
        const SettingsState(
          biometricsToggleError: BiometricAuthResult.lockedOut,
        ),
      ],
      verify: (_) {
        verifyNever(() => mockSecurityService.setBiometricsEnabled(any()));
      },
    );
  });

  group('LoadBiometricsSettingsEvent', () {
    blocTest<SettingsBloc, SettingsState>(
      'given secure storage has biometrics enabled then emit enabled state',
      build: () {
        when(
          () => mockSecurityService.isBiometricsEnabled(),
        ).thenAnswer((_) async => true);
        return buildBloc();
      },
      act: (bloc) => bloc.add(LoadBiometricsSettingsEvent()),
      expect: () => [const SettingsState(isBiometricsEnabled: true)],
    );

    blocTest<SettingsBloc, SettingsState>(
      'given secure storage read fails then keep biometrics disabled',
      build: () {
        when(
          () => mockSecurityService.isBiometricsEnabled(),
        ).thenAnswer((_) async => false);
        return buildBloc();
      },
      seed: () => const SettingsState(),
      act: (bloc) => bloc.add(LoadBiometricsSettingsEvent()),
      expect: () => <SettingsState>[],
    );
  });

  group('weekly import reminder', () {
    test(
      'SCH-001: enabled (default) schedules the reminder on start',
      () async {
        final bloc = buildBloc();
        await Future<void>.delayed(Duration.zero);

        expect(bloc.state.importReminderEnabled, isTrue);
        verifyScheduled(1);
        await bloc.close();
      },
    );

    test('SET-002: a stored "off" shows off and schedules nothing', () async {
      when(() => reminderSettings.isEnabled()).thenAnswer((_) async => false);

      final bloc = buildBloc();
      await Future<void>.delayed(Duration.zero);

      expect(bloc.state.importReminderEnabled, isFalse);
      verifyNever(
        () => scheduleReminder(
          title: any(named: 'title'),
          body: any(named: 'body'),
          channelName: any(named: 'channelName'),
          channelDescription: any(named: 'channelDescription'),
        ),
      );
      await bloc.close();
    });

    test(
      'SET-002: turning it off persists, cancels and keeps it off',
      () async {
        final bloc = buildBloc();
        await Future<void>.delayed(Duration.zero);

        bloc.add(const ToggleImportReminderEvent(false));
        await Future<void>.delayed(Duration.zero);

        expect(bloc.state.importReminderEnabled, isFalse);
        verify(() => reminderSettings.setEnabled(false)).called(1);
        verify(() => cancelReminder()).called(1);
        await bloc.close();
      },
    );

    test('SCH-003: turning it on asks for permission and schedules', () async {
      when(() => reminderSettings.isEnabled()).thenAnswer((_) async => false);
      final bloc = buildBloc();
      await Future<void>.delayed(Duration.zero);

      bloc.add(const ToggleImportReminderEvent(true));
      await Future<void>.delayed(Duration.zero);

      expect(bloc.state.importReminderEnabled, isTrue);
      verify(() => reminderSettings.setEnabled(true)).called(1);
      verify(() => requestPermission()).called(1);
      verifyScheduled(1);
      await bloc.close();
    });

    test(
      'SCH-003: a denied or failing permission leaves the toggle on',
      () async {
        when(() => reminderSettings.isEnabled()).thenAnswer((_) async => false);
        when(() => requestPermission()).thenThrow(Exception('denied'));
        final bloc = buildBloc();
        await Future<void>.delayed(Duration.zero);

        bloc.add(const ToggleImportReminderEvent(true));
        await Future<void>.delayed(Duration.zero);

        expect(bloc.state.importReminderEnabled, isTrue);
        await bloc.close();
      },
    );

    test(
      'SCH-001: changing the language reschedules in the new language',
      () async {
        final bloc = buildBloc();
        await Future<void>.delayed(Duration.zero);

        bloc.add(const ChangeLanguageEvent('en'));
        await Future<void>.delayed(Duration.zero);

        // Once on start and once for the new language.
        verifyScheduled(2);
        await bloc.close();
      },
    );

    test(
      'SCH-001: changing the language while off schedules nothing',
      () async {
        when(() => reminderSettings.isEnabled()).thenAnswer((_) async => false);
        final bloc = buildBloc();
        await Future<void>.delayed(Duration.zero);

        bloc.add(const ChangeLanguageEvent('en'));
        await Future<void>.delayed(Duration.zero);

        verifyNever(
          () => scheduleReminder(
            title: any(named: 'title'),
            body: any(named: 'body'),
            channelName: any(named: 'channelName'),
            channelDescription: any(named: 'channelDescription'),
          ),
        );
        await bloc.close();
      },
    );

    test('SCH-003: the permission is requested once after sign-in', () async {
      final bloc = buildBloc();
      await Future<void>.delayed(Duration.zero);

      bloc.add(RequestNotificationPermissionOnceEvent());
      await Future<void>.delayed(Duration.zero);

      verify(() => reminderSettings.markPermissionRequested()).called(1);
      verify(() => requestPermission()).called(1);
      await bloc.close();
    });

    test(
      'SCH-003: an already requested permission is not asked again',
      () async {
        when(
          () => reminderSettings.wasPermissionRequested(),
        ).thenAnswer((_) async => true);
        final bloc = buildBloc();
        await Future<void>.delayed(Duration.zero);

        bloc.add(RequestNotificationPermissionOnceEvent());
        await Future<void>.delayed(Duration.zero);

        verifyNever(() => requestPermission());
        await bloc.close();
      },
    );
  });
}
