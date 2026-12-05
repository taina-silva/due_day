import 'dart:async';

import 'package:due_day/core/l10n/l10n_resolver.dart';
import 'package:due_day/core/services/security_service.dart';
import 'package:due_day/core/settings/settings_event.dart';
import 'package:due_day/core/settings/settings_state.dart';
import 'package:due_day/features/auth/domain/usecases/auth_usecases.dart';
import 'package:due_day/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:due_day/features/auth/presentation/bloc/auth_state.dart';
import 'package:due_day/features/schedule/domain/repositories/import_reminder_settings.dart';
import 'package:due_day/features/schedule/domain/usecases/import_reminder_usecases.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class SettingsBloc extends Bloc<SettingsEvent, SettingsState> {
  final UpdateUser updateUser;
  final AuthBloc authBloc;
  final SecurityService securityService;
  final ImportReminderSettings importReminderSettings;
  final ScheduleImportReminder scheduleImportReminder;
  final CancelImportReminder cancelImportReminder;
  final RequestNotificationPermission requestNotificationPermission;
  late final StreamSubscription _authSubscription;

  SettingsBloc({
    required this.updateUser,
    required this.authBloc,
    required this.securityService,
    required this.importReminderSettings,
    required this.scheduleImportReminder,
    required this.cancelImportReminder,
    required this.requestNotificationPermission,
  }) : super(const SettingsState()) {
    on<ChangeLanguageEvent>(_onChangeLanguage);
    on<ChangeThemeEvent>(_onChangeTheme);
    on<LoadSettingsFromUserEvent>(_onLoadSettingsFromUser);
    on<TogglePushNotificationsEvent>(_onTogglePushNotifications);
    on<ToggleBiometricsEvent>(_onToggleBiometrics);
    on<LoadBiometricsSettingsEvent>(_onLoadBiometricsSettings);
    on<LoadImportReminderEvent>(_onLoadImportReminder);
    on<ToggleImportReminderEvent>(_onToggleImportReminder);
    on<RequestNotificationPermissionOnceEvent>(_onRequestPermissionOnce);

    _authSubscription = authBloc.stream.listen((authState) {
      if (authState is AuthAuthenticated) {
        add(RequestNotificationPermissionOnceEvent());
        add(
          LoadSettingsFromUserEvent(
            themePreference: authState.user.themePreference,
          ),
        );
      }
    });

    // Initial checks
    final authState = authBloc.state;
    if (authState is AuthAuthenticated) {
      add(RequestNotificationPermissionOnceEvent());
      add(
        LoadSettingsFromUserEvent(
          themePreference: authState.user.themePreference,
        ),
      );
    }

    add(LoadBiometricsSettingsEvent());
    add(LoadImportReminderEvent());
  }

  void _onTogglePushNotifications(
    TogglePushNotificationsEvent event,
    Emitter<SettingsState> emit,
  ) {
    emit(state.copyWith(pushNotificationsEnabled: event.enabled));
  }

  Future<void> _onChangeLanguage(
    ChangeLanguageEvent event,
    Emitter<SettingsState> emit,
  ) async {
    emit(state.copyWith(languageCode: event.languageCode));
    // The reminder's texts follow the app language (SCH-001).
    if (state.importReminderEnabled) await _scheduleImportReminder();
  }

  Future<void> _onChangeTheme(
    ChangeThemeEvent event,
    Emitter<SettingsState> emit,
  ) async {
    emit(state.copyWith(themeMode: event.themeMode));

    // Persist to Firestore
    final authState = authBloc.state;
    if (authState is AuthAuthenticated) {
      final updatedUser = authState.user.copyWith(
        themePreference: event.themeMode.name,
      );
      await updateUser(updatedUser);
    }
  }

  void _onLoadSettingsFromUser(
    LoadSettingsFromUserEvent event,
    Emitter<SettingsState> emit,
  ) {
    ThemeMode? themeMode;
    if (event.themePreference != null) {
      themeMode = ThemeMode.values.firstWhere(
        (e) => e.name == event.themePreference,
        orElse: () => ThemeMode.system,
      );
    }

    emit(
      state.copyWith(
        themeMode: themeMode,
        languageCode: event.languagePreference,
      ),
    );
  }

  Future<void> _onToggleBiometrics(
    ToggleBiometricsEvent event,
    Emitter<SettingsState> emit,
  ) async {
    emit(
      state.copyWith(
        isTogglingBiometrics: true,
        clearBiometricsToggleError: true,
      ),
    );

    final canAuthenticate = await securityService.canAuthenticate();
    if (!canAuthenticate) {
      emit(
        state.copyWith(
          isTogglingBiometrics: false,
          biometricsToggleError: BiometricAuthResult.notAvailable,
        ),
      );
      return;
    }

    final result = await securityService.authenticate();
    if (result != BiometricAuthResult.success) {
      emit(
        state.copyWith(
          isTogglingBiometrics: false,
          biometricsToggleError: result,
        ),
      );
      return;
    }

    await securityService.setBiometricsEnabled(event.enabled);
    emit(
      state.copyWith(
        isBiometricsEnabled: event.enabled,
        isTogglingBiometrics: false,
      ),
    );
  }

  Future<void> _onLoadBiometricsSettings(
    LoadBiometricsSettingsEvent event,
    Emitter<SettingsState> emit,
  ) async {
    final isEnabled = await securityService.isBiometricsEnabled();
    emit(state.copyWith(isBiometricsEnabled: isEnabled));
  }

  Future<void> _onLoadImportReminder(
    LoadImportReminderEvent event,
    Emitter<SettingsState> emit,
  ) async {
    final enabled = await importReminderSettings.isEnabled();
    emit(state.copyWith(importReminderEnabled: enabled));
    if (enabled) await _scheduleImportReminder();
  }

  Future<void> _onToggleImportReminder(
    ToggleImportReminderEvent event,
    Emitter<SettingsState> emit,
  ) async {
    emit(state.copyWith(importReminderEnabled: event.enabled));
    await _safely(() => importReminderSettings.setEnabled(event.enabled));

    if (!event.enabled) {
      await _safely(() => cancelImportReminder());
      return;
    }
    // A denied permission leaves the toggle as chosen (SCH-003).
    await _safely(() => requestNotificationPermission());
    await _scheduleImportReminder();
  }

  Future<void> _onRequestPermissionOnce(
    RequestNotificationPermissionOnceEvent event,
    Emitter<SettingsState> emit,
  ) async {
    if (await importReminderSettings.wasPermissionRequested()) return;
    await importReminderSettings.markPermissionRequested();
    await _safely(() => requestNotificationPermission());
  }

  Future<void> _scheduleImportReminder() {
    final l10n = resolveLocalizations(state.languageCode);
    return _safely(
      () => scheduleImportReminder(
        title: l10n.importReminderTitle,
        body: l10n.importReminderBody,
        channelName: l10n.importReminderChannelName,
        channelDescription: l10n.importReminderChannelDescription,
      ),
    );
  }

  /// Notifications are best-effort: a plugin failure must never break
  /// settings.
  Future<void> _safely(Future<void> Function() action) async {
    try {
      await action();
    } catch (_) {
      // Nothing else to do: the reminder is a convenience.
    }
  }

  @override
  Future<void> close() {
    _authSubscription.cancel();
    return super.close();
  }
}
