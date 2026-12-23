part of '../mode_screen.dart';

/// How a variant presents itself in the mode list: its colour, personality and rule summary.
({Color accent, String personality, List<String> rules, bool isNew}) _look(AppLocalizations l10n, GameVariant v) =>
    switch (v) {
      GameVariant.classic => (
        accent: AppTheme.teal,
        personality: l10n.classicPersonality,
        rules: [l10n.classicRuleRouting, l10n.classicRuleWin],
        isNew: false,
      ),
      GameVariant.resetRush => (
        accent: AppTheme.pink,
        personality: l10n.resetRushPersonality,
        rules: [
          l10n.resetRushRuleWipe,
          l10n.resetRushRuleAnywhere,
          l10n.resetRushRuleWin(ResetRushRules.standard.majority!),
        ],
        isNew: true,
      ),
    };
