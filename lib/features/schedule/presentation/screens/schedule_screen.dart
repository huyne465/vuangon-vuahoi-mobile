import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/abstracts/base_state.dart';
import '../../../../core/constants/themes/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../core/widgets/loading_skeleton.dart';
import '../../../../core/widgets/status_message.dart';
import '../../domain/entities/listing.dart';
import '../bloc/schedule_bloc.dart';
import '../schedule_labels.dart';
import '../widgets/listing_sheet.dart';

/// "Lịch bán": which bags the store sells on a day. Owners add, edit, pause and copy; staff only look.
class ScheduleScreen extends StatelessWidget {
  const ScheduleScreen({super.key, required this.canEdit});
  final bool canEdit;

  Future<void> _edit(BuildContext context, Listing? existing) async {
    final bloc = context.read<ScheduleBloc>();
    final onDay = {for (final l in bloc.state.items ?? const <Listing>[]) l.templateId};
    final choices = [
      for (final t in bloc.state.templates)
        if (!onDay.contains(t.id)) t,
    ]; // one listing per bag a day
    if (existing == null && choices.isEmpty) {
      final message = bloc.state.templates.isEmpty
          ? 'Chưa có túi mẫu nào đang bán. Thêm trong "Túi mẫu" trước.'
          : 'Mọi túi đã có trong ngày này. Sửa số lượng ở từng túi.';
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message)));
      return;
    }
    final draft = await showListingSheet(
      context,
      templates: choices,
      existing: existing,
      today: bloc.state.offset == 0,
    );
    if (draft != null) bloc.add(ListingSaved(draft, existing: existing));
  }

  @override
  Widget build(BuildContext context) => BlocConsumer<ScheduleBloc, ScheduleState>(
    listenWhen: (prev, next) => prev.status == Status.loading && next.status != Status.loading,
    listener: (context, state) {
      final message = switch (state) {
        ScheduleState(:final failure?, action: _?) => scheduleError(failure),
        ScheduleState(:final failure?, items: _?) => failureHint(failure),
        ScheduleState(action: ScheduleActionKind.save, status: Status.success) => 'Đã lưu lịch bán.',
        ScheduleState(action: ScheduleActionKind.copy, :final copied?) => copiedMessage(copied),
        _ => null,
      };
      if (message != null) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(message)));
      }
    },
    builder: (context, state) {
      final bloc = context.read<ScheduleBloc>();
      return Scaffold(
        appBar: AppBar(title: const Text('Lịch bán')),
        bottomNavigationBar: canEdit
            ? SafeArea(
                top: false,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 12.h),
                  child: Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: state.busy ? null : () => bloc.add(const ScheduleCopied()),
                          style: OutlinedButton.styleFrom(minimumSize: Size.fromHeight(buttonHeight())),
                          child: Text(
                            state.offset == 0 ? 'Chép hôm qua' : 'Chép hôm trước',
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                      SizedBox(width: 8.w),
                      Expanded(
                        child: FilledButton(
                          onPressed: state.busy ? null : () => _edit(context, null),
                          style: FilledButton.styleFrom(minimumSize: Size.fromHeight(buttonHeight())),
                          child: const Text('Thêm túi', textAlign: TextAlign.center),
                        ),
                      ),
                    ],
                  ),
                ),
              )
            : null,
        body: Column(
          children: [
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 4.w),
              child: Row(
                children: [
                  IconButton(
                    tooltip: 'Ngày trước',
                    icon: const Icon(Icons.chevron_left),
                    onPressed: state.offset > 0 ? () => bloc.add(ScheduleDayChosen(state.offset - 1)) : null,
                  ),
                  Expanded(
                    child: Text(
                      dayTitle(state.offset, state.date),
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Ngày sau',
                    icon: const Icon(Icons.chevron_right),
                    onPressed: state.offset < maxDaysAhead ? () => bloc.add(ScheduleDayChosen(state.offset + 1)) : null,
                  ),
                ],
              ),
            ),
            Expanded(child: _body(context, state)),
          ],
        ),
      );
    },
  );

  Widget _body(BuildContext context, ScheduleState state) {
    final bloc = context.read<ScheduleBloc>();
    final items = state.items;
    if (items == null) {
      if (state.failure case final failure?) {
        return StatusMessage(
          icon: Icons.wifi_off_rounded,
          title: 'Chưa tải được lịch bán',
          body: failureHint(failure),
          action: FilledButton.tonal(
            onPressed: () => bloc.add(const ScheduleRefreshed()),
            child: const Text('Thử lại'),
          ),
        );
      }
      return LoadingSkeleton(
        child: ListView(
          padding: EdgeInsets.fromLTRB(16.w, 16.h, 16.w, 16.h),
          children: [for (var i = 0; i < 3; i++) _Card(listing: _placeholder, canEdit: false)],
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: () async {
        bloc.add(const ScheduleRefreshed());
        await bloc.stream.firstWhere((s) => s.status != Status.loading);
      },
      child: items.isEmpty
          ? ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                StatusMessage(
                  icon: Icons.event_busy_outlined,
                  title: 'Chưa có túi nào trong ngày này',
                  body: canEdit ? 'Thêm túi, hoặc chép lịch của hôm trước.' : 'Chủ quán chưa lên lịch cho ngày này.',
                ),
              ],
            )
          : ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.fromLTRB(16.w, 16.h, 16.w, 16.h),
              children: [
                for (final l in items)
                  _Card(
                    listing: l,
                    canEdit: canEdit && !state.busy,
                    onEdit: () => _edit(context, l),
                    onPause: () => bloc.add(ListingPauseToggled(l)),
                  ),
              ],
            ),
    );
  }
}

