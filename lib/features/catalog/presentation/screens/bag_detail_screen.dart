import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/abstracts/base_state.dart';
import '../../../../core/constants/routes/app_routes.dart';
import '../../../../core/constants/themes/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/info_row.dart';
import '../../../../core/widgets/loading_skeleton.dart';
import '../../../../core/widgets/status_message.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_state.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/di/injection.dart';
import '../../../reservations/domain/entities/reservation.dart';
import '../../../reservations/presentation/bloc/reserve_bloc.dart';
import '../../../reservations/presentation/reservation_labels.dart';
import '../../domain/entities/bag.dart';
import '../bloc/bag_detail_bloc.dart';
import '../bloc/bag_detail_event.dart';
import '../bloc/bag_detail_state.dart';
import '../widgets/bag_image.dart';
import '../widgets/bag_placeholder.dart';
import '../widgets/directions_button.dart';
import '../widgets/price_block.dart';
import '../../../../core/utils/responsive.dart';

/// One bag: the list's copy at once, then fresh stock and availability from [BagDetailBloc].
/// Booking it ([ReserveBloc]) closes this screen and opens the ticket.
class BagDetailScreen extends StatelessWidget {
  const BagDetailScreen({super.key});

  @override
  Widget build(BuildContext context) => BlocListener<ReserveBloc, ReserveState>(
        listenWhen: (prev, next) => prev.status != next.status,
        listener: (context, state) {
          if (state.reservation case final reservation?) {
            // Close the bag first (the list behind it reloads its stock), then show the ticket —
            // after paying for it when the booking is a hold waiting for online payment.
            final router = GoRouter.of(context);
            context.pop();
            if (reservation.isPendingPayment) {
              router.push<Reservation>(AppRoutes.pay(reservation.id)).then(
                    (seen) => router.push(AppRoutes.ticket(reservation.id, booked: true), extra: seen ?? reservation),
                  );
            } else {
              router.push(AppRoutes.ticket(reservation.id, booked: true), extra: reservation);
            }
          } else if (state.failure case final failure?) {
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(SnackBar(content: Text(reserveError(failure))));
            if (bagChanged(failure)) context.read<BagDetailBloc>().add(const BagDetailRequested());
          }
        },
        child: const _BagDetail(),
      );
}

class _BagDetail extends StatelessWidget {
  const _BagDetail();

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
                ? LoadingSkeleton(
                    child: ListView(children: [
                      AspectRatio(aspectRatio: 4 / 3, child: BagImage(url: placeholderBag.imageLg)),
                      _Info(bag: placeholderBag),
                    ]),
                  )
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
    final width = MediaQuery.sizeOf(context).width;
    return Scaffold(
      bottomNavigationBar: _ReserveBar(bag: bag),
      body: CustomScrollView(slivers: [
        SliverAppBar(
          pinned: true,
          expandedHeight: width * 3 / 4,
          backgroundColor: Colors.white,
          leadingWidth: 64.w,
          leading: Padding(
            padding: EdgeInsets.all(4.r).copyWith(left: 12.w),
            child: IconButton.filled(
              tooltip: 'Quay lại',
              style: IconButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: AppColors.ink,
                minimumSize: const Size(48, 48),
              ),
              onPressed: () => Navigator.maybePop(context),
              icon: const Icon(Icons.arrow_back),
            ),
          ),
          flexibleSpace: FlexibleSpaceBar(background: BagImage(url: bag.imageLg)),
        ),
        SliverToBoxAdapter(child: _Info(bag: bag)),
      ]),
    );
  }
}

