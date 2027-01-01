import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'config/bundled_config.dart';
import 'config/demo_config.dart';
import 'core/page_transitions.dart';
import 'core/router_support.dart';
import 'demo/demo_services.dart';
import 'providers/app_providers.dart';
import 'screens/account_info_page.dart';
import 'screens/addresses_page.dart';
import 'screens/blog_post_page.dart';
import 'screens/favorites_page.dart';
import 'screens/cart_page.dart';
import 'screens/catalog_page.dart';
import 'screens/category_products_page.dart';
import 'screens/checkout_page.dart';
import 'screens/home_page.dart';
import 'screens/login_page.dart';
import 'screens/loyalty_club_page.dart';
import 'screens/notifications_page.dart';
import 'screens/onboarding_page.dart';
import 'screens/order_detail_page.dart';
import 'screens/order_invoice_page.dart';
import 'screens/orders_page.dart';
import 'screens/otp_login_page.dart';
import 'screens/product_detail_page.dart';
import 'screens/product_reviews_page.dart';
import 'screens/profile_page.dart';
import 'screens/reviews_qa_page.dart';
import 'screens/submit_review_page.dart';
import 'screens/register_page.dart';
import 'screens/search_page.dart';
import 'screens/splash_page.dart';
import 'services/cart_service.dart';
import 'theme/negarshop_theme.dart';
import 'widgets/animated_brand_background.dart';
import 'widgets/app_nav.dart';
import 'widgets/exit_confirm_scope.dart';
import 'widgets/button_styles/button_style.dart';
import 'widgets/home_styles/home_style.dart';
import 'widgets/input_styles/input_style.dart';
import 'widgets/product_cards/card_style.dart';
import 'widgets/shell_app_bar.dart';

