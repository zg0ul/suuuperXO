part of '../settings_screen.dart';

/// Picks the app's language. Language names are written in their own script so a player can find theirs.
class _LanguagePicker extends ConsumerWidget {
  const _LanguagePicker();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final current = ref.watch(appLanguageProvider);
    final notifier = ref.read(appLanguageProvider.notifier);

    String nameOf(Locale language) =>
        language == AppLanguageNotifier.arabic ? l10n.languageArabic : l10n.languageEnglish;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.s16),
      child: SizedBox(
        width: double.infinity,
        child: Wrap(
          spacing: AppSpacing.s8,
          runSpacing: AppSpacing.s8,
          children: [
            TabChip(label: l10n.languagePhone, selected: current == null, onTap: () => notifier.select(null)),
            for (final language in AppLanguageNotifier.choices)
              TabChip(label: nameOf(language), selected: current == language, onTap: () => notifier.select(language)),
          ],
        ),
      ),
    );
  }
}
