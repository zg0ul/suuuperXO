import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:suuuperxo/l10n/l10n.dart';

void main() {
  testWidgets('app delegates resolve plural copy and format numbers', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) {
            final l10n = context.l10n;
            return Column(
              children: [
                Text(l10n.playerNumber(2)),
                Text(l10n.matchDuration(1)),
                Text(l10n.matchDuration(12)),
                Text(l10n.countValue(1240)),
              ],
            );
          },
        ),
      ),
    );

    expect(find.text('Player 2'), findsOneWidget);
    expect(find.text('in 1 turn'), findsOneWidget);
    expect(find.text('in 12 turns'), findsOneWidget);
    expect(find.text('1,240'), findsOneWidget);
  });
}
