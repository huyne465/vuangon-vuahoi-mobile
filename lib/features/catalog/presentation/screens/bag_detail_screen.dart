import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/abstracts/base_state.dart';
import '../../../../core/constants/themes/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/status_message.dart';
import '../../domain/entities/bag.dart';
import '../bloc/bag_detail_bloc.dart';
import '../bloc/bag_detail_event.dart';
import '../bloc/bag_detail_state.dart';
import '../widgets/bag_image.dart';
import '../widgets/price_block.dart';

/// One bag: the list's copy at once, then fresh stock and availability from [BagDetailBloc].
class BagDetailScreen extends StatelessWidget {
  const BagDetailScreen({super.key});

  @override
  Widget build(BuildContext context) => BlocConsumer<BagDetailBloc, BagDetailState>(
        // The bag is still on screen, only the refresh failed: say so, offer a retry.
        listenWhen: (prev, next) => next.status == Status.failure && next.bag != null && !next.isGone,
        listener: (context, state) => ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(
            content: Text('Chưa cập nhật được túi này. ${failureHint(state.failure!)}'),
            action: SnackBarAction(
              label: 'Thử lại',
              onPressed: () => context.read<BagDetailBloc>().add(const BagDetailRequested()),
            ),
          )),
        builder: (context, state) {
          if (state.isGone) return const _Gone();
          final bag = state.bag;
          if (bag != null) return _Detail(bag: bag);
          return Scaffold(
            appBar: AppBar(),
            body: state.failure == null
                ? const Center(child: CircularProgressIndicator())
                : StatusMessage(
                    icon: Icons.wifi_off_rounded,
                    title: 'Chưa tải được túi này',
                    body: failureHint(state.failure!),
                    action: FilledButton.tonal(
                      onPressed: () => context.read<BagDetailBloc>().add(const BagDetailRequested()),
                      child: const Text('Thử lại'),
                    ),
                  ),
          );
        },
      );
}

class _Gone extends StatelessWidget {
  const _Gone();

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(),
        body: StatusMessage(
          icon: Icons.storefront_outlined,
          title: 'Túi này không còn mở bán',
          body: 'Quán vừa tạm dừng hoặc gỡ túi này. Xem các túi khác đang mở nhé.',
          action: FilledButton.tonal(onPressed: () => context.pop(), child: const Text('Xem túi khác')),
        ),
      );
}

class _Detail extends StatelessWidget {
  const _Detail({required this.bag});
  final Bag bag;

  @override
  Widget build(BuildContext context) {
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
              title: 'Hôm nay, ${vnRange(bag.pickupStart, bag.pickupEnd)}',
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
                ?bag.description,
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
