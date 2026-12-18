import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:suuuperxo/features/ads/interstitial_controller.dart';
import 'package:suuuperxo/features/ads/presentation/widgets/ad_banner_frame.dart';

Widget _frame({required bool ready, required ValueNotifier<BannerPlacement> placement}) => ProviderScope(
  overrides: [
    bannerAdsReadyProvider.overrideWith((ref) async => ready),
    bannerUnitIdProvider.overrideWithValue('unit'),
  ],
  child: MaterialApp(
    home: MediaQuery(
      data: const MediaQueryData(size: Size(400, 800), padding: EdgeInsets.only(top: 47, bottom: 34)),
      child: ValueListenableBuilder(
        valueListenable: placement,
        builder: (context, where, _) => AdBannerFrame(placement: where, child: const _Counter()),
      ),
    ),
  ),
);

class _Counter extends StatefulWidget {
  const _Counter();

  @override
  State<_Counter> createState() => _CounterState();
}

class _CounterState extends State<_Counter> {
  int taps = 0;

  @override
  Widget build(BuildContext context) {
    final padding = MediaQuery.paddingOf(context);
    return TextButton(
      onPressed: () => setState(() => taps++),
      child: Text('taps $taps, top ${padding.top}, bottom ${padding.bottom}'),
    );
  }
}

/// Reads the method name, and the `adId` of a `loadBannerAd` call. The plugin's own codec is private, but `adId` is the first entry of
/// the arguments, and every value before it is a plain string or int.
class _AdCallReader extends StandardMessageCodec {
  (String method, int? adId) read(ByteData message) {
    final buffer = ReadBuffer(message);
    final method = readValue(buffer)! as String;
    if (method != 'loadBannerAd') return (method, null);
    buffer.getUint8(); // the map tag
    readSize(buffer);
    readValue(buffer); // 'adId'
    return (method, readValue(buffer)! as int);
  }
}

/// Stands in for the AdMob plugin: every call succeeds, and [loaded] lets a test say "this ad finished loading".
class _FakeAdPlugin {
  _FakeAdPlugin(WidgetTester tester) : _messenger = tester.binding.defaultBinaryMessenger {
    _messenger.setMockMessageHandler(_channel, (message) async {
      if (_AdCallReader().read(message!) case ('loadBannerAd', final int id)) loads.add(id);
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

  /// The id of every banner the app asked to load, in order.
  final loads = <int>[];

  Future<void> loaded(int adId) => _messenger.handlePlatformMessage(
    _channel,
    const StandardMethodCodec().encodeMethodCall(MethodCall('onAdEvent', {'adId': adId, 'eventName': 'onAdLoaded'})),
    (_) {},
  );
}

final _adsAllowed = NotifierProvider<_Flag, bool>(_Flag.new);

class _Flag extends Notifier<bool> {
  @override
  bool build() => true;
  void set({required bool value}) => state = value;
}

void main() {
  testWidgets('without consent nothing is reserved and the screen keeps its safe area', (tester) async {
    await tester.pumpWidget(_frame(ready: false, placement: ValueNotifier(BannerPlacement.top)));
    await tester.pumpAndSettle();
    expect(find.text('taps 0, top 47.0, bottom 34.0'), findsOneWidget);
    expect(find.byType(AdWidget), findsNothing);
  });

  testWidgets('moving the banner between top, bottom and off never resets the screen under it', (tester) async {
    final placement = ValueNotifier(BannerPlacement.top);
    await tester.pumpWidget(_frame(ready: false, placement: placement));
    await tester.tap(find.byType(TextButton));
    await tester.pump();
    for (final next in [BannerPlacement.bottom, BannerPlacement.none, BannerPlacement.top]) {
      placement.value = next;
      await tester.pump();
    }
    expect(find.text('taps 1, top 47.0, bottom 34.0'), findsOneWidget);
  });

  testWidgets('ads turned off and on again load a fresh banner instead of showing the disposed one', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    final plugin = _FakeAdPlugin(tester);
    final container = ProviderContainer(
      overrides: [
        bannerAdsReadyProvider.overrideWith((ref) async => ref.watch(_adsAllowed)),
        bannerUnitIdProvider.overrideWithValue('unit'),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(
          home: AdBannerFrame(placement: BannerPlacement.top, child: SizedBox.expand()),
        ),
      ),
    );
    Future<void> settle() async {
      await tester.pump();
      await tester.pump();
    }

    // Purchase then refund, twice: each time ads come back, the old ad is gone and a new one must be asked for.
    for (var round = 0; round < 2; round++) {
      await settle();
      expect(plugin.loads, hasLength(round + 1), reason: 'a banner is requested when ads are allowed');
      await plugin.loaded(plugin.loads.last);
      await settle();
      expect(find.byType(AdWidget), findsOneWidget);
      expect(tester.takeException(), isNull);

      container.read(_adsAllowed.notifier).set(value: false);
      await settle();
      expect(find.byType(AdWidget), findsNothing);

      container.read(_adsAllowed.notifier).set(value: true);
      await settle();
      expect(tester.takeException(), isNull, reason: 'the disposed ad must not be put back on screen');
      expect(find.byType(AdWidget), findsNothing, reason: 'nothing shows until the fresh banner has loaded');
    }
  });
}