GoRouter createRouter(AuthState authState, {String initialLocation = '/splash'}) {
  final router = GoRouter(
    initialLocation: initialLocation,
    refreshListenable: authState,
    redirect: (context, state) {
      if (!authState.ready) return null;
      final loggingIn = state.matchedLocation == '/login' ||
          state.matchedLocation == '/register' ||
          state.matchedLocation == '/otp' ||
          state.matchedLocation == '/splash' ||
          state.matchedLocation == '/onboarding';
      if (!authState.loggedIn && !loggingIn) return '/login';
      return null;
    },
    routes: [
      GoRoute(
        path: '/',
        redirect: (_, _) => '/splash',
      ),
      GoRoute(
        path: '/splash',
        pageBuilder: (context, state) => directionalSlidePage(
          state: state,
          child: const SplashPage(),
        ),
      ),
      GoRoute(
        path: '/onboarding',
        pageBuilder: (context, state) => directionalSlidePage(
          state: state,
          child: const OnboardingPage(),
        ),
      ),
      ShellRoute(
        pageBuilder: (context, state, child) => CustomTransitionPage<void>(
          key: state.pageKey,
          child: AnnotatedRegion<SystemUiOverlayStyle>(
            value: const SystemUiOverlayStyle(
              systemNavigationBarColor: Color(0xFFF83389),
              systemNavigationBarIconBrightness: Brightness.light,
              systemNavigationBarDividerColor: Colors.transparent,
              statusBarColor: Colors.transparent,
              statusBarIconBrightness: Brightness.light,
            ),
            child: Scaffold(
              backgroundColor: Colors.transparent,
              body: AnimatedBrandBackground(child: child),
            ),
          ),
          transitionDuration: Duration.zero,
          reverseTransitionDuration: Duration.zero,
          transitionsBuilder: (context, animation, secondaryAnimation, child) => child,
        ),
        routes: [
          GoRoute(
            path: '/login',
            pageBuilder: (context, state) => directionalSlidePage(
              state: state,
              child: const LoginPage(),
            ),
          ),
          GoRoute(
            path: '/register',
            pageBuilder: (context, state) => directionalSlidePage(
              state: state,
              child: const RegisterPage(),
            ),
          ),
          GoRoute(
            path: '/otp',
            pageBuilder: (context, state) => directionalSlidePage(
              state: state,
              child: const OtpLoginPage(),
            ),
          ),
        ],
      ),
      ShellRoute(
        builder: (context, state, child) {
          return AnnotatedRegion<SystemUiOverlayStyle>(
            value: const SystemUiOverlayStyle(
              systemNavigationBarColor: Colors.white,
              systemNavigationBarIconBrightness: Brightness.dark,
              systemNavigationBarDividerColor: Colors.transparent,
              statusBarColor: Colors.transparent,
              statusBarIconBrightness: Brightness.dark,
            ),
            child: ExitConfirmScope(
              location: state.uri.path,
              child: Scaffold(
                appBar: ShellAppBar(location: state.uri.path),
                body: child,
                bottomNavigationBar: const AppBottomNav(),
              ),
            ),
          );
        },
        routes: [
          GoRoute(
            path: '/home',
            pageBuilder: (context, state) => directionalSlidePage(
              state: state,
              child: const HomePage(),
            ),
          ),
          GoRoute(
            path: '/catalog',
            pageBuilder: (context, state) => directionalSlidePage(
              state: state,
              child: const CatalogPage(),
            ),
          ),
          GoRoute(
            path: '/search',
            pageBuilder: (context, state) => directionalSlidePage(
              state: state,
              child: SearchPage(
                initialQuery: state.uri.queryParameters['q'],
                initialOnSale:
                    state.uri.queryParameters['on_sale'] == '1',
              ),
            ),
          ),
          GoRoute(
            path: '/cart',
            pageBuilder: (context, state) => directionalSlidePage(
              state: state,
              child: const CartPage(),
            ),
          ),
          GoRoute(
            path: '/orders',
            pageBuilder: (context, state) => directionalSlidePage(
              state: state,
              child: const OrdersPage(),
            ),
          ),
          GoRoute(
            path: '/category/:id',
            pageBuilder: (context, state) {
              final id = state.pathParameters['id'] ?? '';
              final name = state.extra is String ? state.extra as String : null;
              return directionalSlidePage(
                state: state,
                child: CategoryProductsPage(categoryId: id, categoryName: name),
              );
            },
          ),
          GoRoute(
            path: '/profile',
            pageBuilder: (context, state) => directionalSlidePage(
              state: state,
              child: const ProfilePage(),
            ),
          ),
          GoRoute(
            path: '/profile/info',
            pageBuilder: (context, state) => directionalSlidePage(
              state: state,
              child: const AccountInfoPage(),
            ),
          ),
          GoRoute(
            path: '/profile/addresses',
            pageBuilder: (context, state) => directionalSlidePage(
              state: state,
              child: const AddressesPage(),
            ),
          ),
          GoRoute(
            path: '/profile/reviews-qa',
            pageBuilder: (context, state) => directionalSlidePage(
              state: state,
              child: const ReviewsQaPage(),
            ),
          ),
          GoRoute(
            path: '/favorites',
            pageBuilder: (context, state) => directionalSlidePage(
              state: state,
              child: const FavoritesPage(),
            ),
          ),
          GoRoute(
            path: '/notifications',
            pageBuilder: (context, state) => directionalSlidePage(
              state: state,
              child: const NotificationsPage(),
            ),
          ),
          GoRoute(
            path: '/loyalty',
            pageBuilder: (context, state) => directionalSlidePage(
              state: state,
              child: const LoyaltyClubPage(),
            ),
          ),
        ],
      ),
      GoRoute(
        path: '/product/:id',
        pageBuilder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '');
          if (id == null || id <= 0) {
            return directionalSlidePage(
              state: state,
              child: const FriendlyErrorPage(
                  message: 'محصول یا سفارش یافت نشد',
                  code: 'not_found'),
            );
          }
          return directionalSlidePage(
            state: state,
            child: BackFallbackScope(
              fallback: '/catalog',
              child: ProductDetailPage(id: id),
            ),
          );
        },
      ),
      GoRoute(
        path: '/product/:id/reviews',
        pageBuilder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '');
          if (id == null || id <= 0) {
            return directionalSlidePage(
              state: state,
              child: const FriendlyErrorPage(
                  message: 'محصول یافت نشد', code: 'not_found'),
            );
          }
          final name = state.extra is String ? state.extra as String : '';
          return directionalSlidePage(
            state: state,
            child: BackFallbackScope(
              fallback: '/product/$id',
              child: ProductReviewsPage(productId: id, productName: name),
            ),
          );
        },
      ),
      GoRoute(
        path: '/product/:id/reviews/new',
        pageBuilder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '');
          if (id == null || id <= 0) {
            return directionalSlidePage(
              state: state,
              child: const FriendlyErrorPage(
                  message: 'محصول یافت نشد', code: 'not_found'),
            );
          }
          final name = state.extra is String ? state.extra as String : '';
          return directionalSlidePage(
            state: state,
            child: BackFallbackScope(
              fallback: '/product/$id',
              child: SubmitReviewPage(productId: id, productName: name),
            ),
          );
        },
      ),
      GoRoute(
        path: '/blog/:id',
        pageBuilder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '');
          if (id == null || id <= 0) {
            return directionalSlidePage(
              state: state,
              child: const FriendlyErrorPage(
                  message: 'نوشته یافت نشد', code: 'not_found'),
            );
          }
          return directionalSlidePage(
            state: state,
            child: BackFallbackScope(
              fallback: '/home',
              child: BlogPostPage(id: id),
            ),
          );
        },
      ),
      GoRoute(
        path: '/checkout',
        pageBuilder: (context, state) => directionalSlidePage(
          state: state,
          child: const CheckoutPage(),
        ),
      ),
      GoRoute(
        path: '/orders/:id',
        pageBuilder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '');
          if (id == null || id <= 0) {
            return directionalSlidePage(
              state: state,
              child: const FriendlyErrorPage(
                  message: 'محصول یا سفارش یافت نشد',
                  code: 'not_found'),
            );
          }
          return directionalSlidePage(
            state: state,
            child: BackFallbackScope(
              fallback: '/orders',
              child: OrderDetailPage(id: id),
            ),
          );
        },
      ),
      GoRoute(
        path: '/orders/:id/invoice',
        pageBuilder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '');
          if (id == null || id <= 0) {
            return directionalSlidePage(
              state: state,
              child: const FriendlyErrorPage(
                  message: 'سفارش یافت نشد', code: 'not_found'),
            );
          }
          return directionalSlidePage(
            state: state,
            child: BackFallbackScope(
              fallback: '/orders/$id',
              child: OrderInvoicePage(id: id),
            ),
          );
        },
      ),
    ],
    errorPageBuilder: (context, state) => directionalSlidePage(
      state: state,
      child: const FriendlyErrorPage(
          message: 'خطایی رخ داد — دوباره تلاش کنید', code: 'unknown'),
    ),
  );
  watchRouterForDirection(router);
  return router;
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    if (kDebugMode) debugPrint(details.toString());
  };
  ErrorWidget.builder = (details) => const MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: FriendlyErrorPage(
              message: 'خطایی رخ داد — دوباره تلاش کنید', code: 'unknown'),
        ),
      );
  await appAuthState.boot();
  final overrides = <Override>[
    if (!kDemoMode)
      cartServiceProvider.overrideWith(
        (ref) => WooCommerceCartService(ref.watch(apiClientProvider)),
      ),
    if (kDemoMode) ...[
      authServiceProvider.overrideWithValue(DemoAuthService()),
      storeServiceProvider.overrideWithValue(DemoStoreService()),
      catalogServiceProvider.overrideWithValue(DemoCatalogService()),
      checkoutServiceProvider.overrideWithValue(DemoCheckoutService()),
      ordersServiceProvider.overrideWithValue(DemoOrdersService()),
      customerServiceProvider.overrideWithValue(DemoCustomerService()),
      notificationsServiceProvider
          .overrideWithValue(DemoNotificationsService()),
      loyaltyServiceProvider.overrideWithValue(DemoLoyaltyService()),
      blogServiceProvider.overrideWithValue(DemoBlogService()),
    ],
  ];
  if (kDemoMode) {
    // Demo styles load from bundled assets/config.json; the live
    // switchers remain as runtime overrides on top of these values.
    final appearance = (await loadBundledConfig()).appearance;
    overrides.addAll([
      homeStyleProvider
          .overrideWith((ref) => HomeStyleX.fromName(appearance.homeStyle)),
      productCardStyleProvider.overrideWith(
          (ref) => ProductCardStyleX.fromName(appearance.productCardStyle)),
      inputStyleProvider
          .overrideWith((ref) => InputStyleX.fromName(appearance.inputStyle)),
      buttonStyleProvider.overrideWith(
          (ref) => AppButtonStyleX.fromName(appearance.buttonStyle)),
    ]);
  }
  runApp(ProviderScope(
    overrides: overrides,
    child: MainApp(router: createRouter(appAuthState)),
  ));
}

