import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../config/demo_config.dart';
import '../../providers/app_providers.dart';
import 'home_style.dart';

/// Demo-only strip for switching the home-page style live.
/// Renders nothing in real builds.
class HomeStyleSwitcher extends ConsumerWidget {
  const HomeStyleSwitcher({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!kDemoMode) return const SizedBox.shrink();
    // Disabled in config (appearance.selectors.home_style == false)?
    final enabled = ref.watch(bootProvider).maybeWhen(
        data: (b) => b.config.appearance.homeSelectorEnabled,
        orElse: () => true);
    if (!enabled) return const SizedBox.shrink();
    final current = ref.watch(homeStyleProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        const Padding(
          padding: EdgeInsetsDirectional.only(start: 4, bottom: 6),
          child: Text(
            'استایل خانه (نمایشی)',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            textDirection: TextDirection.rtl,
          ),
        ),
        SizedBox(
          height: 40,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: HomeStyle.values.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (_, i) {
              final style = HomeStyle.values[i];
              final selected = style == current;
              return ChoiceChip(
                label: Text(style.label),
                selected: selected,
                onSelected: (_) =>
                    ref.read(homeStyleProvider.notifier).state = style,
              );
            },
          ),
        ),
      ],
    );
  }
}
