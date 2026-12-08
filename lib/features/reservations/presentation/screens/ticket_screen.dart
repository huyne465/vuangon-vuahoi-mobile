import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../../core/constants/routes/app_routes.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/constants/themes/app_theme.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/info_row.dart';
import '../../../../core/widgets/loading_skeleton.dart';
import '../../../../core/widgets/status_message.dart';
import '../../domain/entities/reservation.dart';
import '../bloc/ticket_bloc.dart';
import '../reservation_labels.dart';
import '../reservation_placeholder.dart';
import '../widgets/pickup_countdown.dart';
import '../widgets/route_card.dart';
import '../widgets/ticket_receipt.dart';
import '../widgets/ticket_stamp.dart';
import '../../../../core/utils/responsive.dart';

/// One ticket: the QR and backup code to show at the counter, when and where to pick up,
/// what to pay, and cancelling until pickup starts.
class TicketScreen extends StatelessWidget {
  const TicketScreen({super.key, this.justBooked = false});

  /// Opened right after booking: the "ĐÃ GIỮ" stamp slams down once.
  final bool justBooked;

  @override
  Widget build(BuildContext context) => BlocConsumer<TicketBloc, TicketState>(
        listenWhen: (prev, next) => next.cancelFailure != null && prev.cancelFailure != next.cancelFailure,
        listener: (context, state) => ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(cancelError(state.cancelFailure!)))),
        builder: (context, state) {
          final ticket = state.reservation;
          if (ticket != null) return _Ticket(ticket: ticket, cancelling: state.cancelling, justBooked: justBooked);
          return Scaffold(
            appBar: AppBar(),
            body: switch (state.failure) {
              null => LoadingSkeleton(child: _TicketBody(ticket: placeholderTicket, cancelling: false, live: false)),
              _ when state.isGone => const StatusMessage(
                  icon: Icons.confirmation_number_outlined,
                  title: 'Không tìm thấy vé này',
                  body: 'Vé có thể thuộc tài khoản khác. Xem các vé của bạn trong Vé của tôi.',
                ),
              final failure => StatusMessage(
                  icon: Icons.wifi_off_rounded,
                  title: 'Chưa tải được vé',
                  body: failureHint(failure),
                  action: FilledButton.tonal(
                    onPressed: () => context.read<TicketBloc>().add(const TicketRequested()),
                    child: const Text('Thử lại'),
                  ),
                ),
            },
          );
        },
      );
}

class _Ticket extends StatelessWidget {
  const _Ticket({required this.ticket, required this.cancelling, required this.justBooked});
  final Reservation ticket;
  final bool cancelling;
  final bool justBooked;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Vé của bạn')),
        body: _TicketBody(ticket: ticket, cancelling: cancelling, justBooked: justBooked),
        bottomNavigationBar: SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 12.h),
            child: FilledButton.tonal(
              onPressed: () => context.go(AppRoutes.discover),
              style: FilledButton.styleFrom(minimumSize: Size.fromHeight(buttonHeight(52))),
              child: const Text('Xem túi khác'),
            ),
          ),
        ),
      );
}

/// QR, code, pickup details and cancel. Also drawn from sample data as the loading skeleton.
class _TicketBody extends StatelessWidget {
  const _TicketBody({required this.ticket, required this.cancelling, this.justBooked = false, this.live = true});
  final Reservation ticket;
  final bool cancelling;
  final bool justBooked;

  /// False for the loading skeleton: no countdown timer.
  final bool live;

  Future<void> _reportIssue(BuildContext context) async {
    final sent = await context.push<bool>(AppRoutes.issue(ticket.id));
    if (sent == true && context.mounted) context.read<TicketBloc>().add(const TicketRequested());
  }

