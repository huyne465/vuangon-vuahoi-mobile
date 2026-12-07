import 'dart:async';

import 'package:flutter/material.dart';

import 'catalog.dart';
import 'core/constants/themes/app_theme.dart';

const _tabular = [FontFeature.tabularFigures()];

class DiscoverScreen extends StatefulWidget {
  const DiscoverScreen({super.key, required this.catalog, required this.onOpen});
  final CatalogApi catalog;
  final void Function(Bag bag) onOpen;

  @override
  State<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends State<DiscoverScreen> {
  String? _category;
  BagSort _sort = BagSort.soonest;
  String _q = '';
  Timer? _debounce;
  late Future<List<Bag>> _bags = _load();

  bool get _filtered => _category != null || _sort != BagSort.soonest;

  Future<List<Bag>> _load() => widget.catalog.bags(category: _category, sort: _sort, q: _q.trim());

  void _reload() => setState(() {
        _bags = _load();
      });

  void _onSearch(String text) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      _q = text;
      _reload();
    });
  }

  Future<void> _openFilters() async {
    final picked = await showModalBottomSheet<(String?, BagSort)>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true, // size to content instead of the default 9/16 of the screen
      builder: (_) => _FilterSheet(category: _category, sort: _sort),
    );
    if (picked == null) return;
    _category = picked.$1;
    _sort = picked.$2;
    _reload();
  }

  void _clearFilters() {
    _category = null;
    _sort = BagSort.soonest;
    _reload();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Khám phá')),
        body: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Row(children: [
              Expanded(
                child: TextField(
                  onChanged: _onSearch,
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    hintText: 'Tìm món, quán hoặc quận',
                    prefixIcon: const Icon(Icons.search),
                    filled: true,
                    fillColor: AppColors.surface,
                    contentPadding: const EdgeInsets.symmetric(vertical: 12),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Badge(
                isLabelVisible: _filtered,
                smallSize: 8,
                backgroundColor: AppColors.primary,
                child: IconButton.filledTonal(
                  tooltip: 'Bộ lọc',
                  onPressed: _openFilters,
                  icon: const Icon(Icons.tune),
                ),
              ),
            ]),
          ),
          if (_filtered)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Wrap(spacing: 8, children: [
                  if (_category != null)
                    InputChip(
                      label: Text(categoryLabels[_category]!),
                      deleteIcon: const Icon(Icons.close, size: 18),
                      onDeleted: () {
                        _category = null;
                        _reload();
                      },
                    ),
                  if (_sort != BagSort.soonest)
                    InputChip(
                      label: Text(_sort.label),
                      deleteIcon: const Icon(Icons.close, size: 18),
                      onDeleted: () {
                        _sort = BagSort.soonest;
                        _reload();
                      },
                    ),
                ]),
              ),
            ),
          Expanded(
            child: FutureBuilder(
              future: _bags,
              builder: (context, snap) {
                // A new search keeps the previous results on screen with a thin progress bar.
                final loading = snap.connectionState != ConnectionState.done;
                return Column(children: [
                  SizedBox(height: 2, child: loading && snap.hasData ? const LinearProgressIndicator() : null),
                  Expanded(
                    child: RefreshIndicator(
                      onRefresh: () {
                        _reload();
                        return _bags;
                      },
                      child: _body(snap, loading),
                    ),
                  ),
                ]);
              },
            ),
          ),
        ]),
      );

  Widget _body(AsyncSnapshot<List<Bag>> snap, bool loading) {
    const physics = AlwaysScrollableScrollPhysics();
    const padding = EdgeInsets.fromLTRB(16, 8, 16, 24);
    if (snap.hasError && !loading) {
      return ListView(physics: physics, padding: padding, children: [
        _Message(
          icon: Icons.wifi_off_rounded,
          title: 'Chưa tải được túi hôm nay',
          body: 'Kiểm tra kết nối mạng rồi thử lại.',
          action: FilledButton.tonal(onPressed: _reload, child: const Text('Thử lại')),
        ),
      ]);
    }
    final bags = snap.data;
    if (bags == null) {
      return ListView(physics: physics, padding: padding, children: const [_SkeletonCard(), _SkeletonCard()]);
    }
    if (bags.isEmpty) {
      return ListView(physics: physics, padding: padding, children: [
        _filtered || _q.trim().isNotEmpty
            ? _Message(
                icon: Icons.search_off_rounded,
                title: 'Không có túi khớp bộ lọc',
                body: 'Thử bỏ bớt bộ lọc hoặc tìm từ khác.',
                action: _filtered ? TextButton(onPressed: _clearFilters, child: const Text('Xoá bộ lọc')) : null,
              )
            : const _Message(
                icon: Icons.shopping_bag_outlined,
                title: 'Chưa có túi nào mở bán',
                body: 'Các quán thường mở bán túi vào buổi chiều. Kéo xuống để tải lại.',
              ),
      ]);
    }
    return ListView.builder(
      physics: physics,
      padding: padding,
      itemCount: bags.length + 1,
      itemBuilder: (context, i) => i == 0
          ? Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                'Hôm nay · ${bags.length} túi đang mở',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.muted),
              ),
            )
          : _BagCard(bag: bags[i - 1], onTap: () => widget.onOpen(bags[i - 1])),
    );
  }
}

