import 'package:flutter/material.dart';

import 'demo_image.dart';

const _avatarSize = 64.0;
const _itemWidth = 80.0;
const _itemHeight = 92.0;
const _rowSpacing = 12.0;

/// Page-builder «categories» block: the selected categories as avatars
/// (round image + title underneath). [layout] 'single' is one scrollable
/// row; 'multi' is a two-row horizontally scrolling grid.
class CategoryAvatarSlider extends StatelessWidget {
  const CategoryAvatarSlider({
    super.key,
    required this.title,
    required this.categories,
    this.layout = 'single',
    this.onCategoryTap,
    this.onViewAll,
  });

  final String title;

  /// Category maps ({id, name, slug, image, count}) resolved by the plugin.
  final List<Map<String, dynamic>> categories;

  /// 'single' (one row) or 'multi' (two rows).
  final String layout;

  final ValueChanged<Map<String, dynamic>>? onCategoryTap;
  final VoidCallback? onViewAll;

  bool get _multi => layout == 'multi';

  @override
  Widget build(BuildContext context) {
    if (categories.isEmpty) return const SizedBox.shrink();
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (title.isNotEmpty)
            Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF202333),
                    ),
                  ),
                ),
                if (onViewAll != null)
                  InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: onViewAll,
                    child: const Padding(
                      padding:
                          EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'مشاهده همه',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF777777),
                            ),
                          ),
                          SizedBox(width: 4),
                          Icon(
                            Icons.arrow_forward,
                            size: 14,
                            color: Color(0xFF777777),
                            textDirection: TextDirection.rtl,
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          if (title.isNotEmpty) const SizedBox(height: 10),
          if (_multi)
            SizedBox(
              height: _itemHeight * 2 + _rowSpacing,
              child: GridView.builder(
                scrollDirection: Axis.horizontal,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: _rowSpacing,
                  crossAxisSpacing: _rowSpacing,
                  childAspectRatio: _itemWidth / _itemHeight,
                ),
                itemCount: categories.length,
                itemBuilder: (context, i) => _avatar(categories[i]),
              ),
            )
          else
            SizedBox(
              height: _itemHeight,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: categories.length,
                separatorBuilder: (_, _) =>
                    const SizedBox(width: _rowSpacing),
                itemBuilder: (context, i) => _avatar(categories[i]),
              ),
            ),
        ],
      ),
    );
  }

  Widget _avatar(Map<String, dynamic> c) {
    final id = c['id'];
    final image = '${c['image'] ?? ''}';
    return SizedBox(
      width: _itemWidth,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: id != null && onCategoryTap != null
            ? () => onCategoryTap!(c)
            : null,
        child: Column(
          children: [
            ClipOval(
              child: SizedBox.square(
                dimension: _avatarSize,
                child: image.isNotEmpty
                    ? DemoImage(url: image, borderRadius: 0)
                    : const Icon(Icons.category_outlined, size: 32),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              '${c['name'] ?? ''}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: Color(0xFF202333),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
