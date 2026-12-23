import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../config/demo_config.dart';
import '../../providers/app_providers.dart';
import 'button_style.dart';

const _brand = Color(0xFFC30960);

/// Primary call-to-action button that renders in the demo-selected
/// [AppButtonStyle]. Drop-in for a full-width 52px CTA:
///
/// ```dart
/// SizedBox(
///   width: double.infinity,
///   height: 52,
///   child: StyledButton(label: '...', light: true, onPressed: ...),
/// )
/// ```
///
/// [light] adapts theme-colored styles for dark/brand backgrounds
/// (auth screens): white surfaces/text instead of brand ones.
/// [loading] shows a spinner in the loading style (other styles render
/// their disabled look while loading).
class StyledButton extends ConsumerWidget {
  const StyledButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.loading = false,
    this.light = false,
    this.fontSize = 18,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool loading;
  final bool light;
  final double fontSize;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Demo builds: live switcher wins. Real builds: server appearance.
    final style = kDemoMode
        ? ref.watch(buttonStyleProvider)
        : AppButtonStyleX.fromName(ref.watch(bootProvider).maybeWhen(
            data: (b) => b.config.appearance.buttonStyle,
            orElse: () => null,
          ));
    final effective = switch (style) {
            AppButtonStyle.current => _CurrentButton(
                label: label,
                onPressed: onPressed,
                light: light,
                fontSize: fontSize),
            AppButtonStyle.elevated => _Elevated(
                label: label,
                onPressed: onPressed,
                light: light,
                fontSize: fontSize),
            AppButtonStyle.filled => _Filled(
                label: label,
                onPressed: onPressed,
                light: light,
                fontSize: fontSize),
            AppButtonStyle.outlined => _Outlined(
                label: label,
                onPressed: onPressed,
                light: light,
                fontSize: fontSize),
            AppButtonStyle.text => _Text(
                label: label,
                onPressed: onPressed,
                light: light,
                fontSize: fontSize),
            AppButtonStyle.gradient => _Gradient(
                label: label, onPressed: onPressed, fontSize: fontSize),
            AppButtonStyle.pill => _Pill(
                label: label,
                onPressed: onPressed,
                icon: icon,
                fontSize: fontSize),
            AppButtonStyle.neumorphic => _Neumorphic(
                label: label, onPressed: onPressed, fontSize: fontSize),
            AppButtonStyle.push3d => _Push3d(
                label: label, onPressed: onPressed, fontSize: fontSize),
            AppButtonStyle.neon =>
              _Neon(label: label, onPressed: onPressed, fontSize: fontSize),
            AppButtonStyle.loading => _LoadingButton(
                label: label,
                onPressed: onPressed,
                loading: loading,
                fontSize: fontSize),
          };
    return effective;
  }
}

TextStyle _labelStyle(double fontSize, {Color? color}) => TextStyle(
    fontSize: fontSize, fontWeight: FontWeight.w700, color: color);

/// Fallback that mirrors the previous look: white CTA on brand screens,
/// theme CTA elsewhere.
class _CurrentButton extends StatelessWidget {
  const _CurrentButton(
      {required this.label,
      required this.onPressed,
      required this.light,
      required this.fontSize});

  final String label;
  final VoidCallback? onPressed;
  final bool light;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    if (!light) {
      return ElevatedButton(
        onPressed: onPressed,
        child: Text(label, style: _labelStyle(fontSize)),
      );
    }
    return ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.white,
        foregroundColor: _brand,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      child: Text(label, style: _labelStyle(fontSize)),
    );
  }
}

// 1 · Elevated
class _Elevated extends StatelessWidget {
  const _Elevated(
      {required this.label,
      required this.onPressed,
      required this.light,
      required this.fontSize});

  final String label;
  final VoidCallback? onPressed;
  final bool light;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        elevation: 6,
        backgroundColor: light ? Colors.white : null,
        foregroundColor: light ? _brand : null,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      child: Text(label, style: _labelStyle(fontSize)),
    );
  }
}

// 2 · Filled
class _Filled extends StatelessWidget {
  const _Filled(
      {required this.label,
      required this.onPressed,
      required this.light,
      required this.fontSize});

  final String label;
  final VoidCallback? onPressed;
  final bool light;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      onPressed: onPressed,
      style: light
          ? FilledButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: _brand,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
            )
          : null,
      child: Text(label, style: _labelStyle(fontSize)),
    );
  }
}

// 3 · Outlined
class _Outlined extends StatelessWidget {
  const _Outlined(
      {required this.label,
      required this.onPressed,
      required this.light,
      required this.fontSize});

  final String label;
  final VoidCallback? onPressed;
  final bool light;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        side: BorderSide(color: light ? Colors.white : _brand, width: 2),
        foregroundColor: light ? Colors.white : null,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      child: Text(label, style: _labelStyle(fontSize)),
    );
  }
}

// 4 · Text
class _Text extends StatelessWidget {
  const _Text(
      {required this.label,
      required this.onPressed,
      required this.light,
      required this.fontSize});

  final String label;
  final VoidCallback? onPressed;
  final bool light;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onPressed,
      style: light
          ? TextButton.styleFrom(foregroundColor: Colors.white)
          : null,
      child: Text(label, style: _labelStyle(fontSize)),
    );
  }
}

