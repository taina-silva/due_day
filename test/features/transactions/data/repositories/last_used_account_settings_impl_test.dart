import 'package:due_day/features/transactions/data/repositories/last_used_account_settings_impl.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:mocktail/mocktail.dart';

class MockBox extends Mock implements Box<dynamic> {}

void main() {
  late MockBox box;
  late LastUsedAccountSettingsImpl settings;

  setUp(() {
    box = MockBox();
    settings = LastUsedAccountSettingsImpl(box);
  });

  test('TRX-012: nothing saved reads as null', () async {
    when(() => box.get(LastUsedAccountSettingsImpl.key)).thenReturn(null);

    expect(await settings.get(), isNull);
  });

  test('TRX-012: the saved account id is read back', () async {
    when(() => box.get(LastUsedAccountSettingsImpl.key)).thenReturn('acc-1');

    expect(await settings.get(), 'acc-1');
  });

  test('TRX-012: set stores the id under the key', () async {
    when(
      () => box.put(any<dynamic>(), any<dynamic>()),
    ).thenAnswer((_) async {});

    await settings.set('acc-2');

    verify(() => box.put(LastUsedAccountSettingsImpl.key, 'acc-2')).called(1);
  });

  test('TRX-012: a storage failure never breaks the form', () async {
    when(() => box.get(any<dynamic>())).thenThrow(Exception('disk'));
    when(
      () => box.put(any<dynamic>(), any<dynamic>()),
    ).thenThrow(Exception('disk'));

    expect(await settings.get(), isNull);
    await settings.set('acc-3');
  });
}
