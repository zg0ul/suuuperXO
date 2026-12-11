/// Must match the associated domain (iOS entitlements), the Android intent filter and website/.well-known.
const inviteHost = 'suuuperxo.zg0ul.com';

/// Each flavor owns a path, because their rooms live in different backends: a staging invite must never
/// open the production app. Must match the `joinPathPrefix` placeholders in android/app/build.gradle.kts.
const invitePaths = {'dev': '/dev/join', 'staging': '/staging/join', 'prod': '/join'};

/// Mirrors the server's alphabet in functions/src/rooms.ts (no I, L, O or U).
final _code = RegExp(r'^[0-9A-HJKMNP-TV-Z]{8}$');

Uri inviteLink(String code, {required String? flavor}) =>
    Uri.https(inviteHost, '${invitePaths[flavor] ?? invitePaths['prod']}/$code');

/// The room code in what a player typed or pasted: a bare code, an invite link, or a whole shared message.
String? inviteCodeFrom(String input) {
  final link = RegExp('/join/([^/?#\\s]+)').firstMatch(input)?.group(1);
  final code = (link ?? input).toUpperCase().replaceAll(RegExp(r'[\s-]'), '');
  return _code.hasMatch(code) ? code : null;
}
