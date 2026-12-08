import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/abstracts/base_state.dart';
import '../../../../core/constants/themes/app_theme.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/loading_skeleton.dart';
import '../../../../core/widgets/status_message.dart';
import '../../../../core/widgets/tag.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_event.dart';
import '../../../../core/widgets/form_error.dart';
import '../../../pickup/presentation/bloc/pickup_bloc.dart';
import '../../../pickup/presentation/pickup_labels.dart';
import '../../../pickup/presentation/widgets/pickup_sheet.dart';
import '../../domain/entities/store_orders.dart';
import '../bloc/orders_bloc.dart';
import 'cancel_order_dialog.dart';
import '../orders_labels.dart';

/// Today's summary and ticket list of one store. Tapping a waiting ticket opens the scanner's result sheet for it.
/// Owners can also cancel a waiting ticket.
/// Key it by store id: it owns the pickup bloc of that store.
class OrdersSection extends StatefulWidget {
  const OrdersSection({super.key, required this.storeId, this.isOwner = false});
  final String storeId;

  /// Only the owner may cancel a ticket.
  final bool isOwner;

  @override
  State<OrdersSection> createState() => _OrdersSectionState();
}

class _OrdersSectionState extends State<OrdersSection> {
  late final PickupBloc _pickup = sl<PickupBloc>(param1: widget.storeId);
  OrderFilter _filter = OrderFilter.waiting; // ephemeral

  @override
  void dispose() {
    _pickup.close();
    super.dispose();
  }

  void _reload() =>
      context.read<OrdersBloc>().add(OrdersRequested(widget.storeId));

  Future<void> _openSheet() async {
    final orders = context.read<OrdersBloc>();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) =>
          BlocProvider.value(value: _pickup, child: const PickupSheet()),
    );
    final handedOver = _pickup.state.phase == PickupPhase.done;
    _pickup.add(const PickupReset());
    if (handedOver) orders.add(OrdersRequested(widget.storeId));
  }

  Future<void> _cancel(StoreOrder order) async {
    final bloc = context.read<OrdersBloc>();
    final done = await showDialog<bool>(
      context: context,
      builder: (_) => BlocProvider.value(
        value: bloc,
        child: CancelOrderDialog(order: order),
      ),
    );
    if (done == true && mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('Đã hủy đơn')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<PickupBloc, PickupBlocState>(
      bloc: _pickup,
      listenWhen: (prev, next) =>
          (prev.phase == PickupPhase.verifying &&
              next.phase == PickupPhase.review) ||
          (next.failure != null && prev.failure != next.failure),
      listener: (context, state) {
        if (state.phase == PickupPhase.review) {
          _openSheet();
        } else {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(content: Text(verifyError(state.failure!))),
            );
        }
      },
      child: BlocBuilder<OrdersBloc, OrdersState>(
        builder: (context, state) {
          final orders = state.orders;
          if (orders != null) {
            return _Body(
              orders: orders,
              filter: _filter,
              stale: state.status == Status.failure,
              onFilter: (f) => setState(() => _filter = f),
              onOpen: (o) => _pickup.add(PickupCodeSubmitted(o.code)),
              onCancel: widget.isOwner ? _cancel : null,
            );
          }
          if (state.status == Status.failure) {
            return state.lostAccess
                ? StatusMessage(
                    icon: Icons.lock_outline,
                    title: 'Bạn không còn quyền với quán này',
                    body:
                        'Nhờ chủ quán thêm lại tài khoản của bạn, rồi tải lại.',
                    action: FilledButton.tonal(
                      onPressed: () =>
                          context.read<AuthBloc>().add(const AuthMeRequested()),
                      child: const Text('Tải lại tài khoản'),
                    ),
                  )
                : StatusMessage(
                    icon: Icons.wifi_off_rounded,
                    title: 'Chưa tải được danh sách đơn',
                    body: failureHint(state.failure!),
                    action: FilledButton.tonal(
                      onPressed: _reload,
                      child: const Text('Thử lại'),
                    ),
                  );
          }
          return LoadingSkeleton(
            child: _Body(
              orders: _placeholder,
              filter: OrderFilter.waiting,
              stale: false,
              onFilter: (_) {},
              onOpen: (_) {},
            ),
          );
        },
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({
    required this.orders,
    required this.filter,
    required this.stale,
    required this.onFilter,
    required this.onOpen,
    this.onCancel,
  });
  final StoreOrders orders;
  final OrderFilter filter;
  final bool stale;
  final ValueChanged<OrderFilter> onFilter;
  final ValueChanged<StoreOrder> onOpen;
  final ValueChanged<StoreOrder>? onCancel;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final shown = [
      for (final o in orders.items)
        if (filter.matches(o.status)) o,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (stale)
          Padding(
            padding: EdgeInsets.only(bottom: 8.h),
            child: FormError('Chưa cập nhật được. Kéo xuống để thử lại.'),
          ),
        _Summary(orders: orders),
        SizedBox(height: 16.h),
        Wrap(
          spacing: 8.w,
          runSpacing: 8.h,
          children: [
            for (final f in OrderFilter.values)
              ChoiceChip(
                label: Text(f.label),
                selected: f == filter,
                onSelected: (_) => onFilter(f),
              ),
          ],
        ),
        SizedBox(height: 8.h),
        if (shown.isEmpty)
          Padding(
            padding: EdgeInsets.symmetric(vertical: 32.h),
            child: Text(
              orders.items.isEmpty ? 'Hôm nay chưa có đơn nào.' : filter.empty,
              textAlign: TextAlign.center,
              style: text.bodyMedium?.copyWith(color: AppColors.muted),
            ),
          )
        else
          for (final o in shown)
            _OrderRow(
              order: o,
              onTap: o.status == OrderStatus.reserved ? () => onOpen(o) : null,
              onCancel: o.status == OrderStatus.reserved && onCancel != null
                  ? () => onCancel!(o)
                  : null,
            ),
      ],
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({required this.orders});
  final StoreOrders orders;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    Widget line(String label, String value, {TextStyle? style}) => Padding(
      padding: EdgeInsets.only(top: 4.h),
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: '$label: ',
              style: text.bodyMedium?.copyWith(color: AppColors.muted),
            ),
            TextSpan(
              text: value,
              style:
                  style ??
                  text.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: AppColors.line),
      ),
      child: Padding(
        padding: EdgeInsets.all(16.r),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Hôm nay', style: text.titleMedium),
            line(
              'Cần thu',
              totalsLine(orders.toCollect, formatVnd),
              style: text.titleSmall?.copyWith(color: AppColors.primaryStrong),
            ),
            line('Đã nhận', totalsLine(orders.pickedUp, formatVnd)),
            line(
              'Không đến',
              totalsLine(orders.noShow, formatVnd, amount: false),
            ),
          ],
        ),
      ),
    );
  }
}

