import 'dart:async';

import 'package:due_day/core/services/incoming_file_service.dart';
import 'package:due_day/core/services/notification_service.dart';
import 'package:due_day/features/statement_import/domain/entities/picked_statement_file.dart';
import 'package:flutter/foundation.dart';

/// A request to open the import screen, optionally with a file already read.
class PendingImport {
  final PickedStatementFile? file;

  const PendingImport({this.file});
}

/// Collects "open the import" requests (a statement opened or shared with
/// the app, or a tapped weekly reminder) and holds them until the main
/// shell is on screen, i.e. the user is signed in and the app unlocked
/// (IMP-017, SCH-001). The shell consumes them via [take].
class PendingImportCoordinator extends ChangeNotifier {
  final NotificationService notificationService;
  final IncomingFileService incomingFileService;

  PendingImport? _pending;
  final List<StreamSubscription<Object?>> _subscriptions = [];

  PendingImportCoordinator({
    required this.notificationService,
    required this.incomingFileService,
  });

  bool get hasPending => _pending != null;

  /// Reads what launched the app and starts listening for the rest.
  Future<void> start() async {
    final file = await incomingFileService.getInitialFile();
    if (file != null) {
      _set(PendingImport(file: file));
    } else {
      final payload = await notificationService.getLaunchPayload();
      if (payload == NotificationService.importPayload) {
        _set(const PendingImport());
      }
    }

    _subscriptions
      ..add(
        incomingFileService.files.listen((f) => _set(PendingImport(file: f))),
      )
      ..add(
        notificationService.payloads.listen((payload) {
          if (payload == NotificationService.importPayload) {
            _set(const PendingImport());
          }
        }),
      );
  }

  /// Returns the pending request and clears it.
  PendingImport? take() {
    final pending = _pending;
    _pending = null;
    return pending;
  }

  void _set(PendingImport pending) {
    _pending = pending;
    notifyListeners();
  }

  @override
  void dispose() {
    for (final subscription in _subscriptions) {
      subscription.cancel();
    }
    super.dispose();
  }
}
