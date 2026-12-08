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
import '../../../../core/widgets/key_value_row.dart';
import '../../../../core/widgets/note_box.dart';
import '../../../../core/widgets/tag.dart';
import '../../../../core/widgets/press_scale.dart';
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
import '../catalog_labels.dart';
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
                      _Info(bag: placeholderBag, quantity: 1, onQuantity: (_) {}, method: 'online', onMethod: (_) {}),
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


class _Detail extends StatefulWidget {
  const _Detail({required this.bag});
  final Bag bag;

  @override
  State<_Detail> createState() => _DetailState();
}

class _DetailState extends State<_Detail> {
  var _quantity = 1;
  var _method = 'online'; // the buyer's pick when both ways to pay are on offer

  @override
  Widget build(BuildContext context) {
    final bag = widget.bag;
    final width = MediaQuery.sizeOf(context).width;
    final quantity = min(_quantity, max(1, min(3, bag.quantityLeft))); // stock may have dropped since it was picked
    return Scaffold(
      bottomNavigationBar: _ReserveBar(bag: bag, quantity: quantity, method: _method),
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
          flexibleSpace: FlexibleSpaceBar(
            background: Stack(fit: StackFit.expand, children: [
              // No hero flight from the card: over this pinned, status-bar-tall photo it jumped in size and
              // covered the back button until it landed. The list's cached copy shows at once instead.
              BagImage(url: bag.imageLg, preview: bag.imageMd),
              Positioned(
                left: 16.w,
                bottom: 12.h,
                right: 16.w,
                child: Align(
                  alignment: Alignment.bottomLeft,
                  child: Tag(
                    bag.quantityLeft == 0
                        ? 'Đã hết túi'
                        : bag.available
                            ? 'Nhận đặt đến ${vnHm(bag.bookingClosesAt)}'
                            : 'Đã hết giờ đặt',
                    tone: TagTone.ink,
                  ),
                ),
              ),
            ]),
          ),
        ),
        SliverToBoxAdapter(
          child: _Info(
            bag: bag,
            quantity: quantity,
            onQuantity: (q) => setState(() => _quantity = q),
            method: _method,
            onMethod: (m) => setState(() => _method = m),
          ),
        ),
      ]),
    );
  }
}

