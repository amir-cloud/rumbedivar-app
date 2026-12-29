import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Customer-club button shown beside the Home search box (next to the
/// notifications bell), ringed by a circular border in the search box's
/// color ([borderColor]). Tapping opens the loyalty club page.
class LoyaltyClubButton extends StatelessWidget {
  const LoyaltyClubButton({
    super.key,
    this.borderColor,
    this.tooltip = 'باشگاه مشتریان',
  });
  final Color? borderColor;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    final color = borderColor ?? Theme.of(context).colorScheme.outlineVariant;
    return Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: color, width: 1.5),
      ),
      child: IconButton(
        tooltip: tooltip,
        onPressed: () => context.push('/loyalty'),
        icon: const Icon(Icons.emoji_events_outlined),
      ),
    );
  }
}
