import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../config/demo_config.dart';
import '../models/product.dart';
import '../widgets/input_styles/input_style.dart';
import '../widgets/input_styles/styled_field.dart';
import '../providers/app_providers.dart';
import '../widgets/demo_image.dart';
import '../widgets/search_hint.dart';
import '../widgets/product_cards/card_style.dart';
import '../widgets/product_cards/card_style_switcher.dart';
import '../widgets/product_cards/product_style_cards.dart';
import '../widgets/skeleton.dart';

/// Product search page (moved from catalog).
class SearchPage extends ConsumerStatefulWidget {
  const SearchPage({super.key, this.initialQuery, this.initialOnSale = false});

  /// Query handed over from the home search box (`/search?q=…`), if any.
  final String? initialQuery;

  /// Load only discounted products initially (`/search?on_sale=1`,
  /// e.g. the home «تخفیفات ویژه» view-all); text search then applies
  /// on top of the sale filter.
  final bool initialOnSale;

  @override
  ConsumerState<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends ConsumerState<SearchPage> {
  final _scroll = ScrollController();
  final _search = TextEditingController();
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    final q = widget.initialQuery?.trim() ?? '';
    if (q.isNotEmpty) {
      _search.text = q;
    }
    if (q.isNotEmpty || widget.initialOnSale) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _apply();
      });
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _scroll.dispose();
    _search.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scroll.position.pixels >= _scroll.position.maxScrollExtent - 400) {
      ref.read(searchProductsProvider.notifier).loadMore();
    }
  }

  void _apply() {
    final q = _search.text.trim();
    final onSale = widget.initialOnSale ? true : null;
    if (q.isEmpty) {
      ref
          .read(searchProductsProvider.notifier)
          .loadFirst(ProductQuery(onSale: onSale));
      return;
    }
    ref
        .read(searchProductsProvider.notifier)
        .loadFirst(ProductQuery(search: q, onSale: onSale));
  }

  @override
  Widget build(BuildContext context) {
    final demoStyle =
        kDemoMode ? ref.watch(inputStyleProvider) : InputStyleX.fromName(ref.watch(bootProvider).maybeWhen(data: (b) => b.config.appearance.inputStyle, orElse: () => null));
    final demoStyled = demoStyle != InputStyle.current;
    final state = ref.watch(searchProductsProvider);
    final clearButton = _search.text.isEmpty
        ? null
        : IconButton(
            icon: const Icon(Icons.clear),
            onPressed: () {
              _search.clear();
              _apply();
              setState(() {});
            },
          );
    // No hintText here: the rich hint widget below carries the placeholder
    // (hint + hintText cannot both be set).
    final InputDecoration decoration = demoStyled
        ? StyledField.decoration(
            demoStyle,
            icon: Icons.search,
            suffix: clearButton,
          )
        : InputDecoration(
            prefixIcon: const Icon(Icons.search),
            suffixIcon: clearButton,
            border:
                OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            isDense: true,
          );
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: StyledField.wrap(
              demoStyle,
              TextField(
                controller: _search,
                style: demoStyled
                    ? StyledField.textStyle(demoStyle)
                    : null,
                cursorColor: demoStyled
                    ? StyledField.cursorColor(demoStyle)
                    : null,
                decoration: decoration.copyWith(
                  hint: Builder(
                    builder: (context) => buildSearchHint(context, decoration,
                        highlightBrand: false),
                  ),
                ),
              textInputAction: TextInputAction.search,
              onChanged: (_) {
                setState(() {});
                _debounce?.cancel();
                _debounce = Timer(const Duration(milliseconds: 500), _apply);
              },
              onSubmitted: (_) => _apply(),
              ),
            ),
          ),
          Expanded(child: _body(state)),
        ],
      ),
    );
  }

  Widget _body(ProductsState state) {
    final hasQuery = _search.text.trim().isNotEmpty;
    if (!hasQuery &&
        !widget.initialOnSale &&
        state.items.isEmpty &&
        !state.loading &&
        state.error == null) {
      return const Center(child: Text('برای جستجو نام محصول را وارد کنید'));
    }
    if (widget.initialOnSale &&
        !hasQuery &&
        state.items.isEmpty &&
        state.error == null) {
      return const SkeletonGrid();
    }
    if (state.loading && state.items.isEmpty) {
      return const SkeletonGrid();
    }
    if (state.error != null && state.items.isEmpty) {
      final msg = state.error!.contains('endpoint_disabled')
          ? 'این بخش فعلاً غیرفعال است'
          : 'خطا در جستجو — دوباره تلاش کنید';
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(msg, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            ElevatedButton(onPressed: _apply, child: const Text('تلاش مجدد')),
          ],
        ),
      );
    }
    if (state.items.isEmpty) {
      return const Center(child: Text('محصولی یافت نشد'));
    }
    // Demo builds preview the live switcher; real builds use the server
    // card style (ecommerce keeps the production grid).
    final cardStyle = kDemoMode
        ? ref.watch(productCardStyleProvider)
        : ProductCardStyleX.fromName(ref.watch(bootProvider).maybeWhen(
            data: (b) => b.config.appearance.productCardStyle,
            orElse: () => null,
          ));
    if (kDemoMode || cardStyle != ProductCardStyle.ecommerce) {
      final style = cardStyle;
      final catNames = ref.watch(categoriesProvider).maybeWhen(
            data: (list) => {for (final c in list) c.id: c.name},
            orElse: () => const <int, String>{},
          );
      return Column(
        children: [
          if (kDemoMode)
            const Padding(
              padding: EdgeInsets.fromLTRB(12, 0, 12, 4),
              child: CardStyleSwitcher(),
            ),
          Expanded(
            child: ListView.separated(
              controller: _scroll,
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
              itemCount: state.items.length + (state.hasMore ? 1 : 0),
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (_, i) {
                if (i >= state.items.length) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: CircularProgressIndicator(),
                    ),
                  );
                }
                final p = state.items[i];
                final sub = p.categoryIds.isNotEmpty
                    ? (catNames[p.categoryIds.first] ?? '')
                    : '';
                return ProductStyleCard(
                  product: p,
                  style: style,
                  subtitle: sub,
                );
              },
            ),
          ),
        ],
      );
    }
    return GridView.builder(
      controller: _scroll,
      padding: const EdgeInsets.all(12),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 0.72,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
      ),
      itemCount: state.items.length + (state.hasMore ? 1 : 0),
      itemBuilder: (_, i) {
        if (i >= state.items.length) {
          return const Center(child: CircularProgressIndicator());
        }
        return _card(state.items[i]);
      },
    );
  }

  Widget _card(Product p) {
    return InkWell(
      onTap: () => context.push('/product/${p.id}'),
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: p.image.isNotEmpty
                  ? DemoImage(url: p.image, borderRadius: 0)
                  : const Icon(Icons.image),
            ),
            Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(p.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 4),
                  Text(
                    p.price.isNotEmpty ? p.price : '-',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