/// Everything under the photo: category, store, name, the booking block, address, what is inside, allergens.
class _Info extends StatelessWidget {
  const _Info({required this.bag, required this.quantity, required this.onQuantity, required this.method, required this.onMethod});
  final Bag bag;
  final int quantity;
  final ValueChanged<int> onQuantity;
  final String method;
  final ValueChanged<String> onMethod;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final category = categoryLabels[bag.category] ?? bag.category;
    return Padding(
      padding: EdgeInsets.fromLTRB(16.w, 16.h, 16.w, 32.h),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('Ảnh minh họa, món thật tùy theo đồ còn trong ngày', style: text.bodySmall?.copyWith(color: AppColors.muted)),
        SizedBox(height: 10.h),
        Align(
          alignment: Alignment.centerLeft,
          child: Eyebrow([category, ?bag.store.district].join(' · ').toUpperCase()),
        ),
        SizedBox(height: 10.h),
        Text(bag.store.name, style: text.bodyMedium?.copyWith(color: AppColors.muted)),
        SizedBox(height: 4.h),
        Text(bag.name, style: text.headlineSmall),
        SizedBox(height: 16.h),
        _BookingBlock(bag: bag, quantity: quantity, onQuantity: onQuantity, method: method, onMethod: onMethod),
        SizedBox(height: 8.h),
        InfoRow(icon: Icons.place_outlined, title: bag.store.fullAddress, trailing: DirectionsButton(store: bag.store)),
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

/// Price, pickup window and stock, then (while it can be booked) the portion picker and the payment note.
class _BookingBlock extends StatelessWidget {
  const _BookingBlock({required this.bag, required this.quantity, required this.onQuantity, required this.method, required this.onMethod});
  final Bag bag;
  final int quantity;
  final ValueChanged<int> onQuantity;
  final String method;
  final ValueChanged<String> onMethod;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final max = min(3, bag.quantityLeft);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: AppColors.line),
      ),
      child: Padding(
        padding: EdgeInsets.all(16.r),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          PriceBlock(bag: bag, large: true),
          Divider(height: 24.h),
          KeyValueRow(
            label: 'Khung giờ nhận',
            value: Text('${vnHm(bag.pickupStart)} – ${vnHm(bag.pickupEnd)}', style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w700, color: AppColors.ink)),
          ),
          KeyValueRow(label: 'Ngày nhận', value: Text('Hôm nay', style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w600))),
          KeyValueRow(
            label: 'Tình trạng',
            value: bag.quantityLeft == 0
                ? Text('Đã hết túi', style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w600, color: AppColors.muted))
                : Text('Còn ${bag.quantityLeft} túi', style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w700, color: AppColors.success)),
          ),
          if (bag.available && max > 0) ...[
            Divider(height: 24.h),
            Text('Chọn số phần', style: text.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
            SizedBox(height: 8.h),
            for (var n = 1; n <= max; n++) ...[
              _QuantityCard(bag: bag, n: n, selected: n == quantity, onTap: () => onQuantity(n)),
              SizedBox(height: 8.h),
            ],
            Text('Mỗi lần giữ tối đa 3 túi', style: text.bodySmall?.copyWith(color: AppColors.muted)),
            SizedBox(height: 12.h),
            ListenableBuilder(
              listenable: Listenable.merge([sl<AppConfig>().paymentsOn, sl<AppConfig>().paymentMethods]),
              builder: (context, _) {
                final config = sl<AppConfig>();
                final chosen = bookingMethod(config, method);
                return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  if (config.canChoosePayment) ...[
                    Text('Cách thanh toán', style: text.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
                    SizedBox(height: 8.h),
                    Semantics(
                      container: true,
                      label: 'Cách thanh toán',
                      child: Column(children: [
                        _MethodCard(
                          title: 'Thanh toán online',
                          subtitle: 'VNPAY · giữ túi 5 phút để trả',
                          icon: Icons.credit_card,
                          selected: chosen == 'online',
                          onTap: () => onMethod('online'),
                        ),
                        SizedBox(height: 8.h),
                        _MethodCard(
                          title: 'Trả tiền mặt khi nhận túi',
                          subtitle: 'Trả tại quầy, hủy được tới giờ nhận',
                          icon: Icons.payments_outlined,
                          selected: chosen == 'cash',
                          onTap: () => onMethod('cash'),
                        ),
                      ]),
                    ),
                    SizedBox(height: 12.h),
                  ],
                  NoteBox(
                    chosen == 'online'
                        ? 'Thanh toán qua VNPAY trong 5 phút để giữ túi · Không thu tiền tại quầy'
                        : 'Thanh toán tại cửa hàng khi nhận túi · Không thu tiền trước',
                  ),
                  if (chosen == 'cash') ...[
                    SizedBox(height: 8.h),
                    Text(
                      'Hủy giữ túi miễn phí trước giờ nhận',
                      textAlign: TextAlign.center,
                      style: text.bodySmall?.copyWith(color: AppColors.muted),
                    ),
                  ],
                ]);
              },
            ),
          ],
        ]),
      ),
    );
  }
}

/// How a booking pays: the buyer's pick when both ways are on offer, else the only one.
String bookingMethod(AppConfig config, String chosen) => config.canChoosePayment ? chosen : config.defaultMethod;

