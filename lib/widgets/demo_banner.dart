import 'package:flutter/material.dart';

/// Small "demo" pill shown in app bars when DEMO_MODE is on.
class DemoBanner extends StatelessWidget {
  const DemoBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsetsDirectional.only(end: 8),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.amber.shade700,
        borderRadius: BorderRadius.circular(999),
      ),
      child: const Text(
        'نسخه نمایشی • آفلاین',
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Colors.white),
        textDirection: TextDirection.rtl,
      ),
    );
  }
}