class MainApp extends ConsumerWidget {
  const MainApp({super.key, required this.router});
  final GoRouter router;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pageBackground = parseHexColor(ref.watch(bootProvider).maybeWhen(
          data: (b) => b.config.appearance.pageBackgroundColor,
          orElse: () => null,
        ));
    final theme = ThemeData(
      useMaterial3: true,
      fontFamily: 'IRANSans',
      fontFamilyFallback: const ['Vazirmatn', 'sans-serif'],
      iconTheme: const IconThemeData(color: Colors.black),
      primaryIconTheme: const IconThemeData(color: Colors.black),
      iconButtonTheme: const IconButtonThemeData(
        style: ButtonStyle(
          foregroundColor: WidgetStatePropertyAll(Colors.black),
        ),
      ),
      // No scrolled-under tint/elevation: bars keep a constant color
      // while content scrolls beneath them.
      appBarTheme: const AppBarThemeData(
        scrolledUnderElevation: 0,
        iconTheme: IconThemeData(color: Colors.black),
        actionsIconTheme: IconThemeData(color: Colors.black),
      ),
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFFC30960),
        brightness: Brightness.light,
      ),
    );
    final darkTheme = ThemeData(
      useMaterial3: true,
      fontFamily: 'IRANSans',
      fontFamilyFallback: const ['Vazirmatn', 'sans-serif'],
      iconTheme: const IconThemeData(color: Colors.black),
      primaryIconTheme: const IconThemeData(color: Colors.black),
      iconButtonTheme: const IconButtonThemeData(
        style: ButtonStyle(
          foregroundColor: WidgetStatePropertyAll(Colors.black),
        ),
      ),
      appBarTheme: const AppBarThemeData(
        scrolledUnderElevation: 0,
        iconTheme: IconThemeData(color: Colors.black),
        actionsIconTheme: IconThemeData(color: Colors.black),
      ),
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFFC30960),
        brightness: Brightness.dark,
      ),
    );
    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      routerConfig: router,
      locale: const Locale('fa', 'IR'),
      supportedLocales: const [Locale('fa', 'IR'), Locale('en', 'US')],
      localizationsDelegates: [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      builder: (context, child) => Directionality(
        textDirection: TextDirection.rtl,
        child: child ?? const SizedBox.shrink(),
      ),
      theme: pageBackground == null
          ? theme
          : theme.copyWith(scaffoldBackgroundColor: pageBackground),
      darkTheme: pageBackground == null
          ? darkTheme
          : darkTheme.copyWith(scaffoldBackgroundColor: pageBackground),
      themeMode: ThemeMode.system,
    );
  }
}
