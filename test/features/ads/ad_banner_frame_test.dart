import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:suuuperxo/features/ads/interstitial_controller.dart';
import 'package:suuuperxo/features/ads/presentation/widgets/ad_banner_frame.dart';

import 'fake_ad_plugin.dart';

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

  testWidgets('a loaded banner moves between top, bottom and off, and never resets the screen under it', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    final plugin = FakeAdPlugin(tester);
    final placement = ValueNotifier(BannerPlacement.top);
    await tester.pumpWidget(_frame(ready: true, placement: placement));
    await tester.tap(find.byType(TextButton));
    await tester.pumpAndSettle();
    expect(find.text('taps 1, top 47.0, bottom 34.0'), findsOneWidget, reason: 'nothing is reserved before it loads');

    await plugin.loaded(plugin.loads.single);
    await tester.pumpAndSettle();
    // The frame hands the banner's room on as padding: 4 + 50 + 8 on top of the safe area, or 8 + 50 + 24 below.
    expect(find.text('taps 1, top 109.0, bottom 34.0'), findsOneWidget);
    final ad = tester.widget<AdWidget>(find.byType(AdWidget)).ad;

    for (final (next, padding) in [
      (BannerPlacement.bottom, 'top 47.0, bottom 116.0'),
      (BannerPlacement.none, 'top 47.0, bottom 34.0'),
      (BannerPlacement.top, 'top 109.0, bottom 34.0'),
    ]) {
      placement.value = next;
      await tester.pump();
      expect(find.byType(AdWidget), findsNothing, reason: 'it waits out the page transition');
      expect(find.text('taps 1, $padding'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump();
      if (next != BannerPlacement.none) expect(tester.widget<AdWidget>(find.byType(AdWidget)).ad, same(ad));
    }
    expect(plugin.loads, hasLength(1), reason: 'the same ad all along');
    expect(tester.takeException(), isNull);
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('ads turned off and on again load a fresh banner instead of showing the disposed one', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    final plugin = FakeAdPlugin(tester);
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
