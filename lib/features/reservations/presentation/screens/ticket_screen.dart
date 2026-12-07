import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/routes/app_routes.dart';
import '../../../../core/constants/themes/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/info_row.dart';
import '../../domain/entities/reservation.dart';
import '../reservation_labels.dart';

/// The booked bag: the code to show at the counter, when and where to pick up, what to pay.
class TicketScreen extends StatelessWidget {
  const TicketScreen({super.key, required this.reservation});
  final Reservation reservation;

  @override
  Widget build(BuildContext context) {
    final r = reservation;
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Vé của bạn')),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 32), children: [
        Row(children: [
          const Icon(Icons.check_circle, color: AppColors.success),
          const SizedBox(width: 8),
          Expanded(child: Text('Đã giữ túi cho bạn', style: text.headlineSmall)),
        ]),
        const SizedBox(height: 4),
        Text('Đưa mã này cho quán khi nhận túi.', style: text.bodyMedium?.copyWith(color: AppColors.muted)),
        const SizedBox(height: 20),
        DecoratedBox(
          decoration: BoxDecoration(color: AppColors.soft, borderRadius: BorderRadius.circular(16)),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
            child: Column(children: [
              Text('Mã nhận túi', style: text.bodyMedium?.copyWith(color: AppColors.muted)),
              const SizedBox(height: 6),
              Text(
                ticketCode(r.code),
                semanticsLabel: r.code.split('').join(' '), // read out one character at a time
                style: text.headlineMedium?.copyWith(
                  fontSize: 34,
                  letterSpacing: 3,
                  color: AppColors.primaryStrong,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ]),
          ),
        ),
        const SizedBox(height: 24),
        Text(r.bagName, style: text.titleLarge),
        const SizedBox(height: 2),
        Text(r.store.name, style: text.bodyMedium?.copyWith(color: AppColors.muted)),
        const Divider(height: 32),
        InfoRow(icon: Icons.schedule, title: 'Hôm nay, ${vnRange(r.pickupStart, r.pickupEnd)}'),
        InfoRow(icon: Icons.place_outlined, title: r.store.fullAddress),
        InfoRow(icon: Icons.shopping_bag_outlined, title: '${r.quantity} túi'),
        InfoRow(icon: Icons.payments_outlined, title: 'Trả ${formatVnd(r.totalPrice)} tại quán khi nhận túi'),
      ]),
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
}
