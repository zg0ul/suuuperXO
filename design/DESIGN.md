# Designing suuuperXO

[screens/suuuperXO.figcraft](screens/suuuperXO.figcraft) is the only design file. Use the global **figcraft** skill to work on it. Flutter is the authority for screens that already exist. [NEXT.md](NEXT.md) describes the proposals on page 04; none is approved for implementation.

| Page | Contents |
|---|---|
| 01 Foundations | Palette, typography, spacing and stickers |
| 02 Components | Shared masters, controls, board parts, character art and variants |
| 03 Current screens | Implemented screens, with their main states and dialogs |
| 04 Proposed designs | Candidates waiting for the owner's approval |
| 05 Experiments | Early ideas: Spotlight, Lineup and Run |
| 06 Archive | Replaced frames |

## Workflow

1. **New screen or flow:** draw it on page 04 and get the owner's approval before writing app code. When it ships, move the frame to page 03 and match it to the app.
2. **Visible change to an existing screen:** update its frame on page 03 in the same task. Compare the app and a FigCraft export at the same size, state, language and theme. If you leave a difference, say so.
3. **Change with no visual effect:** leave the file alone.

Nothing checks this automatically, so page 03 can fall behind. When it disagrees with the app, trust the app.

Keep one writer at a time, save to the same path, and never force a stale save or text-merge the file. Reuse the masters on page 02. Put exports and temporary copies in `design/.runs/`, which Git ignores, and delete them when you finish.

On another Mac, install Fredoka Medium, SemiBold and Bold from `assets/fonts/fredoka`, and Material Icons from the Flutter SDK's `bin/cache/artifacts/material_fonts`, then restart FigCraft.

## Visual language

The game feels like two stickers challenging each other. Preserve clear turn ownership and readable legal moves ahead of decoration. Use one yellow primary action, hard shadows and a playful Fredoka hierarchy. Use a mix of silhouette, label and color. The board theme owns the entire match surface. A color swap alone is insufficient for alternate themes.

| Source in lib/core/theme | Use |
|---|---|
| [AppTheme](../lib/core/theme/app_theme.dart) | Canvas #1A1D3A, card #232750, raised #2A2F5A, ink #0D0F1A, muted #B8BEE8, primary #FFD15C, periwinkle #7C8CFF, teal #00D4AA, pink #FF6B9D. Disabled #3A4070 / #8A90B0. |
| [AppTypography](../lib/core/theme/app_typography.dart) | Fredoka 500 body, 600 labels, 700 titles. 12 labels, 14 body, 18 title, 24 card, 26 action, 28 heading, 40 display. Wordmark 48 and 56. |
| [AppSpacing](../lib/core/theme/app_spacing.dart) | Use the named Space variables, 0–80. Common gaps 4, 8, 12, 16, 20, 24 and 28. Screen gutter 20, board gutter 12. |
| [AppSticker](../lib/core/theme/app_sticker.dart) | 3 ink stroke, 16/22/26 radii, hard +3/+5/+7 vertical offsets. Flutter press drops 4 in 90 ms. |

[Default dark](../lib/features/cosmetics/domain/cosmetic_catalog.dart) uses Exo #45F0CB for the X mark and Ola #FF6B9D for O. The mode list's selected Classic card uses teal. Inline icons 18–20, prominent actions 32. Aim for at least 48 logical pixels per control. Compact board cells are smaller and require separate interaction testing. Don’t infer touch bounds from a chip’s fill. The character images embedded in the file are stills of CharacterView. Use the live widget in code. Fredoka comes from assets/fonts/fredoka and Material Icons from the pinned Flutter SDK.

## App-wide overlays

The primary captures use the unloaded banner layout. [Banner placement](../lib/app/banner_placement.dart) and [AdBannerFrame](../lib/features/ads/presentation/widgets/ad_banner_frame.dart) lay it over the pages, and [BannerSpace](../lib/app/banner_space.dart) keeps each page clear of it. Verify a loaded 320 × 50 slot above menus, How to play and puzzles with 4/8 padding, below games, rooms and the practice match with 24/8 padding, and no slot during onboarding or keyboard entry. Check the safe inset on the occupied edge. Do not bake third-party ad artwork into a screen. Popups and sheets sit over `AppTheme.scrim`, 85% ink.

## Component map

Use page 01 for foundations, 02 for local masters, 03 for implemented screens and 04 for plans. Select a master on 02, then place instances using instance.create on the destination frame. Set the button Label through instance.setProperties. Switch Cell's Mark between Empty, X and O. Change colors through variable.set where bound. Numeric variables document the scale and most existing coordinates are fixed. Check labels and constraints when resizing. The spacing ruler demonstrates auto layout.

