import 'package:flutter/material.dart';

/// Rich placeholder for search fields. By default the brand words
/// «روم به دیوار» are bold, in brand pink, and larger than the
/// surrounding hint text; pass [highlightBrand] false for a plain hint
/// (Home / catalog search, where the brand words render like the rest).
/// [decoration] supplies the base hint style (color/size) of the field.
Widget buildSearchHint(BuildContext context, InputDecoration decoration,
    {bool highlightBrand = true}) {
  final baseStyle = decoration.hintStyle ??
      Theme.of(context).inputDecorationTheme.hintStyle ??
      TextStyle(color: Theme.of(context).hintColor, fontSize: 14);
  return Text.rich(
    TextSpan(
      children: [
        const TextSpan(text: 'جستجو در '),
        TextSpan(
          text: 'روم به دیوار',
          style: highlightBrand
              ? TextStyle(
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFFC30960),
                  fontSize: (baseStyle.fontSize ?? 14) + 4,
                )
              : null,
        ),
      ],
    ),
    style: baseStyle,
  );
}
