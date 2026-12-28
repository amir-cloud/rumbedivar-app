import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rumbedivar/demo/demo_services.dart';
import 'package:rumbedivar/models/customer.dart';
import 'package:rumbedivar/providers/app_providers.dart';
import 'package:rumbedivar/screens/account_info_page.dart';
import 'package:rumbedivar/screens/addresses_page.dart';
import 'package:rumbedivar/screens/profile_page.dart';
import 'package:rumbedivar/screens/reviews_qa_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _pumpPage(
  WidgetTester tester,
  Widget page, {
  List<Override> extraOverrides = const [],
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authServiceProvider.overrideWithValue(DemoAuthService()),
        catalogServiceProvider.overrideWithValue(DemoCatalogService()),
        customerServiceProvider.overrideWithValue(DemoCustomerService()),
        storeServiceProvider.overrideWithValue(DemoStoreService()),
        ...extraOverrides,
      ],
      child: MaterialApp(home: Scaffold(body: page)),
    ),
  );
  for (var i = 0; i < 15; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
  });

  test('Customer parses national code/birth date and round-trips update',
      () {
    final c = Customer.fromJson(const {
      'customer': {
        'id': 3,
        'username': 'demo',
        'national_code': '0012345678',
        'birth_date': '1370/01/01',
      },
    });
    expect(c.nationalCode, '0012345678');
    expect(c.birthDate, '1370/01/01');
    expect(c.toUpdate()['national_code'], '0012345678');
    expect(c.toUpdate()['date_of_birth'], '1370/01/01');
    expect(const Customer().toUpdate(), isNot(contains('national_code')));
  });

  testWidgets('profile is a menu: account info, addresses, reviews & Q&A',
      (tester) async {
    await _pumpPage(tester, const ProfilePage());

    expect(find.text('اطلاعات حساب کاربری'), findsOneWidget);
    expect(find.text('آدرس‌ها'), findsOneWidget);
    expect(find.text('دیدگاه‌ها و پرسش و پاسخ'), findsOneWidget);
    expect(find.text('سفارش‌های من'), findsOneWidget);
    expect(find.textContaining('محصولات مورد علاقه'), findsOneWidget);
    // The profile form itself moved to its own page.
    expect(find.text('ذخیره'), findsNothing);
  });

  testWidgets('account info page shows the user form', (tester) async {
    await _pumpPage(tester, const AccountInfoPage());

    expect(find.text('نام'), findsWidgets);
    expect(find.text('نام خانوادگی'), findsWidgets);
    expect(find.text('ایمیل'), findsWidgets);
    expect(find.text('موبایل'), findsWidgets);
    expect(find.text('کد ملی'), findsWidgets);
    expect(find.text('تاریخ تولد'), findsWidgets);
    expect(find.text('سال'), findsOneWidget);
    expect(find.text('ماه'), findsOneWidget);
    expect(find.text('روز'), findsOneWidget);
    expect(find.text('اطلاعات شناسایی'), findsOneWidget);
    expect(find.text('اطلاعات تماس'), findsOneWidget);
    expect(find.text('ذخیره'), findsOneWidget);
  });

  testWidgets('addresses page: empty state, add sheet with map, manual entry',
      (tester) async {
    await _pumpPage(tester, const AddressesPage());

    // Demo customer has no addresses yet: empty state + add button.
    expect(find.text('هنوز آدرسی ثبت نشده است'), findsOneWidget);
    expect(find.text('+ افزودن آدرس'), findsOneWidget);
    expect(find.text('برای ارسال سفارش باید موقعیت مکانی را دقیق ثبت کنید.'),
        findsOneWidget);
    expect(find.text('آدرس صورتحساب'), findsNothing);

    await tester.tap(find.text('+ افزودن آدرس'));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byType(FlutterMap), findsOneWidget);
    // The accuracy note is under the add button and inside the sheet.
    expect(find.text('برای ارسال سفارش باید موقعیت مکانی را دقیق ثبت کنید.'),
        findsNWidgets(2));
    expect(find.text('جستجوی استان، شهر و محله ...'), findsOneWidget);
    expect(find.text('موقعیت من'), findsOneWidget);
    expect(find.byIcon(Icons.my_location), findsOneWidget);
    expect(find.text('ثبت دستی آدرس'), findsOneWidget);
    expect(find.text('ثبت موقعیت مکانی'), findsOneWidget);

    await tester.tap(find.text('ثبت دستی آدرس'));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    // Single address form (no billing/shipping split), all required.
    expect(find.text('آدرس صورتحساب'), findsNothing);
    expect(find.text('آدرس تحویل'), findsNothing);
    // Paired two-per-row fields, each label starred as required.
    expect(find.textContaining('نام'), findsWidgets);
    expect(find.textContaining('استان'), findsWidgets);
    expect(find.textContaining('شهر'), findsOneWidget);
    expect(find.textContaining('پلاک'), findsOneWidget);
    // واحد is optional: plain label, no asterisk.
    expect(find.text('واحد'), findsOneWidget);
    expect(find.textContaining('کد پستی'), findsOneWidget);
    // Neighborhood (محله) is auto-filled from the picked location.
    expect(find.text('محله'), findsOneWidget);
    // Province placeholder is '-' and the address field shows an example.
    expect(find.text('-'), findsWidgets);
    expect(find.text('مثال: خیابان ،کوچه و جزئیات آدرس'), findsOneWidget);

    // استان/شهر are selects: pick Tehran province, then a city.
    final dropdowns = find.byType(DropdownButtonFormField<String>);
    expect(dropdowns, findsNWidgets(2));
    await tester.scrollUntilVisible(
      dropdowns.first,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(dropdowns.first);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('تهران').last);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.ensureVisible(dropdowns.last);
    await tester.tap(dropdowns.last);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('شهریار').last);
    await tester.pump(const Duration(milliseconds: 300));
    expect(
      tester
          .widget<DropdownButtonFormField<String>>(dropdowns.last)
          .initialValue,
      'شهریار',
    );
    await tester.scrollUntilVisible(
      find.text('افزودن آدرس جدید'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('افزودن آدرس جدید'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('reviews & Q&A page lists my reviews', (tester) async {
    await _pumpPage(
      tester,
      const ReviewsQaPage(),
      extraOverrides: [
        myReviewsProvider.overrideWith(
          (ref) => MyReviewsNotifier.withItems(const [
            MyReview(
              productId: 101,
              productName: 'کرم مرطوب‌کننده آلوئه‌ورا',
              rating: 5,
              content: 'عالی بود، راضی‌ام',
              date: '2026-01-01',
            ),
          ]),
        ),
      ],
    );

    // Two top tabs: reviews (default) and Q&A.
    expect(find.text('دیدگاه‌ها'), findsOneWidget);
    expect(find.text('پرسش و پاسخ'), findsOneWidget);
    expect(find.text('کرم مرطوب‌کننده آلوئه‌ورا'), findsOneWidget);
    expect(find.text('عالی بود، راضی‌ام'), findsOneWidget);

    await tester.tap(find.text('پرسش و پاسخ'));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.textContaining('برای ثبت پرسش'), findsOneWidget);
    expect(find.text('رفتن به فروشگاه'), findsOneWidget);
  });

  testWidgets('reviews & Q&A page shows empty state with no reviews',
      (tester) async {
    await _pumpPage(tester, const ReviewsQaPage());

    expect(find.text('هنوز دیدگاهی ثبت نکرده‌اید'), findsOneWidget);
  });
}