class _OrderRow extends StatelessWidget {
  const _OrderRow({required this.order, this.onTap, this.onCancel});
  final StoreOrder order;
  final VoidCallback? onTap;
  final VoidCallback? onCancel;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final o = order;
    final waiting = o.status == OrderStatus.reserved;
    final color = switch (o.status) {
      OrderStatus.reserved => AppColors.primaryStrong,
      OrderStatus.pickedUp => AppColors.success,
      _ => AppColors.muted,
    };
    return Padding(
      padding: EdgeInsets.only(top: 8.h),
      child: Material(
        color: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12.r),
          side: const BorderSide(color: AppColors.line),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(12.r),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: EdgeInsets.all(12.r),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(o.buyerName ?? 'Khách', style: text.titleSmall),
                  Text('${o.bagName} × ${o.bags}', style: text.bodyMedium),
                  Text(
                    waiting
                        ? '${vnRange(o.pickupStart, o.pickupEnd)} · Mã ${o.code.substring(o.code.length - 4)}'
                        : vnRange(o.pickupStart, o.pickupEnd),
                    style: text.bodySmall?.copyWith(color: AppColors.muted),
                  ),
                  SizedBox(height: 4.h),
                  Wrap(
                    spacing: 12.w,
                    runSpacing: 4.h,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        o.status == OrderStatus.cancelled
                            ? cancelledLabel(o)
                            : orderStatusLabel(o.status),
                        style: text.labelLarge?.copyWith(
                          color: color,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(formatVnd(o.amount), style: text.titleSmall),
                      if (o.paymentMethod case final m?)
                        m == 'cash'
                            ? const Tag('Tiền mặt')
                            : const Tag('Đã thanh toán', tone: TagTone.success),
                    ],
                  ),
                  if (onCancel != null)
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: onCancel,
                        style: TextButton.styleFrom(
                          foregroundColor: Theme.of(context).colorScheme.error,
                          minimumSize: const Size(48, 48),
                        ),
                        child: const Text('Hủy đơn'),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

final _placeholder = StoreOrders(
  toCollect: const OrderTotals(tickets: 3, bags: 5, amountVnd: 150000),
  pickedUp: const OrderTotals(tickets: 2, bags: 3, amountVnd: 90000),
  noShow: const OrderTotals(tickets: 1, bags: 1),
  cancelled: const OrderTotals(tickets: 1),
  items: [
    for (var i = 0; i < 3; i++)
      StoreOrder(
        id: '$i',
        code: '7K3M9QXP',
        status: OrderStatus.reserved,
        quantity: 2,
        pickedUpQuantity: null,
        unitPrice: 30000,
        bagName: 'Túi bánh mì cuối ngày',
        buyerName: 'Trần Thị Lan',
        pickupStart: DateTime.utc(2026, 1, 1, 11),
        pickupEnd: DateTime.utc(2026, 1, 1, 13),
      ),
  ],
);
