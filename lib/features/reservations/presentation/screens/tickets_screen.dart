import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/abstracts/base_state.dart';
import '../../../../core/constants/routes/app_routes.dart';
import '../../../../core/constants/themes/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/loading_skeleton.dart';
import '../../../../core/widgets/status_message.dart';
import '../../../catalog/presentation/widgets/bag_image.dart';
import '../../domain/entities/reservation.dart';
import '../bloc/tickets_bloc.dart';
import '../reservation_placeholder.dart';

/// "Vé của tôi" tab: tickets still to pick up first (soonest on top), then the rest.
class TicketsScreen extends StatelessWidget {
  const TicketsScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Vé của tôi')),
        body: BlocBuilder<TicketsBloc, TicketsState>(builder: (context, state) {
          if (state.signedIn == false) {
            return StatusMessage(
              icon: Icons.confirmation_number_outlined,
              title: 'Đăng nhập để xem vé',
              body: 'Túi bạn giữ sẽ có vé ở đây, kèm mã QR để đưa cho quán.',
              action: FilledButton.tonal(onPressed: () => context.go(AppRoutes.account), child: const Text('Đăng nhập')),
            );
          }
          final items = state.items;
          if (items == null) {
            return state.failure == null
                ? LoadingSkeleton(
                    child: ListView(
                      physics: const NeverScrollableScrollPhysics(),
                      padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 24.h),
                      children: [for (var i = 0; i < 3; i++) _TicketCard(placeholderTicket, now: DateTime.now())],
                    ),
                  )
                : StatusMessage(
                    icon: Icons.wifi_off_rounded,
                    title: 'Chưa tải được vé',
                    body: failureHint(state.failure!),
                    action: FilledButton.tonal(
                      onPressed: () => context.read<TicketsBloc>().add(const TicketsRequested()),
                      child: const Text('Thử lại'),
                    ),
                  );
          }
          if (items.isEmpty) {
            return StatusMessage(
              icon: Icons.shopping_bag_outlined,
              title: 'Chưa có vé nào',
              body: 'Giữ một túi ở Khám phá, vé sẽ hiện ở đây.',
              action: FilledButton.tonal(onPressed: () => context.go(AppRoutes.discover), child: const Text('Khám phá túi')),
            );
          }
          final now = DateTime.now();
          final upcoming = items.where((r) => r.isUpcoming(now)).toList()
            ..sort((a, b) => a.pickupStart.compareTo(b.pickupStart));
          final past = items.where((r) => !r.isUpcoming(now)); // the API sends latest pickup first
          return Column(children: [
            SizedBox(
              height: 2,
              child: state.status == Status.loading ? const LinearProgressIndicator() : null,
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: () async {
                  final bloc = context.read<TicketsBloc>()..add(const TicketsRequested());
                  await bloc.stream.firstWhere((s) => s.status != Status.loading);
                },
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 24.h),
                  children: [
                    if (upcoming.isNotEmpty) ...[
                      const _SectionTitle('Sắp tới'),
                      for (final r in upcoming) _TicketCard(r, now: now),
                    ],
                    if (past.isNotEmpty) ...[
                      const _SectionTitle('Đã qua'),
                      for (final r in past) _TicketCard(r, now: now),
                    ],
                  ],
                ),
              ),
            ),
          ]);
        }),
      );
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title);
  final String title;

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.only(top: 12.h, bottom: 10.h),
        child: Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
      );
}

class _TicketCard extends StatelessWidget {
  const _TicketCard(this.ticket, {required this.now});
  final Reservation ticket;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final r = ticket;
    final text = Theme.of(context).textTheme;
    final (label, color, background) = switch (r) {
      _ when r.isCancelled => ('Đã hủy', AppColors.muted, AppColors.surface),
      _ when r.isNoShow => ('Không đến nhận', AppColors.muted, AppColors.surface),
      _ when r.isPickedUp => ('Đã nhận', AppColors.success, AppColors.success.withValues(alpha: 0.1)),
      _ when r.isUpcoming(now) => ('Đã giữ', AppColors.success, AppColors.success.withValues(alpha: 0.1)),
      _ => ('Hết giờ nhận', AppColors.muted, AppColors.surface),
    };
    return Padding(
      padding: EdgeInsets.only(bottom: 12.h),
      child: Material(
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16.r),
          side: const BorderSide(color: AppColors.line),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => context.push(AppRoutes.ticket(r.id), extra: r),
          child: Padding(
            padding: EdgeInsets.all(12.r),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12.r),
                child: SizedBox.square(dimension: 64.r, child: BagImage(url: r.imageMd)),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(r.bagName, style: text.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
                  Text(r.store.name, style: text.bodyMedium?.copyWith(color: AppColors.muted)),
                  SizedBox(height: 4.h),
                  Text(
                    '${vnDay(r.pickupStart, now: now)}, ${vnRange(r.pickupStart, r.pickupEnd)} · ${r.quantity} túi',
                    style: text.bodyMedium,
                  ),
                ]),
              ),
              SizedBox(width: 8.w),
              DecoratedBox(
                decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(999.r)),
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
                  child: Text(label, style: text.labelMedium?.copyWith(color: color, fontWeight: FontWeight.w600)),
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
