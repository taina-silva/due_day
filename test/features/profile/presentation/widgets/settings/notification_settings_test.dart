import 'package:bloc_test/bloc_test.dart';
import 'package:due_day/core/l10n/app_localizations.dart';
import 'package:due_day/core/settings/settings_bloc.dart';
import 'package:due_day/core/settings/settings_event.dart';
import 'package:due_day/core/settings/settings_state.dart';
import 'package:due_day/features/profile/presentation/widgets/settings/notification_settings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockSettingsBloc extends MockBloc<SettingsEvent, SettingsState>
    implements SettingsBloc {}

void main() {
  late MockSettingsBloc settingsBloc;

  setUpAll(() => registerFallbackValue(const ToggleImportReminderEvent(true)));

  setUp(() => settingsBloc = MockSettingsBloc());

  Future<void> pump(WidgetTester tester, SettingsState state) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    when(() => settingsBloc.state).thenReturn(state);
    await tester.pumpWidget(
      BlocProvider<SettingsBloc>.value(
        value: settingsBloc,
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: Locale('en'),
          home: Scaffold(body: NotificationSettings()),
        ),
      ),
    );
  }

  Finder reminderSwitch() => find.descendant(
    of: find.byKey(const Key('import_reminder_toggle')),
    matching: find.byType(Switch),
  );

  testWidgets('SET-002: shows the weekly reminder, on by default', (
    tester,
  ) async {
    await pump(tester, const SettingsState());

    expect(
      find.text('Weekly import reminder (Sundays, 19:00)'),
      findsOneWidget,
    );
    expect(tester.widget<Switch>(reminderSwitch()).value, isTrue);
  });

  testWidgets('SET-002: reflects an "off" preference', (tester) async {
    await pump(tester, const SettingsState(importReminderEnabled: false));

    expect(tester.widget<Switch>(reminderSwitch()).value, isFalse);
  });

  testWidgets('SET-002: turning the switch off sends the toggle event', (
    tester,
  ) async {
    await pump(tester, const SettingsState());

    await tester.tap(reminderSwitch());

    verify(
      () => settingsBloc.add(const ToggleImportReminderEvent(false)),
    ).called(1);
  });

  testWidgets('the push alerts switch stays independent', (tester) async {
    await pump(tester, const SettingsState());

    await tester.tap(find.byType(Switch).first);

    verify(
      () => settingsBloc.add(const TogglePushNotificationsEvent(false)),
    ).called(1);
    verifyNever(
      () => settingsBloc.add(any(that: isA<ToggleImportReminderEvent>())),
    );
  });
}
