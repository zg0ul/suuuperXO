import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Reads the method name, and the `adId` of a load call. The plugin's own codec is private, but `adId` is the first entry of
/// the arguments, and every value before it is a plain string or int.
class _AdCallReader extends StandardMessageCodec {
  (String method, int? adId) read(ByteData message) {
    final buffer = ReadBuffer(message);
    final method = readValue(buffer)! as String;
    if (!method.startsWith('load')) return (method, null);
    buffer.getUint8(); // the map tag
    readSize(buffer);
    readValue(buffer); // 'adId'
    return (method, readValue(buffer)! as int);
  }
}

/// Stands in for the AdMob plugin: every call succeeds, and [loaded] lets a test say "this ad finished loading".
class FakeAdPlugin {
  FakeAdPlugin(WidgetTester tester) : _messenger = tester.binding.defaultBinaryMessenger {
    _messenger.setMockMessageHandler(_channel, (message) async {
      if (_AdCallReader().read(message!) case (_, final int id)) loads.add(id);
      return const StandardMethodCodec().encodeSuccessEnvelope(null);
    });
    // The ad itself is a native view; nothing here renders it.
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform_views, (_) async => null);
    addTearDown(() {
      _messenger.setMockMessageHandler(_channel, null);
      _messenger.setMockMethodCallHandler(SystemChannels.platform_views, null);
    });
  }

  static const _channel = 'plugins.flutter.io/google_mobile_ads';
  final TestDefaultBinaryMessenger _messenger;

  /// The id of every ad the app asked to load, in order.
  final loads = <int>[];

  Future<void> loaded(int adId) => _event(adId, 'onAdLoaded');

  /// AdMob reporting what an ad view earned. Precision 1 is "estimated".
  Future<void> paid(int adId, {required int micros}) =>
      _event(adId, 'onPaidEvent', {'valueMicros': micros, 'precision': 1, 'currencyCode': 'USD'});

  Future<void> _event(int adId, String name, [Map<String, Object> details = const {}]) =>
      _messenger.handlePlatformMessage(
        _channel,
        const StandardMethodCodec().encodeMethodCall(
          MethodCall('onAdEvent', {'adId': adId, 'eventName': name, ...details}),
        ),
        (_) {},
      );
}
