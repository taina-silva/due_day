import 'dart:async';

import 'package:due_day/core/observability/observability_service.dart';
import 'package:due_day/core/services/statement_file_picker_service.dart';
import 'package:due_day/features/statement_import/domain/entities/picked_statement_file.dart';
import 'package:flutter/services.dart';

/// Receives a statement file the user opened or shared with DueDay
/// (IMP-017). Android only; on other platforms nothing is ever delivered.
abstract class IncomingFileService {
  /// The file that launched the app, if any. Consumed once.
  Future<PickedStatementFile?> getInitialFile();

  /// Files delivered while the app is running.
  Stream<PickedStatementFile> get files;
}

class IncomingFileServiceImpl implements IncomingFileService {
  static const String channelName = 'dueday/incoming_file';

  final ObservabilityService observability;
  final MethodChannel _channel;
  final StreamController<PickedStatementFile> _files =
      StreamController<PickedStatementFile>.broadcast();

  static const String _tag = 'incoming_file';

  IncomingFileServiceImpl({required this.observability, MethodChannel? channel})
    : _channel = channel ?? const MethodChannel(channelName) {
    _channel.setMethodCallHandler((call) async {
      if (call.method != 'onNewFile') return;
      final file = _decode(call.arguments);
      if (file != null) _files.add(file);
    });
  }

  @override
  Stream<PickedStatementFile> get files => _files.stream;

  @override
  Future<PickedStatementFile?> getInitialFile() async {
    try {
      final result = await _channel.invokeMethod<Object?>('getInitialFile');
      return _decode(result);
    } on MissingPluginException {
      return null; // Not Android.
    } catch (e, stackTrace) {
      observability.error(
        'getInitialFile failed',
        tag: _tag,
        error: e,
        stackTrace: stackTrace,
      );
      return null;
    }
  }

  PickedStatementFile? _decode(Object? raw) {
    if (raw is! Map) return null;
    final bytes = raw['bytes'];
    if (bytes is! List) return null;
    return PickedStatementFile(
      fileName: (raw['name'] as String?) ?? '',
      content: decodeStatementBytes(bytes.cast<int>()),
    );
  }
}
