import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/themes/app_theme.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../core/widgets/status_message.dart';
import '../../../reservations/domain/entities/reservation.dart';
import '../../../reservations/presentation/reservation_labels.dart';
import '../bloc/payment_bloc.dart';
import '../widgets/payment_web_view.dart';

/// What to say when the payment page cannot open.
String checkoutError(Failure failure) => switch (failure) {
  ServerFailure(code: 'PAYMENT_NOT_ALLOWED') =>
    'Vé này không còn chờ thanh toán, có thể đã hết hạn giữ chỗ.',
  ServerFailure(code: 'RESERVATION_NOT_FOUND') => 'Không tìm thấy vé này.',
  _ => 'Chưa mở được cổng thanh toán. ${failureHint(failure)}',
};

/// Pays for a held ticket with VNPay. Leaves with the ticket as last seen (null if the buyer backed out).
class PaymentScreen extends StatelessWidget {
  const PaymentScreen({super.key});

  @override
  Widget build(BuildContext context) => BlocConsumer<PaymentBloc, PaymentState>(
    listenWhen: (prev, next) =>
        prev.phase != next.phase && next.phase == PaymentPhase.paid,
    listener: (context, state) => context.pop(state.ticket),
    builder: (context, state) => Scaffold(
      appBar: AppBar(title: const Text('Thanh toán')),
      body: switch (state.phase) {
        PaymentPhase.checkingOut => const _Busy(
          'Đang mở cổng thanh toán VNPay…',
        ),
        PaymentPhase.paying => PaymentWebView(
          checkout: state.checkout!,
          onReturn: () =>
              context.read<PaymentBloc>().add(const PaymentReturned()),
        ),
        PaymentPhase.confirming ||
        PaymentPhase.paid => const _Busy('Đang xác nhận thanh toán…'),
        PaymentPhase.notPaid => _NotPaid(ticket: state.ticket),
        PaymentPhase.failed => _Actions(
          icon: Icons.error_outline,
          title: 'Chưa mở được cổng thanh toán',
          body: checkoutError(state.failure!),
          canRetry: true,
          ticket: null,
        ),
      },
    ),
  );
}

class _Busy extends StatelessWidget {
  const _Busy(this.message);
  final String message;

  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const CircularProgressIndicator(),
        SizedBox(height: 16.h),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 16.w),
          child: Text(
            message,
            textAlign: TextAlign.center,
            style: Theme.of(
              context,
            ).textTheme.bodyLarge?.copyWith(color: AppColors.muted),
          ),
        ),
      ],
    ),
  );
}

class _NotPaid extends StatelessWidget {
  const _NotPaid({required this.ticket});
  final Reservation? ticket;

  @override
  Widget build(BuildContext context) {
    final t = ticket;
    final stillHeld =
        t == null ||
        (t.isPendingPayment &&
            (t.holdExpiresAt?.isAfter(DateTime.now()) ?? false));
    if (t != null && !t.isPendingPayment) {
      // The hold was lost meanwhile (expired, cancelled, or paid too late and being refunded).
      return _Actions(
        icon: Icons.info_outline,
        title: ticketHeadline(t),
        body: ticketSubline(t),
        canRetry: false,
        ticket: t,
      );
    }
    return _Actions(
      icon: Icons.hourglass_empty,
      title: 'Chưa nhận được xác nhận thanh toán',
      body:
          'Nếu bạn đã thanh toán, vé sẽ tự cập nhật trong Vé của tôi sau ít phút. '
          'Nếu chưa, bạn có thể thanh toán lại trước khi hết hạn giữ chỗ.',
      canRetry: stillHeld,
      ticket: t,
    );
  }
}

class _Actions extends StatelessWidget {
  const _Actions({
    required this.icon,
    required this.title,
    required this.body,
    required this.canRetry,
    required this.ticket,
  });
  final IconData icon;
  final String title;
  final String body;
  final bool canRetry;
  final Reservation? ticket;

  @override
  // A short page: build all of it (a lazy list would skip the buttons below the fold on small phones).
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: EdgeInsets.symmetric(horizontal: 16.w),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        StatusMessage(icon: icon, title: title, body: body),
        if (canRetry)
          FilledButton(
            onPressed: () =>
                context.read<PaymentBloc>().add(const PaymentStarted()),
            style: FilledButton.styleFrom(
              minimumSize: Size.fromHeight(buttonHeight()),
            ),
            child: const Text('Thanh toán lại'),
          ),
        SizedBox(height: 8.h),
        TextButton(
          onPressed: () => context.pop(ticket),
          style: TextButton.styleFrom(
            minimumSize: Size.fromHeight(buttonHeight(48)),
          ),
          child: const Text('Xem vé'),
        ),
      ],
    ),
  );
}
