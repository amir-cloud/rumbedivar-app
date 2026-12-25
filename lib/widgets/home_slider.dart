import 'dart:async';

import 'package:flutter/material.dart';

import '../models/landing.dart';
import 'demo_image.dart';

/// How a [HomeSlide]'s tap target should be opened.
enum SlideLinkKind { none, internal, external }

class SlideLinkTarget {
  const SlideLinkTarget(this.kind, this.value);

  final SlideLinkKind kind;

  /// In-app route ('/catalog') for [SlideLinkKind.internal],
  /// absolute URL for [SlideLinkKind.external], '' for none.
  final String value;
}

/// Resolves a slide target to an in-app route or an external URL.
/// '/catalog' stays internal; 'https://…' (or a bare 'example.com/…')
/// opens externally; anything else is treated as an in-app route.
SlideLinkTarget resolveSlideLink(HomeSlide slide) {
  final t = slide.target;
  if (t.isEmpty) return const SlideLinkTarget(SlideLinkKind.none, '');
  if (t.startsWith('/')) return SlideLinkTarget(SlideLinkKind.internal, t);
  final uri = Uri.tryParse(t);
  if (uri != null && (uri.scheme == 'http' || uri.scheme == 'https')) {
    return SlideLinkTarget(SlideLinkKind.external, t);
  }
  if (!t.contains(' ') && t.contains('.')) {
    return SlideLinkTarget(SlideLinkKind.external, 'https://$t');
  }
  return SlideLinkTarget(SlideLinkKind.internal, '/$t');
}

/// Image carousel for the home screen (WP-driven slides).
/// Taps are handed back via [onTap]; the caller owns navigation
/// (in-app routes vs external browser). Autoplay is disabled by
/// default; pass [autoPlayInterval] to enable it.
class HomeSlider extends StatefulWidget {
  const HomeSlider({
    super.key,
    required this.slides,
    this.onTap,
    this.autoPlayInterval = Duration.zero,
  });

  final List<HomeSlide> slides;
  final ValueChanged<HomeSlide>? onTap;

  /// Autoplay cadence; [Duration.zero] disables autoplay.
  final Duration autoPlayInterval;

  @override
  State<HomeSlider> createState() => _HomeSliderState();
}

class _HomeSliderState extends State<HomeSlider> {
  final _controller = PageController();
  Timer? _timer;
  int _index = 0;

  @override
  void initState() {
    super.initState();
    if (widget.slides.length > 1 && widget.autoPlayInterval > Duration.zero) {
      _timer = Timer.periodic(widget.autoPlayInterval, (_) {
        if (!_controller.hasClients || widget.slides.isEmpty) return;
        final next = (_index + 1) % widget.slides.length;
        _controller.animateToPage(
          next,
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeOut,
        );
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final slides = widget.slides;
    if (slides.isEmpty) return const SizedBox.shrink();
    return AspectRatio(
      aspectRatio: 16 / 9,
      child: Stack(
        children: [
          PageView.builder(
            controller: _controller,
            itemCount: slides.length,
            onPageChanged: (i) => setState(() => _index = i),
            itemBuilder: (context, i) {
              final slide = slides[i];
              return InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: slide.hasLink
                    ? () => widget.onTap?.call(slide)
                    : null,
                child: DemoImage(
                  url: slide.image,
                  borderRadius: 16,
                  fit: BoxFit.cover,
                ),
              );
            },
          ),
          if (slides.length > 1)
            Positioned(
              left: 0,
              right: 0,
              bottom: 10,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(slides.length, (i) {
                  final active = i == _index;
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: active ? 22 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: active
                          ? Colors.white
                          : Colors.white.withValues(alpha: 0.45),
                      borderRadius: BorderRadius.circular(8),
                    ),
                  );
                }),
              ),
            ),
        ],
      ),
    );
  }
}
