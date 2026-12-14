part of '../game_screen.dart';

/// The Reset Rush rules over the board. A tap outside or Got it closes it.
class _RulesModal extends StatelessWidget {
  final VoidCallback onDismiss;

  const _RulesModal({required this.onDismiss});

  @override
  Widget build(BuildContext context) {
    // Modal for screen readers too: the board underneath must not be reachable while it is open.
    return BlockSemantics(
      child: Semantics(
        scopesRoute: true,
        explicitChildNodes: true,
        child: GestureDetector(
          onTap: onDismiss,
          child: Container(
            color: AppTheme.ink.withValues(alpha: 0.7),
            alignment: Alignment.center,
            child: GestureDetector(
              onTap: () {},
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.s16),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: ResetRushRulesCard.maxWidth),
                    child: ResetRushRulesCard(onDone: onDismiss),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ).animate().fadeIn(duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : 200.ms);
  }
}
