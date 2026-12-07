import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/constants/themes/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/info_row.dart';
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
          padding: EdgeInsets.fromLTRB(16, 8, 16, 16 + MediaQuery.viewInsetsOf(context).bottom),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              Icon(icon, color: color),
              const SizedBox(width: 8),
              Expanded(child: Text(label, style: text.headlineSmall?.copyWith(color: color))),
            ]),
            const SizedBox(height: 4),
            Text(
              done ? 'Đã giao $collected túi. Nhớ thu ${formatVnd(t.unitPrice * collected)} tại quầy.' : pickupStateHint(check.state),
              style: text.bodyMedium?.copyWith(color: AppColors.muted),
            ),
            const Divider(height: 28),
            InfoRow(icon: Icons.person_outline, title: t.buyerName ?? 'Khách'),
            if (t.buyerPhone case final phone?)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () => launchUrl(Uri(scheme: 'tel', path: phone)),
                  icon: const Icon(Icons.call_outlined),
                  label: Text(vnPhone(phone)),
                  style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                ),
              ),
            InfoRow(icon: Icons.shopping_bag_outlined, title: t.bagName, subtitle: 'Mã ${ticketCode(t.code)}'),
            InfoRow(icon: Icons.schedule, title: '${vnDay(t.pickupStart)}, ${vnRange(t.pickupStart, t.pickupEnd)}'),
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
                SizedBox(width: 40, child: Text('$quantity', textAlign: TextAlign.center, style: text.titleMedium)),
                IconButton.outlined(
                  tooltip: 'Tăng số túi',
                  onPressed: confirming || quantity >= t.quantity ? null : () => setState(() => _quantity = quantity + 1),
                  icon: const Icon(Icons.add),
                ),
              ]),
              if (quantity < t.quantity)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    'Khách đặt ${t.quantity} túi. Túi không giao sẽ không được bán lại.',
                    style: text.bodySmall?.copyWith(color: AppColors.muted),
                  ),
                ),
            ],
            if (state.confirmFailure case final f?)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(confirmError(f), style: text.bodyMedium?.copyWith(color: Theme.of(context).colorScheme.error)),
              ),
            const SizedBox(height: 16),
            if (canConfirm)
              FilledButton(
                onPressed: confirming ? null : () => _confirm(context, check, quantity),
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                child: confirming
                    ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Text('Xác nhận đã giao'),
              )
            else
              FilledButton.tonal(
                onPressed: () => Navigator.pop(context),
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                child: Text(done ? 'Quét vé tiếp' : 'Đóng'),
              ),
          ]),
        ),
      ));
    });
  }
}
