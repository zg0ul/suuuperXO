import 'dart:math' as math;

import 'package:suuuperxo/features/cosmetics/application/cosmetics_providers.dart';
import 'package:suuuperxo/features/cosmetics/domain/cosmetic_definition.dart';
import 'package:suuuperxo/features/cosmetics/domain/entitlement_service.dart';
import 'package:suuuperxo/features/cosmetics/domain/unlock_progress.dart';
import 'package:suuuperxo/features/progression/presentation/achievement_copy.dart';
import 'package:suuuperxo/l10n/l10n.dart';
import 'package:suuuperxo/shared/widgets/status_tag.dart';

enum LockerStatus { equipped, owned, locked }

LockerStatus lockerStatusOf(
  CosmeticDefinition item, {
  required EntitlementService entitlements,
  required Loadout loadout,
}) {
  if (loadout[item.category] == item.id) return LockerStatus.equipped;
  // Owned-but-not-yet-released items (e.g. a free coming-soon effect) can't be equipped, so they read as locked.
  final usable = item.availability == Availability.available && entitlements.owns(item.id);
  return usable ? LockerStatus.owned : LockerStatus.locked;
}

extension LockerStatusLabel on LockerStatus {
  String label(AppLocalizations l10n) => switch (this) {
    LockerStatus.equipped => l10n.equipped,
    LockerStatus.owned => l10n.lockerStatusOwned,
    LockerStatus.locked => l10n.lockerStatusLocked,
  };

  TagKind get tagKind => switch (this) {
    LockerStatus.equipped => TagKind.equipped,
    LockerStatus.owned => TagKind.owned,
    LockerStatus.locked => TagKind.locked,
  };
}

extension LockerItemLabels on CosmeticDefinition {
  String kind(AppLocalizations l10n) => switch (category) {
    CosmeticCategory.character => l10n.lockerKindCharacter,
    CosmeticCategory.symbolStyle => l10n.lockerKindSymbol,
    CosmeticCategory.boardTheme => l10n.lockerKindBoard,
    CosmeticCategory.victoryCelebration => l10n.cosmeticKindVictory,
    _ => l10n.lockerKindEffect,
  };

  String description(AppLocalizations l10n) => switch (category) {
    CosmeticCategory.character => l10n.lockerDescriptionCharacter,
    CosmeticCategory.symbolStyle => l10n.lockerDescriptionSymbol,
    CosmeticCategory.boardTheme => l10n.lockerDescriptionBoard,
    CosmeticCategory.victoryCelebration => l10n.cosmeticDescriptionVictory,
    _ => l10n.lockerDescriptionEffect,
  };

  /// Null for common items: rarity is only called out when it is notable.
  ({String label, TagKind kind})? rarityTag(AppLocalizations l10n) => switch (rarity) {
    Rarity.common => null,
    Rarity.rare => (label: l10n.lockerRarityRare, kind: TagKind.rare),
    Rarity.epic => (label: l10n.lockerRarityEpic, kind: TagKind.epic),
    Rarity.legendary => (label: l10n.lockerRarityLegendary, kind: TagKind.legendary),
  };

  /// What it takes to get this. [sold] is false on a build with no store: a pack item then has no way to be unlocked.
  String unlockText(AppLocalizations l10n, {bool sold = true}) => switch (unlock) {
    MatchesCompleted(:final count) => l10n.lockerUnlockMatches(count),
    Level(:final level) => l10n.lockerUnlockLevel(level),
    Achievement(:final id) => l10n.lockerUnlockAchievement(achievementName(l10n, id)),
    Coins(:final price) => l10n.lockerUnlockCoins(price),
    Purchase() when sold => l10n.lockerUnlockSupporterPack,
    _ => l10n.lockerUnlockUnavailable,
  };

  /// Sorts locked items: earned by playing first, then coins from cheap to dear, then the pack.
  int get unlockOrder => switch (unlock) {
    MatchesCompleted() || Level() || Achievement() => 0,
    Coins(:final price) => price,
    _ => _lastInOrder,
  };

  static const _lastInOrder = 1 << 30;

  /// Null when the condition has no measurable progress.
  String? progressText(AppLocalizations l10n, UnlockProgress? progress) => switch (unlock) {
    MatchesCompleted() when progress != null => l10n.lockerProgressMatches(
      math.min(progress.current, progress.target),
      progress.target,
    ),
    Level() when progress != null => l10n.lockerProgressLevel(
      math.min(progress.current, progress.target),
      progress.target,
    ),
    Coins() when progress != null => l10n.lockerProgressCoins(progress.current, progress.target),
    // An achievement is done or not: its own screen shows any count.
    _ => null,
  };
}