| FigCraft layers | Flutter implementation |
|---|---|
| Button / Primary, Secondary, Menu, Off | [StickerButton](../lib/shared/widgets/sticker_button.dart), [StickerCard](../lib/shared/widgets/sticker_card.dart) |
| Tabs v2 / Navigation, Coins, Level, Settings and Back buttons | [BottomNavWidget](../lib/shared/widgets/bottom_nav_widget.dart), [TabHeader](../lib/features/progression/presentation/widgets/tab_header.dart), [StickerIconButton](../lib/shared/widgets/sticker_icon_button.dart) |
| Tabs v2 / Daily puzzle, Mode card, Tile, Mode option, Timer, Day | [DailyPuzzleCard](../lib/features/puzzles/presentation/widgets/daily_puzzle_card.dart), [ModeCard](../lib/features/mode/presentation/widgets/mode_card.dart), [ActionTile](../lib/shared/widgets/action_tile.dart), [ModeScreen parts](../lib/features/mode/presentation/screens/mode_screen_parts), [PuzzlesScreen parts](../lib/features/puzzles/presentation/screens/puzzles_screen_parts) |
| Icon / Back, Tab, Navigation | [ScreenHeader](../lib/shared/widgets/screen_header.dart), [BottomNavWidget](../lib/shared/widgets/bottom_nav_widget.dart) |
| Tile, PlayActions, Chip | [ActionTile](../lib/shared/widgets/action_tile.dart), [PlayActions](../lib/features/mode/presentation/widgets/play_actions.dart), [TabChip](../lib/shared/widgets/tab_chip.dart) |
| Variant, Preview | [Variant card](../lib/features/mode/presentation/screens/mode_screen_parts/variant_card.dart), [VariantPreview](../lib/features/game/presentation/widgets/variant_preview.dart) |
| Character, Player, Mark | [CharacterView](../lib/features/cosmetics/presentation/widgets/character_view.dart), [PlayerIndicator](../lib/features/game/presentation/widgets/player_indicator.dart), [SymbolView](../lib/features/cosmetics/presentation/widgets/symbol_view.dart) |
| Cell, Mini, Board / Turn 37 | [Cell](../lib/features/game/presentation/widgets/cell.dart), [SmallBoard](../lib/features/game/presentation/widgets/small_board.dart), [MetaBoardWidget](../lib/features/game/presentation/widgets/meta_board.dart) |
| Dialog / Match menu, Overlay / Modal | [Menu modal](../lib/features/game/presentation/screens/game_screen_parts/menu_modal.dart). Approximate component outside the three screen comparisons. |
| Play, Choose a mode, Match | [HomeScreen](../lib/features/home/presentation/screens/home_screen.dart), [ModeScreen](../lib/features/mode/presentation/screens/mode_screen.dart), [GameScreen](../lib/features/game/presentation/screens/game_screen.dart) |
| Home layers and match prompt | [LogoWidget](../lib/shared/widgets/logo_widget.dart), [LevelBadge](../lib/features/progression/presentation/widgets/level_badge.dart), [CoinPill](../lib/features/progression/presentation/widgets/coin_pill.dart), [CoinAmount](../lib/features/progression/presentation/widgets/coin_amount.dart), [FreeMoveBubble](../lib/features/game/presentation/widgets/free_move_bubble.dart) |
| Locker: Stage, Categories, item tiles, How to get it | [LockerScreen](../lib/features/locker/presentation/screens/locker_screen.dart) and its parts: [stage](../lib/features/locker/presentation/screens/locker_screen_parts/stage.dart), [category tabs](../lib/features/locker/presentation/screens/locker_screen_parts/category_tabs.dart), [item tile](../lib/features/locker/presentation/screens/locker_screen_parts/item_tile.dart), [unlock chip](../lib/features/locker/presentation/screens/locker_screen_parts/unlock_chip.dart) |
| Arena rivals and settings | Proposed compositions of CharacterView, StickerCard and existing selection controls. No live persona picker exists. |

## Before shipping a design

Check a narrow phone, large text, safe areas, reduced motion and Arabic in Flutter. In right-to-left, the speech bubble stays aligned with Ola. Build with the existing widgets, routes, `context.l10n` and theme tokens. Treat FigCraft's generated code as a geometry reference only, and never paste its absolute positions over the responsive layout.