class _BagCard extends StatelessWidget {
  const _BagCard({required this.bag, required this.onTap});
  final Bag bag;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final store = bag.store.district == null ? bag.store.name : '${bag.store.name} · ${bag.store.district}';
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 0,
      color: Colors.white,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.line),
      ),
      child: InkWell(
        onTap: onTap,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          AspectRatio(
            aspectRatio: 16 / 10,
            child: Stack(fit: StackFit.expand, children: [
              BagImage(url: bag.imageMd),
              Positioned(left: 12, top: 12, child: StockBadge(quantityLeft: bag.quantityLeft)),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(store,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.bodySmall?.copyWith(color: AppColors.muted)),
              const SizedBox(height: 2),
              Text(bag.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: text.titleMedium?.copyWith(fontWeight: FontWeight.w600, color: AppColors.ink)),
              const SizedBox(height: 12),
              // Wrap, not Row: with large text the price drops under the pickup time instead of overflowing.
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.end,
                spacing: 12,
                runSpacing: 8,
                children: [
                  Row(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.schedule, size: 16, color: AppColors.muted),
                    const SizedBox(width: 6),
                    Flexible(child: Text('Nhận ${bag.pickupWindow}', style: text.bodyMedium?.copyWith(color: AppColors.ink))),
                  ]),
                  PriceBlock(bag: bag),
                ],
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}

/// Bag photo with a calm placeholder while loading and a fallback if it fails.
class BagImage extends StatelessWidget {
  const BagImage({super.key, required this.url});
  final String url;

  @override
  Widget build(BuildContext context) => Image.network(
        url,
        fit: BoxFit.cover,
        excludeFromSemantics: true, // the bag name next to it says what it is
        loadingBuilder: (context, child, progress) =>
            progress == null ? child : const ColoredBox(color: AppColors.surface),
        errorBuilder: (context, error, stack) => const ColoredBox(
          color: AppColors.soft,
          child: Center(child: Icon(Icons.shopping_bag_outlined, size: 40, color: AppColors.primary)),
        ),
      );
}

class StockBadge extends StatelessWidget {
  const StockBadge({super.key, required this.quantityLeft});
  final int quantityLeft;

  @override
  Widget build(BuildContext context) {
    final last = quantityLeft == 1;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: last ? AppColors.primaryStrong : Colors.white,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        child: Text(
          last ? 'Chỉ còn 1 túi' : 'Còn $quantityLeft túi',
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: last ? Colors.white : AppColors.ink,
                fontWeight: FontWeight.w600,
              ),
        ),
      ),
    );
  }
}

