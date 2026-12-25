import 'package:flutter/material.dart';

import 'input_style.dart';

const _brand = Color(0xFFC30960);
const _fill = Color(0xFFF1F0F5);
const _borderGrey = Color(0xFFD8D5E0);
const _darkSurface = Color(0xFF24232A);
const _darkBorder = Color(0xFF4D4855);
const _gold = Color(0xFFD7B879);
const _ink = Color(0xFF202333);

/// Builds the decoration / text style / wrapper for a [InputStyle].
/// Structural styles (glass, dark, gradient) wrap the field in their own
/// surface via [wrap]; the rest are pure [InputDecoration]s.
class StyledField {
  const StyledField._();

  static bool isCustom(InputStyle s) => s != InputStyle.current;

  static InputDecoration decoration(
    InputStyle s, {
    String? label,
    String? hint,
    IconData? icon,
    Widget? suffix,
    EdgeInsetsGeometry? padding,
  }) {
    final hintText = hint ?? label;
    final contentPadding =
        padding ?? const EdgeInsets.symmetric(horizontal: 16, vertical: 17);
    switch (s) {
      case InputStyle.current:
        return InputDecoration(labelText: label, hintText: hintText);
      case InputStyle.minimal:
        const underline = UnderlineInputBorder();
        const focused = UnderlineInputBorder(
            borderSide: BorderSide(color: _brand, width: 2));
        return InputDecoration(
          hintText: hintText,
          prefixIcon: _icon(s, icon),
          suffixIcon: suffix,
          border: underline,
          enabledBorder: underline,
          focusedBorder: focused,
          contentPadding: contentPadding,
        );
      case InputStyle.filled:
        final border = OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none);
        return InputDecoration(
          hintText: hintText,
          prefixIcon: _icon(s, icon),
          suffixIcon: suffix,
          filled: true,
          fillColor: _fill,
          border: border,
          enabledBorder: border,
          focusedBorder: border,
          contentPadding: contentPadding,
        );
      case InputStyle.outlined:
        const border = OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(14)),
          borderSide: BorderSide(color: _borderGrey),
        );
        return InputDecoration(
          labelText: label,
          hintText: hintText,
          prefixIcon: _icon(s, icon),
          suffixIcon: suffix,
          border: border,
          enabledBorder: border,
          focusedBorder: border,
          contentPadding: contentPadding,
        );
      case InputStyle.accent:
        const border = OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(12)),
          borderSide: BorderSide(color: _brand, width: 1.5),
        );
        const focused = OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(12)),
          borderSide: BorderSide(color: _brand, width: 2),
        );
        return InputDecoration(
          labelText: label,
          hintText: hintText,
          prefixIcon: _icon(s, icon),
          suffixIcon: suffix,
          border: border,
          enabledBorder: border,
          focusedBorder: focused,
          contentPadding: contentPadding,
        );
      case InputStyle.glass:
        final border = OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide:
              BorderSide(color: Colors.white.withValues(alpha: 0.8)),
        );
        return InputDecoration(
          hintText: hintText,
          prefixIcon: _icon(s, icon),
          suffixIcon: suffix,
          filled: true,
          fillColor: Colors.white.withValues(alpha: 0.65),
          border: border,
          enabledBorder: border,
          focusedBorder: border,
          contentPadding: contentPadding,
        );
      case InputStyle.pill:
        final border = OutlineInputBorder(
            borderRadius: BorderRadius.circular(30),
            borderSide: BorderSide.none);
        return InputDecoration(
          hintText: hintText,
          prefixIcon: _icon(s, icon),
          suffixIcon: suffix,
          filled: true,
          fillColor: _fill,
          border: border,
          enabledBorder: border,
          focusedBorder: border,
          contentPadding: contentPadding,
        );
      case InputStyle.dark:
        const border = OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(14)),
          borderSide: BorderSide.none,
        );
        return InputDecoration(
          hintText: hintText,
          hintStyle: const TextStyle(color: Colors.white54),
          prefixIcon: _icon(s, icon),
          suffixIcon: suffix,
          border: border,
          enabledBorder: border,
          focusedBorder: border,
          contentPadding: contentPadding,
        );
      case InputStyle.gradient:
        const border = OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(13)),
          borderSide: BorderSide.none,
        );
        return InputDecoration(
          hintText: hintText,
          prefixIcon: _icon(s, icon),
          suffixIcon: suffix,
          border: border,
          enabledBorder: border,
          focusedBorder: border,
          contentPadding: contentPadding,
        );
      case InputStyle.compact:
        final border = OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide.none);
        return InputDecoration(
          hintText: hintText,
          prefixIcon: _icon(s, icon, size: 19),
          suffixIcon: suffix,
          filled: true,
          fillColor: _fill,
          isDense: true,
          border: border,
          enabledBorder: border,
          focusedBorder: border,
          contentPadding:
              padding ?? const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        );
      case InputStyle.editorial:
        const border = OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(14)),
          borderSide: BorderSide(color: _borderGrey),
        );
        return InputDecoration(
          labelText: label,
          hintText: hintText,
          prefixIcon: _icon(s, icon),
          suffixIcon: suffix,
          alignLabelWithHint: true,
          border: border,
          enabledBorder: border,
          focusedBorder: border,
          contentPadding: padding ?? const EdgeInsets.all(16),
        );
    }
  }

  /// Text style to force on the field (keeps text readable on the
  /// style's own surface, including the white-on-brand auth screens).
  /// Returns null for [InputStyle.current] (keep the screen's own style).
  static TextStyle? textStyle(InputStyle s) {
    return switch (s) {
      InputStyle.current => null,
      InputStyle.dark => const TextStyle(color: Colors.white),
      InputStyle.compact => const TextStyle(color: _ink, fontSize: 13),
      _ => const TextStyle(color: _ink),
    };
  }

  static Color? cursorColor(InputStyle s) {
    return switch (s) {
      InputStyle.dark => _gold,
      InputStyle.current => null,
      _ => _brand,
    };
  }

  /// Effective border color of the field on [s]: the outline color where
  /// the style draws a border, otherwise its fill/surface color. Used to
  /// match accents sitting beside the field (e.g. the Home bell).
  static Color borderColor(InputStyle s, ColorScheme scheme) {
    return switch (s) {
      InputStyle.current => scheme.outlineVariant,
      InputStyle.minimal => scheme.outlineVariant,
      InputStyle.filled => _fill,
      InputStyle.outlined => _borderGrey,
      InputStyle.accent => _brand,
      InputStyle.glass => Colors.white.withValues(alpha: 0.8),
      InputStyle.pill => _fill,
      InputStyle.dark => _darkBorder,
      InputStyle.gradient => _brand,
      InputStyle.compact => _fill,
      InputStyle.editorial => _borderGrey,
    };
  }

  /// Wraps [field] in the style's own surface for structural styles
  /// (glass, dark, gradient). Identity for everything else.
  static Widget wrap(InputStyle s, Widget field) {
    return switch (s) {
      InputStyle.glass => Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
                colors: [Color(0xFFFBE4EE), Color(0xFFF4E4DF), Color(0xFFE5E1F7)]),
            borderRadius: BorderRadius.all(Radius.circular(16)),
          ),
          child: field,
        ),
      InputStyle.dark => Container(
          decoration: const BoxDecoration(
            color: _darkSurface,
            borderRadius: BorderRadius.all(Radius.circular(14)),
            border: Border.fromBorderSide(BorderSide(color: _darkBorder)),
          ),
          child: field,
        ),
      InputStyle.gradient => Container(
          padding: const EdgeInsets.all(2),
          decoration: const BoxDecoration(
            gradient: LinearGradient(
                colors: [_brand, Color(0xFFE7548A), Color(0xFFFFB86B)]),
            borderRadius: BorderRadius.all(Radius.circular(15)),
          ),
          child: Container(
            decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.all(Radius.circular(13))),
            child: field,
          ),
        ),
      _ => field,
    };
  }

  static Widget? _icon(InputStyle s, IconData? icon, {double size = 22}) {
    if (icon == null) return null;
    return switch (s) {
      InputStyle.dark => Icon(icon, size: size, color: _gold),
      InputStyle.current => Icon(icon, size: size),
      _ => Icon(icon, size: size, color: const Color(0xFF6B6B6B)),
    };
  }
}