// 5 · Gradient
class _Gradient extends StatelessWidget {
  const _Gradient(
      {required this.label, required this.onPressed, required this.fontSize});

  final String label;
  final VoidCallback? onPressed;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(14);
    return Opacity(
      opacity: onPressed == null ? 0.5 : 1,
      child: Material(
        color: Colors.transparent,
        child: Ink(
          decoration: BoxDecoration(
            gradient: const LinearGradient(
                colors: [_brand, Color(0xFFF06292)]),
            borderRadius: radius,
          ),
          child: InkWell(
            onTap: onPressed,
            borderRadius: radius,
            child: Center(
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 36, vertical: 14),
                child: Text(label,
                    style: _labelStyle(fontSize, color: Colors.white)),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// 6 · Pill with icon
class _Pill extends StatelessWidget {
  const _Pill(
      {required this.label,
      required this.onPressed,
      required this.icon,
      required this.fontSize});

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final style = FilledButton.styleFrom(
      backgroundColor: _brand,
      shape: const StadiumBorder(),
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
    );
    if (icon == null) {
      return FilledButton(
        onPressed: onPressed,
        style: style,
        child: Text(label, style: _labelStyle(fontSize)),
      );
    }
    return FilledButton.icon(
      onPressed: onPressed,
      style: style,
      icon: Icon(icon),
      label: Text(label, style: _labelStyle(fontSize)),
    );
  }
}

// 7 · Neumorphic
class _Neumorphic extends StatefulWidget {
  const _Neumorphic(
      {required this.label, required this.onPressed, required this.fontSize});

  final String label;
  final VoidCallback? onPressed;
  final double fontSize;

  @override
  State<_Neumorphic> createState() => _NeumorphicState();
}

class _NeumorphicState extends State<_Neumorphic> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: widget.onPressed == null ? 0.5 : 1,
      child: GestureDetector(
        onTapDown: (_) => setState(() => _down = true),
        onTapUp: (_) => setState(() => _down = false),
        onTapCancel: () => setState(() => _down = false),
        onTap: widget.onPressed,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          padding: const EdgeInsets.symmetric(horizontal: 36, vertical: 16),
          decoration: BoxDecoration(
            color: const Color(0xFFE8ECF3),
            borderRadius: BorderRadius.circular(16),
            boxShadow: _down
                ? const []
                : const [
                    BoxShadow(
                        color: Colors.white,
                        offset: Offset(-5, -5),
                        blurRadius: 10),
                    BoxShadow(
                        color: Color(0xFFB8C0CE),
                        offset: Offset(5, 5),
                        blurRadius: 10),
                  ],
          ),
          child: Center(
            child: Text(widget.label,
                style: _labelStyle(widget.fontSize,
                    color: const Color(0xFF202333))),
          ),
        ),
      ),
    );
  }
}

// 8 · 3D push
class _Push3d extends StatefulWidget {
  const _Push3d(
      {required this.label, required this.onPressed, required this.fontSize});

  final String label;
  final VoidCallback? onPressed;
  final double fontSize;

  @override
  State<_Push3d> createState() => _Push3dState();
}

class _Push3dState extends State<_Push3d> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: widget.onPressed == null ? 0.5 : 1,
      child: GestureDetector(
        onTapDown: (_) => setState(() => _down = true),
        onTapUp: (_) => setState(() => _down = false),
        onTapCancel: () => setState(() => _down = false),
        onTap: widget.onPressed,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 80),
          margin: EdgeInsets.only(top: _down ? 6 : 0, bottom: _down ? 0 : 6),
          padding: const EdgeInsets.symmetric(horizontal: 44, vertical: 14),
          decoration: BoxDecoration(
            color: _brand,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF7A0B3D),
                offset: Offset(0, _down ? 0 : 6),
              ),
            ],
          ),
          child: Center(
            child: Text(widget.label,
                style: _labelStyle(widget.fontSize, color: Colors.white)),
          ),
        ),
      ),
    );
  }
}

// 9 · Neon glow
class _Neon extends StatelessWidget {
  const _Neon(
      {required this.label, required this.onPressed, required this.fontSize});

  final String label;
  final VoidCallback? onPressed;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        boxShadow: const [
          BoxShadow(color: _brand, blurRadius: 18),
        ],
      ),
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          backgroundColor: const Color(0xFF1A1A1A),
          foregroundColor: Colors.white,
          side: const BorderSide(color: _brand, width: 2),
          padding: const EdgeInsets.symmetric(horizontal: 36, vertical: 14),
        ),
        child: Text(label, style: _labelStyle(fontSize)),
      ),
    );
  }
}

// 10 · Loading — mirrors the owner's loading state with a spinner,
// otherwise behaves like a filled button.
class _LoadingButton extends StatelessWidget {
  const _LoadingButton(
      {required this.label,
      required this.onPressed,
      required this.loading,
      required this.fontSize});

  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      onPressed: loading ? null : onPressed,
      style: FilledButton.styleFrom(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
      child: loading
          ? const SizedBox.square(
              dimension: 22,
              child: CircularProgressIndicator(
                  strokeWidth: 2.5, color: Colors.white),
            )
          : Text(label, style: _labelStyle(fontSize)),
    );
  }
}
