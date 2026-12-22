import 'package:dhizuku_flutter/api.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('com.rosan.dhizuku/bridge');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  test('normalizes permission request maps from the platform codec', () async {
    messenger.setMockMethodCallHandler(channel, (call) async => {
      'screen': 'permission',
      'request': <Object?, Object?>{'requestId': 7, 'packageName': 'example'},
    });

    final data = await DhizukuApi.getInitialData();
    final request = data['request'] as Map<String, dynamic>;
    expect(request['requestId'], 7);
    expect(request['packageName'], 'example');
  });

  test('reports whether activation cancellation was accepted', () async {
    messenger.setMockMethodCallHandler(channel, (call) async {
      expect(call.method, 'cancelActivation');
      return false;
    });
    expect(await DhizukuApi.cancelActivation(), isFalse);
  });
}