/// One way to pay, as a radio card: the chosen one gets a solid border and a check, not a tinted fill.
class _MethodCard extends StatelessWidget {
  const _MethodCard({required this.title, required this.subtitle, required this.icon, required this.selected, required this.onTap});
  final String title;
  final String subtitle;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final radius = BorderRadius.circular(12.r);
    return Semantics(
      selected: selected,
      button: true,
      inMutuallyExclusiveGroup: true,
      child: Material(
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(color: selected ? AppColors.primaryStrong : AppColors.line, width: selected ? 2 : 1),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
              child: Row(children: [
                Icon(icon, size: 22.r, color: selected ? AppColors.primaryStrong : AppColors.muted),
                SizedBox(width: 10.w),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(title, style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
                    Text(subtitle, style: text.bodySmall?.copyWith(color: AppColors.muted)),
                  ]),
                ),
                SizedBox(width: 8.w),
                selected
                    ? Icon(Icons.check_circle, size: 22.r, color: AppColors.primaryStrong)
                    : Icon(Icons.radio_button_unchecked, size: 22.r, color: AppColors.muted),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

class _QuantityCard extends StatelessWidget {
  const _QuantityCard({required this.bag, required this.n, required this.selected, required this.onTap});
  final Bag bag;
  final int n;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final radius = BorderRadius.circular(12.r);
    return Semantics(
      selected: selected,
      button: true,
      inMutuallyExclusiveGroup: true,
      child: Material(
        color: selected ? AppColors.soft : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(color: selected ? AppColors.primaryStrong : AppColors.line, width: selected ? 1.5 : 1),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
              child: Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('$n phần ăn', style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
                    Text(
                      formatVnd(bag.salePrice * n),
                      style: text.titleMedium?.copyWith(color: AppColors.primaryStrong, fontWeight: FontWeight.w700),
                    ),
                    Text(
                      'Tiết kiệm ${formatVnd((bag.originalPrice - bag.salePrice) * n)}',
                      style: text.bodySmall?.copyWith(color: AppColors.muted),
                    ),
                  ]),
                ),
                SizedBox(width: 8.w),
                DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: selected ? AppColors.primaryStrong : AppColors.muted, width: 1.5),
                  ),
                  child: SizedBox.square(
                    dimension: 20.r,
                    child: selected
                        ? Padding(
                            padding: EdgeInsets.all(4.r),
                            child: const DecoratedBox(
                              decoration: BoxDecoration(color: AppColors.primaryStrong, shape: BoxShape.circle),
                            ),
                          )
                        : null,
                  ),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

/// What the chosen bags cost at the store (counts up or down as the choice changes), and the button.
class _ReserveBar extends StatefulWidget {
  const _ReserveBar({required this.bag, required this.quantity, required this.method});
  final Bag bag;
  final int quantity;
  final String method;

  @override
  State<_ReserveBar> createState() => _ReserveBarState();
}

class _ReserveBarState extends State<_ReserveBar> {
  static bool _canBook(AuthState auth) => auth.session == AuthSession.signedIn && auth.me?.profile != null;

  Future<void> _reserve(int quantity) async {
    if (!_canBook(context.read<AuthBloc>().state)) {
      // Sign in and save a name and phone first; that screen closes itself once both are done.
      final ready = await context.push<bool>(AppRoutes.signInToBook(widget.bag.id));
      if (ready != true || !mounted) return;
    }
    context.read<ReserveBloc>().add(ReserveSubmitted(quantity, paymentMethod: sl<AppConfig>().sendsMethod ? bookingMethod(sl<AppConfig>(), widget.method) : null));
  }

  @override
  Widget build(BuildContext context) {
    final bag = widget.bag;
    final quantity = widget.quantity;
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
          child: !bag.available || bag.quantityLeft == 0
              ? FilledButton(
                  onPressed: null,
                  style: FilledButton.styleFrom(minimumSize: Size.fromHeight(buttonHeight(52))),
                  child: Text(bag.quantityLeft == 0 ? 'Đã hết túi' : 'Đã hết giờ đặt'),
                )
              : BlocBuilder<ReserveBloc, ReserveState>(builder: (context, reserve) {
                  final busy = reserve.status == Status.loading;
                  final payOnline = bookingMethod(sl<AppConfig>(), widget.method) == 'online'; // config is set at launch from GET /config
                  final total = Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                    Text(
                      payOnline ? 'Thanh toán qua VNPAY' : 'Thanh toán tại quán',
                      style: text.bodySmall?.copyWith(color: AppColors.muted),
                    ),
                    Wrap(crossAxisAlignment: WrapCrossAlignment.center, spacing: 6.w, children: [
                      TweenAnimationBuilder<int>(
                        tween: IntTween(begin: bag.salePrice * quantity, end: bag.salePrice * quantity),
                        duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 300),
                        builder: (context, value, _) => Text(
                          formatVnd(value),
                          style: text.titleLarge?.copyWith(
                            fontFamily: 'BeVietnamPro',
                            fontWeight: FontWeight.w700,
                            color: AppColors.primaryStrong,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                      Text(
                        formatVnd(bag.originalPrice * quantity),
                        style: text.bodySmall?.copyWith(color: AppColors.muted, decoration: TextDecoration.lineThrough),
                      ),
                    ]),
                  ]);
                  final button = PressScale(
                    child: FilledButton(
                      onPressed: busy ? null : () => _reserve(quantity),
                      style: FilledButton.styleFrom(minimumSize: Size(0, buttonHeight(52))),
                      child: busy
                          ? SizedBox.square(dimension: 22.r, child: const CircularProgressIndicator(strokeWidth: 2.5))
                          : Text(payOnline ? 'Giữ túi & thanh toán' : 'Đặt giữ 0đ'),
                    ),
                  );
                  // With very large text the total and the button do not fit side by side: stack them.
                  if (payOnline || MediaQuery.textScalerOf(context).scale(10) > 14) {
                    return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      total,
                      SizedBox(height: 8.h),
                      button,
                    ]);
                  }
                  return Row(children: [Expanded(child: total), SizedBox(width: 12.w), button]);
                }),
        ),
      ),
    );
  }
}
