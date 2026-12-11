import 'dart:io';

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';

/// Enforces the import boundaries described in docs/architecture.md.
typedef ArchitectureIssue = ({String rule, String from, String to});

const _layers = {'domain', 'data', 'application', 'presentation'};
const _package = 'package:suuuperxo/';

/// Violations that predate this check, as 'rule: from -> to'. Never add to this list: fix the import instead.
/// An entry that no longer matches anything fails the check, so the list can only shrink.
const knownExceptions = {
  // Providers that wire data sources belong in `application/`.
  'presentation_no_data: features/game/presentation/providers/game_controller.dart -> features/game/data/repositories/game_repository.dart',
  'presentation_no_data: features/rooms/presentation/providers/room_providers.dart -> features/rooms/data/firebase_room_client.dart',
  'presentation_no_data: features/stats/presentation/providers/match_history_provider.dart -> features/rooms/data/firebase_results_source.dart',
  'presentation_no_data: features/stats/presentation/providers/match_history_provider.dart -> features/stats/data/match_history_store.dart',
  'application_no_presentation: features/cosmetics/application/cosmetics_providers.dart -> features/stats/presentation/providers/match_history_provider.dart',
  'application_no_presentation: features/rooms/application/room_controller.dart -> features/rooms/presentation/providers/room_providers.dart',
  'application_no_presentation: features/rooms/application/room_controller.dart -> features/stats/presentation/providers/match_history_provider.dart',
  // The rules in GameRepository are pure Dart and belong in `game/domain/`.
  'presentation_no_data: features/onboarding/presentation/screens/tutorial_screen.dart -> features/game/data/repositories/game_repository.dart',
  // Cosmetic definitions carry colours and translated names.
  'domain_is_pure: features/cosmetics/domain/cosmetic_catalog.dart -> package:material_ui/material_ui.dart',
  'domain_is_pure: features/cosmetics/domain/cosmetic_definition.dart -> package:material_ui/material_ui.dart',
  'domain_is_pure: features/cosmetics/domain/cosmetic_definition.dart -> l10n/l10n.dart',
  // Settings state is needed below `app/`.
  'core_is_independent: core/feedback/haptics.dart -> app/app_settings_provider.dart',
  'shared_no_features: shared/widgets/logo_widget.dart -> features/cosmetics/application/cosmetics_providers.dart',
  // `ads` predates the layer folders.
  'feature_layers: features/ads/ad_config.dart -> features/ads/',
  'feature_layers: features/ads/ad_gateway.dart -> features/ads/',
  'feature_layers: features/ads/interstitial_controller.dart -> features/ads/',
  'feature_layers: features/ads/interstitial_policy.dart -> features/ads/',
};

void main() {
  final found = <String>{};
  for (final file in Directory('lib').listSync(recursive: true).whereType<File>()) {
    final path = file.path.replaceAll(r'\', '/').substring('lib/'.length);
    if (!path.endsWith('.dart') || path.endsWith('.g.dart') || path.endsWith('.freezed.dart')) continue;
    if (path.startsWith('l10n/generated/')) continue;
    found.addAll(checkArchitecture(path, file.readAsStringSync()).map(describe));
  }

  for (final issue in found.difference(knownExceptions).toList()..sort()) {
    stderr.writeln('lib: $issue');
    exitCode = 1;
  }
  for (final stale in knownExceptions.difference(found)) {
    stderr.writeln('Fixed! Remove this entry from knownExceptions in tool/check_architecture.dart: $stale');
    exitCode = 1;
  }
  if (exitCode != 0) stderr.writeln('See docs/architecture.md for the import rules.');
}

String describe(ArchitectureIssue issue) => '${issue.rule}: ${issue.from} -> ${issue.to}';

/// Checks one file. [path] is relative to `lib/`.
List<ArchitectureIssue> checkArchitecture(String path, String source) {
  final issues = <ArchitectureIssue>[];
  void report(String rule, String to) => issues.add((rule: rule, from: path, to: to));

  final from = _locate(path);
  if (from.area == 'features' && from.layer == null) report('feature_layers', 'features/${from.feature}/');

  final unit = parseString(content: source, path: path).unit;
  for (final directive in unit.directives.whereType<NamespaceDirective>()) {
    // A conditional import can pull in a different file per platform, so every target counts.
    final uris = [directive.uri.stringValue, for (final option in directive.configurations) option.uri.stringValue];
    for (final uri in uris.nonNulls) {
      final target = _internalPath(path, uri);
      if (target == null) {
        final rule = _externalRule(path, from, uri);
        if (rule != null) report(rule, uri);
      } else {
        final rule = _internalRule(from, _locate(target), target);
        if (rule != null) report(rule, target);
      }
    }
  }
  return issues;
}

typedef _Location = ({String area, String? feature, String? layer});

_Location _locate(String path) {
  final parts = path.split('/');
  if (parts.first != 'features' || parts.length < 3) return (area: parts.first, feature: null, layer: null);
  return (area: 'features', feature: parts[1], layer: _layers.contains(parts[2]) ? parts[2] : null);
}

/// The path below `lib/`, or null for `dart:` and other packages.
String? _internalPath(String from, String uri) {
  if (uri.startsWith(_package)) return uri.substring(_package.length);
  if (Uri.parse(uri).hasScheme) return null;
  return Uri.parse(from).resolve(uri).path;
}

String? _internalRule(_Location from, _Location to, String target) {
  if (from.area == 'core' && !const {'core', 'firebase_options.dart'}.contains(to.area)) return 'core_is_independent';
  if (from.area == 'shared' && !const {'shared', 'core', 'l10n'}.contains(to.area)) return 'shared_no_features';
  if (from.area != 'features') return null;

  // Features may use the route and parameter contracts in `app/`, never the composition itself.
  if (const {'main.dart', 'app/router.dart', 'app/nav_shell.dart'}.contains(target)) return 'features_no_router';
  if (from.feature != to.feature && target.contains('/presentation/screens/')) return 'no_foreign_screens';

  return switch (from.layer) {
    'domain' when to.layer != 'domain' => 'domain_is_pure',
    'data' when const {'application', 'presentation'}.contains(to.layer) || to.area == 'shared' => 'data_no_ui',
    'application' when to.layer == 'presentation' || to.area == 'shared' => 'application_no_presentation',
    'presentation' when to.layer == 'data' => 'presentation_no_data',
    _ => null,
  };
}

String? _externalRule(String path, _Location from, String uri) {
  if (from.layer == 'domain' && !_pureImport(uri)) return 'domain_is_pure';
  final package = uri.startsWith('package:') ? uri.substring('package:'.length).split('/').first : '';
  final isFirebase = package.startsWith('firebase_') || package.startsWith('cloud_');
  if (isFirebase && from.layer != 'data' && path != 'firebase_options.dart' && !path.startsWith('core/telemetry/')) {
    return 'firebase_in_data_only';
  }
  if (package == 'google_mobile_ads' && from.feature != 'ads') return 'ads_sdk_in_ads_only';
  return null;
}

bool _pureImport(String uri) =>
    (uri.startsWith('dart:') && uri != 'dart:ui') ||
    const {
      'freezed_annotation',
      'json_annotation',
      'fpdart',
      'meta',
      'collection',
    }.any((package) => uri.startsWith('package:$package/'));
