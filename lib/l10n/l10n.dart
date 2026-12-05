import 'package:flutter/widgets.dart';
import 'package:suuuperxo/l10n/generated/app_localizations.dart';

export 'package:suuuperxo/l10n/generated/app_localizations.dart';

extension BuildContextLocalization on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);
}