class PriceBlock extends StatelessWidget {
  const PriceBlock({super.key, required this.bag, this.large = false});
  final Bag bag;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(crossAxisAlignment: CrossAxisAlignment.end, mainAxisSize: MainAxisSize.min, children: [
      Text(
        formatVnd(bag.originalPrice),
        style: text.bodySmall?.copyWith(
          color: AppColors.muted,
          decoration: TextDecoration.lineThrough,
          fontFeatures: _tabular,
        ),
      ),
      Wrap(alignment: WrapAlignment.end, crossAxisAlignment: WrapCrossAlignment.center, spacing: 6, children: [
        DecoratedBox(
          decoration: BoxDecoration(color: AppColors.soft, borderRadius: BorderRadius.circular(6)),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            child: Text('-${bag.discountPercent}%',
                style: text.labelSmall?.copyWith(color: AppColors.primaryStrong, fontWeight: FontWeight.w700)),
          ),
        ),
        Text(
          formatVnd(bag.salePrice),
          style: (large ? text.headlineSmall : text.titleMedium)?.copyWith(
            fontFamily: 'BeVietnamPro',
            fontWeight: FontWeight.w700,
            color: AppColors.primaryStrong,
            fontFeatures: _tabular,
          ),
        ),
      ]),
    ]);
  }
}

class _SkeletonCard extends StatelessWidget {
  const _SkeletonCard();

  @override
  Widget build(BuildContext context) {
    Widget bar(double width) => Container(
          width: width,
          height: 12,
          margin: const EdgeInsets.only(top: 10),
          decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(6)),
        );
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        AspectRatio(
          aspectRatio: 16 / 10,
          child: DecoratedBox(
            decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(16)),
          ),
        ),
        bar(120),
        bar(220),
        bar(160),
      ]),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.icon, required this.title, required this.body, this.action});
  final IconData icon;
  final String title;
  final String body;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(top: 72),
      child: Column(children: [
        Icon(icon, size: 40, color: AppColors.muted),
        const SizedBox(height: 16),
        Text(title, textAlign: TextAlign.center, style: text.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        Text(body, textAlign: TextAlign.center, style: text.bodyMedium?.copyWith(color: AppColors.muted)),
        if (action != null) ...[const SizedBox(height: 16), action!],
      ]),
    );
  }
}

class _FilterSheet extends StatefulWidget {
  const _FilterSheet({required this.category, required this.sort});
  final String? category;
  final BagSort sort;

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late String? _category = widget.category;
  late BagSort _sort = widget.sort;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    Widget heading(String label) => Padding(
          padding: const EdgeInsets.only(top: 20, bottom: 8),
          child: Text(label, style: text.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
        );
    return SafeArea(
      // Scrolls when large text or a short screen makes the chips taller than the sheet.
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Bộ lọc', style: text.titleLarge),
          heading('Loại túi'),
          Wrap(spacing: 8, runSpacing: 8, children: [
            ChoiceChip(
              label: const Text('Tất cả'),
              selected: _category == null,
              onSelected: (_) => setState(() => _category = null),
            ),
            for (final MapEntry(key: value, value: label) in categoryLabels.entries)
              ChoiceChip(
                label: Text(label),
                selected: _category == value,
                onSelected: (_) => setState(() => _category = value),
              ),
          ]),
          heading('Sắp xếp'),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final sort in BagSort.values)
              ChoiceChip(
                label: Text(sort.label),
                selected: _sort == sort,
                onSelected: (_) => setState(() => _sort = sort),
              ),
          ]),
          const SizedBox(height: 24),
          Row(children: [
            TextButton(
              onPressed: () => setState(() {
                _category = null;
                _sort = BagSort.soonest;
              }),
              child: const Text('Đặt lại'),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: FilledButton(
                onPressed: () => Navigator.pop(context, (_category, _sort)),
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                child: const Text('Xem kết quả'),
              ),
            ),
          ]),
        ]),
      ),
    );
  }
}
