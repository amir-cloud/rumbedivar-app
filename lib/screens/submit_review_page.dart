import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/router_support.dart';

import '../core/app_error.dart';
import '../providers/app_providers.dart';
import '../theme/negarshop_theme.dart';

/// Submit-a-review page: pick a star rating, write the text, save.
class SubmitReviewPage extends ConsumerStatefulWidget {
  const SubmitReviewPage(
      {super.key, required this.productId, this.productName = ''});
  final int productId;
  final String productName;

  @override
  ConsumerState<SubmitReviewPage> createState() => _SubmitReviewPageState();
}

class _SubmitReviewPageState extends ConsumerState<SubmitReviewPage> {
  final _formKey = GlobalKey<FormState>();
  final _ctrl = TextEditingController();
  int _rating = 5;
  bool _sending = false;
  String? _msg;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _sending = true;
      _msg = null;
    });
    final content = _ctrl.text.trim();
    final rating = _rating;
    final name = widget.productName.isNotEmpty
        ? widget.productName
        : ref
                .read(productDetailProvider(widget.productId))
                .maybeWhen(data: (p) => p?.name ?? '', orElse: () => '');
    try {
      await ref.read(catalogServiceProvider).submitReview(
            productId: widget.productId,
            rating: rating,
            content: content,
          );
      await ref.read(myReviewsProvider.notifier).record(
            productId: widget.productId,
            productName: name,
            rating: rating,
            content: content,
          );
      ref.invalidate(productReviewsProvider(widget.productId));
      if (!mounted) return;
      if (context.isPushedRoute) {
        context.pop();
      } else {
        setState(() => _msg = 'نظر شما ثبت شد و پس از تأیید نمایش داده می‌شود');
      }
    } on AppError catch (e) {
      if (!mounted) return;
      setState(() => _msg = e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _msg = 'ثبت نظر ناموفق بود');
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final name = widget.productName.isNotEmpty
        ? widget.productName
        : ref.watch(productDetailProvider(widget.productId)).maybeWhen(
            data: (p) => p?.name ?? '', orElse: () => '');
    final pageBackground = parseHexColor(ref.watch(bootProvider).maybeWhen(
          data: (b) => b.config.appearance.pageBackgroundColor,
          orElse: () => null,
        )) ??
        NegarColors.pageBg;
    return Scaffold(
      backgroundColor: pageBackground,
      appBar: AppBar(
        title: const Text('ثبت دیدگاه'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.popOrGo('/product/${widget.productId}'),
        ),
      ),
      body: Directionality(
        textDirection: TextDirection.rtl,
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (name.isNotEmpty) ...[
                Text(name,
                    style: const TextStyle(
                        fontSize: 15, fontWeight: FontWeight.w700)),
                const SizedBox(height: 16),
              ],
              const Text('امتیاز شما',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Row(
                children: [
                  for (var i = 1; i <= 5; i++)
                    IconButton(
                      tooltip: '$i',
                      icon: Icon(
                        i <= _rating ? Icons.star : Icons.star_border,
                        color: NegarColors.star,
                        size: 32,
                      ),
                      onPressed: () => setState(() => _rating = i),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _ctrl,
                maxLines: 5,
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'متن نظر را وارد کنید'
                    : null,
                decoration: InputDecoration(
                  labelText: 'نظر شما',
                  hintText: 'نظر خود را بنویسید...',
                  alignLabelWithHint: true,
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
              ),
              if (_msg != null) ...[
                const SizedBox(height: 12),
                Text(_msg!,
                    style: TextStyle(
                      color: _msg == 'نظر شما ثبت شد و پس از تأیید نمایش داده می‌شود'
                          ? Colors.green.shade700
                          : Theme.of(context).colorScheme.error,
                      fontWeight: FontWeight.w500,
                    )),
              ],
              const SizedBox(height: 20),
              SizedBox(
                height: 52,
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _sending ? null : _send,
                  child: Text(_sending ? 'در حال ثبت...' : 'ثبت دیدگاه'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