  Future<void> _confirmCancel(BuildContext context, String action) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text('$action?'),
        content: Text('Quán sẽ mở bán lại ${ticket.quantity} túi này cho người khác.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialog, false), child: const Text('Không')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Theme.of(context).colorScheme.error),
            onPressed: () => Navigator.pop(dialog, true),
            child: Text(action),
          ),
        ],
      ),
    );
    if (ok == true && context.mounted) context.read<TicketBloc>().add(const TicketCancelRequested());
  }

  @override
  Widget build(BuildContext context) {
    final r = ticket;
    final now = DateTime.now();
    final text = Theme.of(context).textTheme;
    final error = Theme.of(context).colorScheme.error;
    // Only a held ticket still has something to pay at the counter (not cancelled, missed, expired or done).
    final showReceipt = r.isReserved;
    // With online payments a held (reserved) ticket is a paid one: it cannot be cancelled, only an unpaid hold can.
    final paid = r.isReserved && (r.paymentMethod == 'online' || (r.paymentMethod == null && sl<AppConfig>().paymentsOn.value));
    final cancelLabel = r.isPendingPayment ? 'Bỏ giữ chỗ' : 'Hủy giữ túi';
    // A short page: build all of it (a lazy list would skip what is below the fold).
    return SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 32.h),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Icon(
            r.isReserved || r.isPickedUp ? Icons.check_circle : (r.isPendingPayment || r.isRefundDue ? Icons.schedule : Icons.cancel_outlined),
            color: r.isReserved || r.isPickedUp ? AppColors.success : AppColors.muted,
          ),
          SizedBox(width: 8.w),
          Expanded(child: Text(ticketHeadline(r), style: text.headlineSmall)),
          if (r.isReserved || r.isPickedUp) ...[
            SizedBox(width: 8.w),
            r.isReserved
                ? TicketStamp(label: 'ĐÃ GIỮ', color: AppColors.primaryStrong, animate: justBooked)
                : const TicketStamp(label: 'ĐÃ NHẬN', color: AppColors.success),
          ],
        ]),
        SizedBox(height: 4.h),
        Text(
          ticketSubline(r),
          style: text.bodyMedium?.copyWith(color: AppColors.muted),
        ),
        if (r.qrToken case final qr?) ...[
          SizedBox(height: 20.h),
          DecoratedBox(
            decoration: BoxDecoration(color: AppColors.soft, borderRadius: BorderRadius.circular(16.r)),
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 24.h, horizontal: 16.w),
              child: Column(children: [
                DecoratedBox(
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12.r)),
                  child: QrImageView(
                    data: qr,
                    size: 208.r,
                    padding: EdgeInsets.all(12.r),
                    semanticsLabel: 'Mã QR nhận túi',
                  ),
                ),
                SizedBox(height: 16.h),
                Text('Mã dự phòng', style: text.bodyMedium?.copyWith(color: AppColors.muted)),
                SizedBox(height: 4.h),
                Text(
                  ticketCode(r.code),
                  semanticsLabel: r.code.split('').join(' '), // read out one character at a time
                  style: text.headlineMedium?.copyWith(
                    fontSize: 30.sp,
                    letterSpacing: 3,
                    color: AppColors.primaryStrong,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ]),
            ),
          ),
        ],
        if (r.isPendingPayment && (r.holdExpiresAt?.isAfter(DateTime.now()) ?? false)) ...[
          SizedBox(height: 20.h),
          FilledButton(
            onPressed: () async {
              await context.push(AppRoutes.pay(r.id));
              if (context.mounted) context.read<TicketBloc>().add(const TicketRequested()); // paid or not, show it as it is
            },
            style: FilledButton.styleFrom(minimumSize: Size.fromHeight(buttonHeight())),
            child: Text('Thanh toán ${formatVnd(r.totalPrice)}'),
          ),
        ],
        if (live && (r.isReserved || r.isPendingPayment) && now.isBefore(r.pickupStart)) ...[
          SizedBox(height: 20.h),
          PickupCountdown(pickupStart: r.pickupStart),
        ],
        SizedBox(height: 24.h),
        Text(r.bagName, style: text.titleLarge),
        SizedBox(height: 2.h),
        Text(r.store.name, style: text.bodyMedium?.copyWith(color: AppColors.muted)),
        Divider(height: 32.h),
        InfoRow(
          icon: Icons.schedule,
          title: '${vnDay(r.pickupStart, now: now)}, ${vnRange(r.pickupStart, r.pickupEnd)}',
        ),
        SizedBox(height: 8.h),
        RouteCard(ticket: r, directions: r.isReserved || r.isPendingPayment), // only before pickup
        SizedBox(height: 12.h),
        if (showReceipt)
          TicketReceipt(ticket: r, paid: paid)
        else
          InfoRow(icon: Icons.shopping_bag_outlined, title: r.isPickedUp ? '${r.pickedUpQuantity ?? r.quantity} túi đã nhận' : '${r.quantity} túi'),
        if (r.issue case final issue?) ...[
          SizedBox(height: 12.h),
          InfoRow(icon: Icons.report_gmailerrorred_outlined, title: issueLine(issue)),
        ],
        if (live && r.canReportIssue(now)) ...[
          SizedBox(height: 16.h),
          OutlinedButton.icon(
            onPressed: () => _reportIssue(context),
            style: OutlinedButton.styleFrom(minimumSize: Size.fromHeight(buttonHeight())),
            icon: const Icon(Icons.report_gmailerrorred_outlined),
            label: const Text('Báo lỗi túi'),
          ),
          SizedBox(height: 4.h),
          Center(
            child: Text('Báo lỗi trong vòng 2 giờ sau khi nhận túi',
                textAlign: TextAlign.center, style: text.bodySmall?.copyWith(color: AppColors.muted)),
          ),
        ],
        if (!paid && r.canCancel(now)) ...[
          SizedBox(height: 8.h),
          Center(
            child: TextButton.icon(
              onPressed: cancelling ? null : () => _confirmCancel(context, cancelLabel),
              style: TextButton.styleFrom(foregroundColor: error),
              icon: cancelling
                  ? SizedBox.square(dimension: 18.r, child: CircularProgressIndicator(strokeWidth: 2, color: error))
                  : const Icon(Icons.close),
              label: Text(cancelLabel),
            ),
          ),
          Center(
            child: Text('Hủy được đến ${vnHm(r.pickupStart)}', style: text.bodySmall?.copyWith(color: AppColors.muted)),
          ),
        ],
        ]),
    );
  }
}
