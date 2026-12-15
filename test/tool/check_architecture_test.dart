import 'package:flutter_test/flutter_test.dart';

import '../../tool/check_architecture.dart';

void main() {
  const app = 'package:suuuperxo';

  final rejected = <(String rule, String from, String import)>[
    ('domain_is_pure', 'features/game/domain/a.dart', 'package:flutter/widgets.dart'),
    ('domain_is_pure', 'features/game/domain/a.dart', 'dart:ui'),
    ('domain_is_pure', 'features/game/domain/a.dart', 'package:cloud_firestore/cloud_firestore.dart'),
    ('domain_is_pure', 'features/game/domain/a.dart', '$app/features/game/data/b.dart'),
    ('domain_is_pure', 'features/game/domain/a.dart', '$app/core/theme/app_theme.dart'),
    ('data_no_ui', 'features/game/data/a.dart', '$app/features/game/presentation/b.dart'),
    ('data_no_ui', 'features/game/data/a.dart', '$app/features/game/application/b.dart'),
    ('application_no_presentation', 'features/game/application/a.dart', '$app/features/stats/presentation/b.dart'),
    ('presentation_no_data', 'features/game/presentation/a.dart', '$app/features/game/data/b.dart'),
    ('presentation_no_data', 'features/game/presentation/a.dart', '../data/b.dart'),
    ('no_foreign_screens', 'features/home/presentation/a.dart', '$app/features/game/presentation/screens/b.dart'),
    ('features_no_router', 'features/home/presentation/a.dart', '$app/app/router.dart'),
    ('core_is_independent', 'core/a.dart', '$app/features/game/domain/b.dart'),
    ('core_is_independent', 'core/a.dart', '$app/shared/widgets/b.dart'),
    ('shared_no_features', 'shared/widgets/a.dart', '$app/features/game/domain/b.dart'),
    ('firebase_in_data_only', 'features/rooms/application/a.dart', 'package:firebase_auth/firebase_auth.dart'),
    ('firebase_in_data_only', 'app/a.dart', 'package:cloud_functions/cloud_functions.dart'),
    ('ads_sdk_in_ads_only', 'features/game/presentation/a.dart', 'package:google_mobile_ads/google_mobile_ads.dart'),
    (
      'purchases_sdk_in_store_data_only',
      'features/store/application/a.dart',
      'package:purchases_flutter/purchases_flutter.dart',
    ),
    (
      'purchases_sdk_in_store_data_only',
      'features/game/data/a.dart',
      'package:purchases_flutter/purchases_flutter.dart',
    ),
  ];
  for (final (rule, from, import) in rejected) {
    test('$rule rejects $from importing $import', () {
      expect(_rules(from, "import '$import';"), [rule]);
    });
  }

  test('rejects feature files outside the four layers', () {
    expect(_rules('features/game/helpers.dart', ''), ['feature_layers']);
    expect(_rules('features/game/utils/helpers.dart', ''), ['feature_layers']);
  });

  test('checks exports and conditional imports', () {
    expect(_rules('features/game/presentation/a.dart', "export '$app/features/game/data/b.dart';"), [
      'presentation_no_data',
    ]);
    expect(
      _rules('features/game/domain/a.dart', "import 'b.dart' if (dart.library.io) 'package:flutter/widgets.dart';"),
      ['domain_is_pure'],
    );
  });

  test('allows the intended dependencies', () {
    const allowed = {
      'features/game/domain/a.dart': ['dart:math', 'package:freezed_annotation/freezed_annotation.dart', 'b.dart'],
      'features/rooms/data/a.dart': ['$app/features/rooms/domain/b.dart', 'package:firebase_auth/firebase_auth.dart'],
      'features/rooms/application/a.dart': ['$app/features/rooms/data/b.dart', '$app/features/stats/domain/c.dart'],
      'features/home/presentation/a.dart': [
        '$app/features/cosmetics/application/b.dart',
        '$app/features/cosmetics/presentation/widgets/c.dart',
        '$app/app/game_params.dart',
        '$app/shared/widgets/d.dart',
      ],
      'app/router.dart': ['$app/features/game/presentation/screens/b.dart'],
      'core/telemetry/a.dart': ['package:firebase_core/firebase_core.dart', '$app/firebase_options.dart'],
      'shared/widgets/a.dart': ['$app/core/theme/app_theme.dart', '$app/l10n/l10n.dart'],
      'features/store/data/a.dart': ['package:purchases_flutter/purchases_flutter.dart'],
    };
    for (final MapEntry(key: from, value: imports) in allowed.entries) {
      expect(_rules(from, imports.map((uri) => "import '$uri';").join('\n')), isEmpty, reason: from);
    }
  });
}

List<String> _rules(String path, String source) => checkArchitecture(path, source).map((issue) => issue.rule).toList();
