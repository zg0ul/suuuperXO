import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:suuuperxo/features/rooms/domain/invite_link.dart';

void main() {
  test('each flavor links to its own path', () {
    expect(inviteLink('ABCD1234', flavor: 'prod').toString(), 'https://suuuperxo.zg0ul.com/join/ABCD1234');
    expect(inviteLink('ABCD1234', flavor: 'staging').toString(), 'https://suuuperxo.zg0ul.com/staging/join/ABCD1234');
    expect(inviteLink('ABCD1234', flavor: 'dev').toString(), 'https://suuuperxo.zg0ul.com/dev/join/ABCD1234');
  });

  test('reads a code from a code, a link or a whole message', () {
    for (final input in [
      'ABCD1234',
      ' abcd-1234 ',
      'https://suuuperxo.zg0ul.com/staging/join/ABCD1234',
      'https://suuuperxo.zg0ul.com/join/abcd1234/?utm=x',
      'Play suuuperXO with me! https://suuuperxo.zg0ul.com/join/ABCD1234\n\nOr enter this code in the app: ABCD1234',
    ]) {
      expect(inviteCodeFrom(input), 'ABCD1234', reason: input);
    }
  });

  test('rejects anything the server would never issue', () {
    for (final input in ['', 'ABC', 'ABCD12345', 'ABCDIL0U', 'hello there', 'https://suuuperxo.zg0ul.com/join/']) {
      expect(inviteCodeFrom(input), isNull, reason: input);
    }
  });

  // A link only opens the app when the app, both platforms and the website agree on host and path.
  test('native projects and website claim exactly these links', () {
    final gradle = File('android/app/build.gradle.kts').readAsStringSync();
    final manifest = File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
    final entitlements = File('ios/Runner/Runner.entitlements').readAsStringSync();
    final apple = File('website/.well-known/apple-app-site-association').readAsStringSync();
    final android = File('website/.well-known/assetlinks.json').readAsStringSync();

    expect(manifest, contains('android:host="$inviteHost"'));
    expect(entitlements, contains('applinks:$inviteHost'));
    final details = ((jsonDecode(apple) as Map)['applinks'] as Map)['details'] as List;
    for (final MapEntry(key: flavor, value: path) in invitePaths.entries) {
      final suffix = flavor == 'prod' ? '' : '.$flavor';
      expect(gradle, contains('manifestPlaceholders["joinPathPrefix"] = "$path/"'));
      expect(android, contains('"com.zg0ul.suuuperxo$suffix"'));
      final detail = details.cast<Map<String, Object?>>().singleWhere(
        (d) => (d['appIDs']! as List).single == '9T5A8JHLQQ.com.zg0ul.suuuperxo$suffix',
      );
      expect(detail['components'], [
        {'/': '$path/*'},
      ]);
    }
  });
}
