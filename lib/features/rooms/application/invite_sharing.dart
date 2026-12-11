import 'dart:ui' show Rect;

import 'package:flutter/services.dart' show appFlavor;
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import 'package:suuuperxo/features/rooms/domain/invite_link.dart';

/// The link that opens [code] in this build of the app.
final inviteLinkProvider = Provider.family<Uri, String>((ref, code) => inviteLink(code, flavor: appFlavor));

/// Opens the system share sheet. [origin] anchors the popover on iPad, which refuses to open without one.
typedef InviteSharer = Future<void> Function(String text, {Rect? origin});

final inviteSharerProvider = Provider<InviteSharer>(
  (ref) =>
      (text, {origin}) => SharePlus.instance.share(ShareParams(text: text, sharePositionOrigin: origin)),
);
