import 'dart:typed_data';
import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:life/core/store.dart';
import 'package:timezone/data/latest_all.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  initializeTimeZones();
  testWidgets('Android Keystore and Drift survive reopening', (tester) async {
    final a = await Life.open();
    final value = DateTime.now().microsecondsSinceEpoch;
    await a.commit((x) => x['probe'] = value);
    await a.vault!.close();
    final b = await Life.open();
    expect(b.data['probe'], value);
    await b.commit((x) => x.remove('probe'));
    await b.vault!.close();
  });

  testWidgets('Android authenticated encryption rejects tampering', (t) async {
    const probe = 'offline • বাংলা • العربية';
    final first = (await native.invokeMethod<Uint8List>('seal', probe))!;
    final second = (await native.invokeMethod<Uint8List>('seal', probe))!;
    expect(first, isNot(orderedEquals(second)));
    expect(await native.invokeMethod<String>('open', first), probe);
    final tampered = Uint8List.fromList(first);
    tampered.last ^= 1;
    await expectLater(
      native.invokeMethod<String>('open', tampered),
      throwsA(isA<PlatformException>()),
    );
  });
  testWidgets('Android alarm status does not request permissions', (t) async {
    expect(await native.invokeMethod<bool>('alarmAccess'), isA<bool>());
    expect(await native.invokeMethod<bool>('diagnose', 0), isA<bool>());
  });
  testWidgets('Widget preference round-trip restores prior value', (t) async {
    final prior = (await native.invokeMethod<bool>('widgetDate'))!;
    try {
      await native.invokeMethod('setWidgetDate', !prior);
      expect(await native.invokeMethod<bool>('widgetDate'), !prior);
    } finally {
      await native.invokeMethod('setWidgetDate', prior);
    }
  });
  testWidgets('Guardian digest is deterministic and salted', (t) async {
    Future<String?> derive(String salt) => native.invokeMethod<String>(
      'pinDigest',
      {'pin': '123456', 'salt': salt},
    );
    final digest = await derive('probe-1');
    expect(digest, isNotNull);
    expect(await derive('probe-1'), digest);
    expect(await derive('probe-2'), isNot(digest));
  });
}
