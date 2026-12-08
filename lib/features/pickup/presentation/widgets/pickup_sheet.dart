import 'package:flutter/material.dart';
import '../../../../core/utils/responsive.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/constants/themes/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/info_row.dart';
import '../../../../core/widgets/form_error.dart';
import '../../../reservations/presentation/reservation_labels.dart';
import '../../domain/entities/pickup_check.dart';
import '../bloc/pickup_bloc.dart';
import '../pickup_labels.dart';

/// The ticket the store just scanned: state, buyer, bag, amount to collect, and handing the bags over.
class PickupSheet extends StatefulWidget {
  const PickupSheet({super.key});

  @override
  State<PickupSheet> createState() => _PickupSheetState();
}

class _PickupSheetState extends State<PickupSheet> {
  int? _quantity; // ephemeral: the stepper, starts at what was reserved

  Future<void> _confirm(BuildContext context, PickupCheck check, int quantity) async {
    final bloc = context.read<PickupBloc>();
    if (check.state == PickupState.early) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (dialog) => AlertDialog(
          title: const Text('Chưa tới giờ nhận'),
          content: Text('Khung giờ nhận bắt đầu lúc ${vnHm(check.ticket.pickupStart)}. Vẫn giao túi cho khách?'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialog, false), child: const Text('Không')),
            FilledButton(onPressed: () => Navigator.pop(dialog, true), child: const Text('Vẫn giao')),
          ],
        ),
      );
      if (ok != true) return;
    }
    bloc.add(PickupConfirmed(quantity));
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<PickupBloc, PickupBlocState>(builder: (context, state) {
      final check = state.check;
      if (check == null) return const SizedBox.shrink();
      final t = check.ticket;
      final text = Theme.of(context).textTheme;
      final done = state.phase == PickupPhase.done;
      final confirming = state.phase == PickupPhase.confirming;
      final canConfirm = !done && check.state.canConfirm;
      final quantity = (_quantity ?? t.quantity).clamp(1, t.quantity);
      final collected = done || check.state == PickupState.alreadyPicked ? (t.pickedUpQuantity ?? t.quantity) : quantity;
      final (icon, color) = switch (check.state) {
        _ when done => (Icons.check_circle, AppColors.success),
        PickupState.eligible => (Icons.check_circle, AppColors.success),
        PickupState.early => (Icons.schedule, AppColors.primaryStrong),
        _ => (Icons.block, Theme.of(context).colorScheme.error),
      };
      final label = done ? 'Đã xác nhận giao' : pickupStateLabel(check.state);
      return PopScope(
        canPop: !confirming,
        child: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 16.h + MediaQuery.viewInsetsOf(context).bottom),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              Icon(icon, color: color),
              SizedBox(width: 8.w),
              Expanded(child: Text(label, style: text.headlineSmall?.copyWith(color: color))),
            ]),
            SizedBox(height: 4.h),
            Text(
              done
                  ? (t.isOnline ? 'Đã giao $collected túi.' : 'Đã giao $collected túi. Nhớ thu ${formatVnd(t.unitPrice * collected)} tại quầy.')
                  : (t.isOnline && check.state == PickupState.eligible ? 'Giao túi cho khách. Khách đã thanh toán online.' : pickupStateHint(check.state)),
              style: text.bodyMedium?.copyWith(color: AppColors.muted),
            ),
            Divider(height: 28.h),
            InfoRow(icon: Icons.person_outline, title: t.buyerName ?? 'Khách'),
            if (t.buyerPhone case final phone?)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () => launchUrl(Uri(scheme: 'tel', path: phone)),
                  icon: const Icon(Icons.call_outlined),
                  label: Text(vnPhone(phone)),
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    minimumSize: Size(48.w, buttonHeight(48)),
                    alignment: Alignment.centerLeft,
                  ),
                ),
              ),
            InfoRow(icon: Icons.shopping_bag_outlined, title: t.bagName, subtitle: 'Mã ${ticketCode(t.code)}'),
            InfoRow(icon: Icons.schedule, title: '${vnDay(t.pickupStart)}, ${vnRange(t.pickupStart, t.pickupEnd)}'),
            if (done || check.state.canConfirm || check.state == PickupState.alreadyPicked)
              if (t.isOnline)
                const InfoRow(icon: Icons.check_circle_outline, title: 'Đã thanh toán online', subtitle: 'Không thu tiền tại quầy')
              else if (t.isCash)
                _CashDue(
                  amount: collected == t.quantity ? (t.amountDue ?? t.unitPrice * collected) : t.unitPrice * collected,
                  detail: '$collected túi x ${formatVnd(t.unitPrice)}',
                )
              else
                InfoRow(
                  icon: Icons.payments_outlined,
                  title: 'Thu ${formatVnd(t.unitPrice * collected)} tại quầy',
                  subtitle: '$collected túi x ${formatVnd(t.unitPrice)}',
                ),
            if (canConfirm) ...[
              Row(children: [
                Expanded(child: Text('Số túi giao', style: text.bodyLarge)),
                IconButton.outlined(
                  tooltip: 'Giảm số túi',
                  onPressed: confirming || quantity <= 1 ? null : () => setState(() => _quantity = quantity - 1),
                  icon: const Icon(Icons.remove),
                ),
                SizedBox(width: 40.w, child: Text('$quantity', textAlign: TextAlign.center, style: text.titleMedium)),
                IconButton.outlined(
                  tooltip: 'Tăng số túi',
                  onPressed: confirming || quantity >= t.quantity ? null : () => setState(() => _quantity = quantity + 1),
                  icon: const Icon(Icons.add),
                ),
              ]),
              if (quantity < t.quantity)
                Padding(
                  padding: EdgeInsets.only(top: 4.h),
                  child: Text(
                    'Khách đặt ${t.quantity} túi. Túi không giao sẽ không được bán lại.',
                    style: text.bodySmall?.copyWith(color: AppColors.muted),
                  ),
                ),
            ],
            if (state.confirmFailure case final f?)
              FormError(confirmError(f)),
            SizedBox(height: 16.h),
            if (canConfirm)
              FilledButton(
                onPressed: confirming ? null : () => _confirm(context, check, quantity),
                style: FilledButton.styleFrom(minimumSize: Size.fromHeight(buttonHeight())),
                child: confirming
                    ? SizedBox.square(dimension: 20.r, child: const CircularProgressIndicator(strokeWidth: 2))
                    : const Text('Xác nhận đã giao'),
              )
            else
              FilledButton.tonal(
                onPressed: () => Navigator.pop(context),
                style: FilledButton.styleFrom(minimumSize: Size.fromHeight(buttonHeight())),
                child: Text(done ? 'Quét vé tiếp' : 'Đóng'),
              ),
          ]),
        ),
      ));
    });
  }
}

/// The cash the store must take before handing the bags over: a solid block so it cannot be missed.
class _CashDue extends StatelessWidget {
  const _CashDue({required this.amount, required this.detail});
  final int amount;
  final String detail;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 8.h),
      child: DecoratedBox(
        decoration: BoxDecoration(color: AppColors.primaryStrong, borderRadius: BorderRadius.circular(12.r)),
        child: Padding(
          padding: EdgeInsets.all(14.r),
          child: Row(children: [
            Icon(Icons.payments_outlined, color: Colors.white, size: 28.r),
            SizedBox(width: 12.w),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Thu tiền mặt ${formatVnd(amount)}', style: text.titleLarge?.copyWith(color: Colors.white, fontWeight: FontWeight.w800)),
                Text(detail, style: text.bodySmall?.copyWith(color: Colors.white)),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}
