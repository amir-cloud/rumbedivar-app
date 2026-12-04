import 'package:flutter/material.dart';

import 'button_styles/button_style_switcher.dart';
import 'home_styles/home_style_switcher.dart';
import 'input_styles/input_style_switcher.dart';
import 'product_cards/card_style_switcher.dart';

/// Demo-only settings sheet: all live style switchers in one place.
/// Opened from the login page in demo builds.
Future<void> showDemoSettingsSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) => const _DemoSettingsSheet(),
  );
}

class _DemoSettingsSheet extends StatelessWidget {
  const _DemoSettingsSheet();

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: SafeArea(
        top: false,
        child: Container(
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius:
                const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          padding: EdgeInsets.fromLTRB(
            20,
            12,
            20,
            16 + MediaQuery.of(context).viewPadding.bottom,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 44,
                    height: 5,
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.outlineVariant,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'تنظیمات نمایشی',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                Text(
                  'استایل‌ها را عوض کنید؛ همه صفحات همزمان تغییر می‌کنند.',
                  style: TextStyle(
                    fontSize: 12,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 16),
                const HomeStyleSwitcher(),
                const SizedBox(height: 12),
                const CardStyleSwitcher(),
                const SizedBox(height: 12),
                const InputStyleSwitcher(),
                const SizedBox(height: 12),
                const AppButtonStyleSwitcher(),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('تمام شد'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
