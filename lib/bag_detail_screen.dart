import 'package:flutter/material.dart';

import 'catalog.dart';
import 'discover_screen.dart';
import 'core/constants/themes/app_theme.dart';

/// Shows [initial] (from the list) at once, then refreshes stock and availability from the API.
class BagDetailScreen extends StatefulWidget {
  const BagDetailScreen({super.key, required this.catalog, required this.id, this.initial});
  final CatalogApi catalog;
  final String id;
  final Bag? initial;

  @override
  State<BagDetailScreen> createState() => _BagDetailScreenState();
}

class _BagDetailScreenState extends State<BagDetailScreen> {
  late Bag? _bag = widget.initial;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  Future<void> _fetch() async {
    setState(() => _failed = false);
    try {
      final fresh = await widget.catalog.bag(widget.id);
      if (mounted) setState(() => _bag = fresh);
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bag = _bag;
    if (bag == null) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(
          child: _failed
              ? Column(mainAxisSize: MainAxisSize.min, children: [
                  const Text('Chưa tải được túi này'),
                  const SizedBox(height: 12),
                  FilledButton.tonal(onPressed: _fetch, child: const Text('Thử lại')),
                ])
              : const CircularProgressIndicator(),
        ),
      );
    }
    final text = Theme.of(context).textTheme;
    final width = MediaQuery.sizeOf(context).width;
    return Scaffold(
      bottomNavigationBar: _ReserveBar(bag: bag),
      body: CustomScrollView(slivers: [
        SliverAppBar(
          pinned: true,
          expandedHeight: width * 3 / 4,
          backgroundColor: Colors.white,
          leading: Padding(
            padding: const EdgeInsets.all(8),
            child: IconButton.filled(
              tooltip: 'Quay lại',
              style: IconButton.styleFrom(backgroundColor: Colors.white, foregroundColor: AppColors.ink),
              onPressed: () => Navigator.maybePop(context),
              icon: const Icon(Icons.arrow_back),
            ),
          ),
          flexibleSpace: FlexibleSpaceBar(background: BagImage(url: bag.imageLg)),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
          sliver: SliverList.list(children: [
            Text(bag.store.name, style: text.bodyMedium?.copyWith(color: AppColors.muted)),
            const SizedBox(height: 4),
            Text(bag.name, style: text.headlineSmall),
            const SizedBox(height: 12),
            Align(alignment: Alignment.centerLeft, child: PriceBlock(bag: bag, large: true)),
            const Divider(height: 40),
            _InfoRow(
              icon: Icons.schedule,
              title: 'Hôm nay, ${bag.pickupWindow}',
              subtitle: 'Nhận đặt đến ${vnHm(bag.bookingClosesAt)}',
            ),
            _InfoRow(icon: Icons.place_outlined, title: bag.store.fullAddress),
            _InfoRow(
              icon: Icons.shopping_bag_outlined,
              title: bag.quantityLeft == 0 ? 'Đã hết túi' : 'Còn ${bag.quantityLeft} túi',
            ),
            const SizedBox(height: 16),
            Text('Trong túi có gì', style: text.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
            Text(
              [
                if (bag.description != null) bag.description!,
                'Món trong túi do quán chọn theo những gì còn lại cuối ngày.',
              ].join(' '),
              style: text.bodyMedium?.copyWith(height: 1.5),
            ),
            const SizedBox(height: 20),
            Text('Dị ứng', style: text.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
            Text(
              bag.allergens != null
                  ? 'Có thể chứa: ${bag.allergens}.'
                  : 'Quán chưa ghi thông tin dị ứng. Nếu bạn bị dị ứng, hãy hỏi nhân viên khi nhận túi.',
              style: text.bodyMedium?.copyWith(height: 1.5),
            ),
          ]),
        ),
      ]),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.title, this.subtitle});
  final IconData icon;
  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, size: 20, color: AppColors.primaryStrong),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: text.bodyLarge?.copyWith(color: AppColors.ink)),
            if (subtitle != null) Text(subtitle!, style: text.bodyMedium?.copyWith(color: AppColors.muted)),
          ]),
        ),
      ]),
    );
  }
}

class _ReserveBar extends StatelessWidget {
  const _ReserveBar({required this.bag});
  final Bag bag;

  @override
  Widget build(BuildContext context) {
    final label = bag.available
        ? 'Giữ túi · ${formatVnd(bag.salePrice)}'
        : bag.quantityLeft == 0
            ? 'Đã hết túi'
            : 'Đã hết giờ đặt';
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: AppColors.line)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: FilledButton(
            // Reservation flow lands in T06; until then the button shows the state but does nothing.
            onPressed: null,
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
            child: Text(label),
          ),
        ),
      ),
    );
  }
}
