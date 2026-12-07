import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../../core/constants/routes/app_routes.dart';
import '../../../../core/constants/themes/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/info_row.dart';
import '../../../../core/widgets/loading_skeleton.dart';
import '../../../../core/widgets/status_message.dart';
import '../../domain/entities/reservation.dart';
import '../bloc/ticket_bloc.dart';
import '../reservation_labels.dart';
import '../reservation_placeholder.dart';

/// One ticket: the QR and backup code to show at the counter, when and where to pick up,
/// what to pay, and cancelling until pickup starts.
class TicketScreen extends StatelessWidget {
  const TicketScreen({super.key});

  @override
  Widget build(BuildContext context) => BlocConsumer<TicketBloc, TicketState>(
        listenWhen: (prev, next) => next.cancelFailure != null && prev.cancelFailure != next.cancelFailure,
        listener: (context, state) => ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(cancelError(state.cancelFailure!)))),
        builder: (context, state) {
          final ticket = state.reservation;
          if (ticket != null) return _Ticket(ticket: ticket, cancelling: state.cancelling);
          return Scaffold(
            appBar: AppBar(),
            body: switch (state.failure) {
              null => LoadingSkeleton(child: _TicketBody(ticket: placeholderTicket, cancelling: false)),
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
  const _Ticket({required this.ticket, required this.cancelling});
  final Reservation ticket;
  final bool cancelling;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Vé của bạn')),
        body: _TicketBody(ticket: ticket, cancelling: cancelling),
        bottomNavigationBar: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: FilledButton.tonal(
              onPressed: () => context.go(AppRoutes.discover),
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
              child: const Text('Xem túi khác'),
            ),
          ),
        ),
      );
}

/// QR, code, pickup details and cancel. Also drawn from sample data as the loading skeleton.
class _TicketBody extends StatelessWidget {
  const _TicketBody({required this.ticket, required this.cancelling});
  final Reservation ticket;
  final bool cancelling;

  Future<void> _confirmCancel(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Hủy giữ túi?'),
        content: Text('Quán sẽ mở bán lại ${ticket.quantity} túi này cho người khác.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialog, false), child: const Text('Không')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Theme.of(context).colorScheme.error),
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text('Hủy giữ túi'),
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
    // A short page: build all of it (a lazy list would skip what is below the fold).
    return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Icon(
            r.isCancelled ? Icons.cancel_outlined : Icons.check_circle,
            color: r.isCancelled ? AppColors.muted : AppColors.success,
          ),
          const SizedBox(width: 8),
          Expanded(child: Text(r.isCancelled ? 'Đã hủy giữ túi' : 'Đã giữ túi cho bạn', style: text.headlineSmall)),
        ]),
        const SizedBox(height: 4),
        Text(
          r.isCancelled
              ? 'Túi đã được mở bán lại cho người khác.'
              : 'Đưa mã QR này cho quán khi nhận túi.',
          style: text.bodyMedium?.copyWith(color: AppColors.muted),
        ),
        if (r.qrToken case final qr?) ...[
          const SizedBox(height: 20),
          DecoratedBox(
            decoration: BoxDecoration(color: AppColors.soft, borderRadius: BorderRadius.circular(16)),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
              child: Column(children: [
                DecoratedBox(
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
                  child: QrImageView(
                    data: qr,
                    size: 208,
                    padding: const EdgeInsets.all(12),
                    semanticsLabel: 'Mã QR nhận túi',
                  ),
                ),
                const SizedBox(height: 16),
                Text('Mã dự phòng', style: text.bodyMedium?.copyWith(color: AppColors.muted)),
                const SizedBox(height: 4),
                Text(
                  ticketCode(r.code),
                  semanticsLabel: r.code.split('').join(' '), // read out one character at a time
                  style: text.headlineMedium?.copyWith(
                    fontSize: 30,
                    letterSpacing: 3,
                    color: AppColors.primaryStrong,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ]),
            ),
          ),
        ],
        const SizedBox(height: 24),
        Text(r.bagName, style: text.titleLarge),
        const SizedBox(height: 2),
        Text(r.store.name, style: text.bodyMedium?.copyWith(color: AppColors.muted)),
        const Divider(height: 32),
        InfoRow(
          icon: Icons.schedule,
          title: '${vnDay(r.pickupStart, now: now)}, ${vnRange(r.pickupStart, r.pickupEnd)}',
        ),
        InfoRow(icon: Icons.place_outlined, title: r.store.fullAddress),
        InfoRow(icon: Icons.shopping_bag_outlined, title: '${r.quantity} túi'),
        InfoRow(icon: Icons.payments_outlined, title: 'Trả ${formatVnd(r.totalPrice)} tại quán khi nhận túi'),
        if (r.canCancel(now)) ...[
          const SizedBox(height: 8),
          Center(
            child: TextButton.icon(
              onPressed: cancelling ? null : () => _confirmCancel(context),
              style: TextButton.styleFrom(foregroundColor: error),
              icon: cancelling
                  ? SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2, color: error))
                  : const Icon(Icons.close),
              label: const Text('Hủy giữ túi'),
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
