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
}