final _placeholder = Listing(
  id: '-',
  templateId: '-',
  name: 'Túi bánh mì cuối ngày',
  salePrice: 29000,
  quantityTotal: 6,
  quantityLeft: 4,
  booked: 2,
  pickupStart: DateTime.utc(2026, 1, 1, 11),
  pickupEnd: DateTime.utc(2026, 1, 1, 13),
  status: ListingStatus.open,
  bookable: true,
);

/// Text flush with the card's lines, tap target still 48 dp.
final _link = TextButton.styleFrom(
  padding: EdgeInsets.zero,
  minimumSize: const Size(48, 48),
  alignment: Alignment.centerLeft,
);

class _Card extends StatelessWidget {
  const _Card({required this.listing, required this.canEdit, this.onEdit, this.onPause});
  final Listing listing;
  final bool canEdit;
  final VoidCallback? onEdit;
  final VoidCallback? onPause;

  @override
  Widget build(BuildContext context) {
    final l = listing;
    final text = Theme.of(context).textTheme;
    final live = l.status == ListingStatus.open && l.bookable;
    return Padding(
      padding: EdgeInsets.only(bottom: 12.h),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(color: AppColors.line),
        ),
        child: Padding(
          padding: EdgeInsets.all(12.r),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8.w,
                runSpacing: 4.h,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(l.name, style: text.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: live ? AppColors.soft : AppColors.surface,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 2.h),
                      child: Text(
                        listingChip(l),
                        style: text.labelMedium?.copyWith(color: live ? AppColors.primaryStrong : AppColors.muted),
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 4.h),
              Text('Lấy ${vnRange(l.pickupStart, l.pickupEnd)} · ${formatVnd(l.salePrice)}', style: text.bodyMedium),
              Text(
                'Đã đặt ${l.booked}/${l.quantityTotal} · còn ${l.quantityLeft}',
                style: text.bodyMedium?.copyWith(color: AppColors.muted),
              ),
              if (canEdit && l.status != ListingStatus.closed)
                Wrap(
                  spacing: 8.w,
                  children: [
                    TextButton(onPressed: onEdit, style: _link, child: const Text('Sửa')),
                    TextButton(
                      onPressed: onPause,
                      style: _link,
                      child: Text(l.status == ListingStatus.paused ? 'Mở bán lại' : 'Tạm dừng'),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}
