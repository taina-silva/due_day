import 'dart:convert';

import 'package:due_day/core/observability/observability_service.dart';
import 'package:due_day/core/services/incoming_file_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel(IncomingFileServiceImpl.channelName);
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  late IncomingFileServiceImpl service;

  setUp(() {
    service = IncomingFileServiceImpl(
      observability: ObservabilityServiceImpl(sinks: const []),
    );
  });

  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  Map<String, Object?> payload(String name, List<int> bytes) => {
    'name': name,
    'bytes': Uint8List.fromList(bytes),
  };

  test('IMP-017: the launch file is decoded', () async {
    messenger.setMockMethodCallHandler(channel, (call) async {
      expect(call.method, 'getInitialFile');
      return payload('nubank.csv', utf8.encode('date,title,amount'));
    });

    final file = await service.getInitialFile();

    expect(file?.fileName, 'nubank.csv');
    expect(file?.content, 'date,title,amount');
  });

  test('IMP-002: a Latin-1 file is decoded like the picker does', () async {
    messenger.setMockMethodCallHandler(
      channel,
      (call) async => payload('a.csv', latin1.encode('Descrição')),
    );

    expect((await service.getInitialFile())?.content, 'Descrição');
  });

  test('no launch file returns null', () async {
    messenger.setMockMethodCallHandler(channel, (call) async => null);

    expect(await service.getInitialFile(), isNull);
  });

  test('a malformed answer returns null', () async {
    messenger.setMockMethodCallHandler(
      channel,
      (call) async => {'name': 'x'}, // no bytes
    );

    expect(await service.getInitialFile(), isNull);
  });

  test('without a native side (not Android) it returns null', () async {
    messenger.setMockMethodCallHandler(channel, null);

    expect(await service.getInitialFile(), isNull);
  });

  test('IMP-017: a file delivered while running reaches the stream', () async {
    final received = service.files.first;

    await messenger.handlePlatformMessage(
      channel.name,
      channel.codec.encodeMethodCall(
        MethodCall('onNewFile', payload('shared.ofx', utf8.encode('<OFX>'))),
      ),
      (_) {},
    );

    final file = await received;
    expect(file.fileName, 'shared.ofx');
    expect(file.content, '<OFX>');
  });
}
