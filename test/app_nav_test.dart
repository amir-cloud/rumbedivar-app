import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:rumbedivar/models/landing.dart';
import 'package:rumbedivar/models/store_config.dart';
import 'package:rumbedivar/providers/app_providers.dart';
import 'package:rumbedivar/widgets/app_nav.dart';

Widget _buildNavTestApp({SupportConfig support = const SupportConfig()}) {
  return ProviderScope(
    overrides: [
      bootProvider.overrideWith(
        (ref) async => (
          store: const StoreInfo(),
          config: AppConfig(support: support),
          landing: const LandingData(),
        ),
      ),
    ],
    child: const MaterialApp(
      home: Scaffold(bottomNavigationBar: AppBottomNav(current: '/home')),
    ),
  );
}

void main() {
  testWidgets('navigation is icon-only and support matches the bar height', (
    tester,
  ) async {
    await tester.pumpWidget(_buildNavTestApp());
    await tester.pumpAndSettle();

    final homeLabel = find.text('خانه');
    expect(homeLabel, findsOneWidget);
    expect(
      tester
          .widget<Visibility>(
            find
                .ancestor(of: homeLabel, matching: find.byType(Visibility))
                .first,
          )
          .visible,
      isFalse,
    );
    expect(find.text('پشتیبانی'), findsNothing);
    expect(find.byTooltip('پشتیبانی'), findsOneWidget);
    expect(find.byIcon(Icons.support_agent), findsOneWidget);
    expect(
      tester.getSize(find.byKey(const ValueKey('app-bottom-nav-main'))).height,
      tester
          .getSize(find.byKey(const ValueKey('app-bottom-nav-support')))
          .height,
    );
  });

  testWidgets('support menu shows configured contact options', (tester) async {
    await tester.pumpWidget(
      _buildNavTestApp(
        support: const SupportConfig(
          whatsappEnabled: true,
          whatsappNumber: '989121234567',
          chatEnabled: true,
          chatTitle: 'گفتگوی آنلاین',
          chatUrl: 'https://chat.example.com',
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('app-bottom-nav-support')));
    await tester.pumpAndSettle();

    expect(find.text('راه‌های پشتیبانی'), findsOneWidget);
    expect(find.text('پرسش‌های متداول'), findsOneWidget);
    expect(find.text('واتساپ'), findsOneWidget);
    expect(find.text('گفتگوی آنلاین'), findsOneWidget);
  });
}
