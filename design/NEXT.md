# Next UI decisions

Open **04 Proposed designs** in [suuuperXO.figcraft](screens/suuuperXO.figcraft). The rows group related flows. Delivery order below follows the [release tracker](../tasks/todo.md) and [retention priorities](../docs/roadmap.md). These are review candidates. No production behavior has changed.

## 1 · Optional accounts and progress

Start with the guest path. A first-time player should still reach a local game with no account, network or purchase check. Settings is the entry point. No sign-in interstitial on launch or during a match.

| Frame | Behavior to review before implementation |
|---|---|
| **Account · Entry** | Show the guest's status above gameplay preferences. Keep the Support ID under Purchases separate from player identity. |
| **Account · Link guest** | Offer Apple and Google, plus a direct way back to guest play. Link the existing guest identity. Cancel returns to Settings with progress intact. Buttons are mockups pending native provider integration. |
| **Account · Saved** | Display level, XP, coins and last confirmed sync. Only show success after a confirmed write. The example uses 156 of 310 XP at level 8. |
| **Account · Offline** | Continue to save locally and retry later. Keep playing is primary. On reconnect, deduplicate rewards by event ID and refresh validated balances. |
| **Account · Existing profile** | Never silently replace either profile. Default to preserving the guest and let the player try another sign-in. Decide how to recover an existing profile and reconcile two histories before shipping. |
| **Account · Delete review** | Separate the future account flow from today's Delete online data action. The draft stops before deletion. Define retained purchase records, local data scope, reauthentication, cancellation and recovery from failure before designing final confirmation. |

**Implementation order.** Start with a guest-to-linked identity test. Then prove local-first progress across two devices, duplicate event delivery and retries. Check paid cosmetics on the server before online play. Finish account deletion and update privacy disclosures. Identity conflicts, entitlement reconciliation and deletion policy are open product decisions. Do not infer them from the artwork.

## 2 · Weekly Arcade

**Weekly Arcade · Reset Rush** shows one featured mode, two wins out of three and one start button. Reuse the existing mode selection and opponent flow. Keep Classic and other modes available. Prove rollover, a third win, offline play and a duplicate result. Before shipping, decide the week boundary, eligible opponents and bonus amount. Keep earned items when the event ends.

## 3 · Puzzle streak protection

**Daily puzzle · Streak protection** shows the missed day with a shield, five solves and today's unplayed puzzle. No paid rescue or countdown. Define whether hinted solves qualify and which seven days count. Check one missed day, two misses, crossing midnight offline, language direction and replay of an earlier puzzle.

## 4 · Daily first win

**First win · XP breakdown** shows a 30 XP medium-bot win plus 15 bonus XP. Apply the proposed 50% to eligible base match XP once per day. Keep achievement XP and coins separate. Confirm rounding, eligibility, and duplicate delivery before implementation.

## Later · AI Arena

**Spotlight / 390** and **Spotlight / 360** remain on page 04. Compare **Lineup** and **Run** on page 05. Follow the [persona plan](../docs/ai-arena.md) and validate distinct opponents before expanding the roster.

## Review before promotion

Render normal, narrow and large-text layouts, Arabic and English, offline and retry states. Check screen-reader order and reduced motion. Compare implementation captures with the candidate and move the approved, reconciled frames to Current screens. Track roadmap status separately from design approval.