/// Everything under the photo: store, name, price, pickup, what is inside, allergens.
class _Info extends StatelessWidget {
  const _Info({required this.bag});
  final Bag bag;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: EdgeInsets.fromLTRB(16.w, 20.h, 16.w, 32.h),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(bag.store.name, style: text.bodyMedium?.copyWith(color: AppColors.muted)),
        SizedBox(height: 4.h),
        Text(bag.name, style: text.headlineSmall),
        SizedBox(height: 12.h),
        Align(alignment: Alignment.centerLeft, child: PriceBlock(bag: bag, large: true)),
        Divider(height: 40.h),
        InfoRow(
          icon: Icons.schedule,
          title: 'Hôm nay, ${vnRange(bag.pickupStart, bag.pickupEnd)}',
          subtitle: 'Nhận đặt đến ${vnHm(bag.bookingClosesAt)}',
        ),
        InfoRow(icon: Icons.place_outlined, title: bag.store.fullAddress, trailing: DirectionsButton(store: bag.store)),
        InfoRow(
          icon: Icons.shopping_bag_outlined,
          title: bag.quantityLeft == 0 ? 'Đã hết túi' : 'Còn ${bag.quantityLeft} túi',
        ),
        SizedBox(height: 16.h),
        Text('Trong túi có gì', style: text.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
        SizedBox(height: 6.h),
        Text(
          [
            ?bag.description,
            'Món trong túi do quán chọn theo những gì còn lại cuối ngày.',
          ].join(' '),
          style: text.bodyMedium?.copyWith(height: 1.5),
        ),
        SizedBox(height: 20.h),
        Text('Dị ứng', style: text.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
        SizedBox(height: 6.h),
        Text(
          bag.allergens != null
              ? 'Có thể chứa: ${bag.allergens}.'
              : 'Quán chưa ghi thông tin dị ứng. Nếu bạn bị dị ứng, hãy hỏi nhân viên khi nhận túi.',
          style: text.bodyMedium?.copyWith(height: 1.5),
        ),
      ]),
    );
  }
}

/// How many bags (1 to 3, no more than are left), what that costs at the store, and the button.
class _ReserveBar extends StatefulWidget {
  const _ReserveBar({required this.bag});
  final Bag bag;

  @override
  State<_ReserveBar> createState() => _ReserveBarState();
}

class _ReserveBarState extends State<_ReserveBar> {
  var _quantity = 1;

  static bool _canBook(AuthState auth) => auth.session == AuthSession.signedIn && auth.me?.profile != null;

  Future<void> _reserve(int quantity) async {
    if (!_canBook(context.read<AuthBloc>().state)) {
      // Sign in and save a name and phone first; that screen closes itself once both are done.
      final ready = await context.push<bool>(AppRoutes.signInToBook(widget.bag.id));
      if (ready != true || !mounted) return;
    }
    context.read<ReserveBloc>().add(ReserveSubmitted(quantity));
  }

  @override
  Widget build(BuildContext context) {
    final bag = widget.bag;
    final max = min(3, bag.quantityLeft);
    final quantity = min(_quantity, max); // stock may have dropped since it was picked
    final text = Theme.of(context).textTheme;
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: AppColors.line)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(16.w, 10.h, 16.w, 12.h),
          child: !bag.available
              ? FilledButton(
                  onPressed: null,
                  style: FilledButton.styleFrom(minimumSize: Size.fromHeight(buttonHeight(52))),
                  child: Text(bag.quantityLeft == 0 ? 'Đã hết túi' : 'Đã hết giờ đặt'),
                )
              : BlocBuilder<ReserveBloc, ReserveState>(builder: (context, reserve) {
                  final busy = reserve.status == Status.loading;
                  final payOnline = sl<AppConfig>().paymentsOn.value; // set at launch from GET /config
                  return Column(mainAxisSize: MainAxisSize.min, children: [
                    Text(
                      payOnline
                          ? 'Thanh toán online ${formatVnd(bag.salePrice * quantity)}, giữ chỗ 10 phút'
                          : 'Trả ${formatVnd(bag.salePrice * quantity)} tại quán khi nhận túi',
                      style: text.bodyMedium?.copyWith(color: AppColors.muted),
                    ),
                    SizedBox(height: 8.h),
                    Row(children: [
                      IconButton.outlined(
                        tooltip: 'Bớt một túi',
                        onPressed: busy || quantity <= 1 ? null : () => setState(() => _quantity = quantity - 1),
                        icon: const Icon(Icons.remove),
                      ),
                      SizedBox(
                        width: 40.w,
                        child: Text('$quantity', textAlign: TextAlign.center, style: text.titleLarge),
                      ),
                      IconButton.outlined(
                        tooltip: 'Thêm một túi',
                        onPressed: busy || quantity >= max ? null : () => setState(() => _quantity = quantity + 1),
                        icon: const Icon(Icons.add),
                      ),
                      SizedBox(width: 12.w),
                      Expanded(
                        child: FilledButton(
                          onPressed: busy ? null : () => _reserve(quantity),
                          style: FilledButton.styleFrom(minimumSize: Size.fromHeight(buttonHeight(52))),
                          child: busy
                              ? SizedBox.square(
                                  dimension: 22.r,
                                  child: const CircularProgressIndicator(strokeWidth: 2.5),
                                )
                              : Text(payOnline ? 'Thanh toán' : 'Đặt giữ 0đ'),
                        ),
                      ),
                    ]),
                  ]);
                }),
        ),
      ),
    );
  }
}
