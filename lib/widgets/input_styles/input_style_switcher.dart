import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../config/demo_config.dart';
import '../../providers/app_providers.dart';
import 'input_style.dart';

/// Demo-only strip for switching the global text-input style live.
/// Renders nothing in real builds.
class InputStyleSwitcher extends ConsumerWidget {
  const InputStyleSwitcher({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!kDemoMode) return const SizedBox.shrink();
    // Disabled in config (appearance.selectors.input_style == false)?
    final enabled = ref.watch(bootProvider).maybeWhen(
        data: (b) => b.config.appearance.inputSelectorEnabled,
        orElse: () => true);
    if (!enabled) return const SizedBox.shrink();
    final current = ref.watch(inputStyleProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        const Padding(
          padding: EdgeInsetsDirectional.only(start: 4, bottom: 6),
          child: Text(
            'استایل ورودی‌ها (نمایشی)',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            textDirection: TextDirection.rtl,
          ),
        ),
        SizedBox(
          height: 40,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: InputStyle.values.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (_, i) {
              final style = InputStyle.values[i];
              final selected = style == current;
              return ChoiceChip(
                label: Text(style.label),
                selected: selected,
                onSelected: (_) =>
                    ref.read(inputStyleProvider.notifier).state = style,
              );
            },
          ),
        ),
      ],
    );
  }
}
