import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/abstracts/base_state.dart';
import '../../../../core/constants/themes/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/loading_skeleton.dart';
import '../../../../core/widgets/status_message.dart';
import '../../domain/entities/revenue.dart';
import '../bloc/revenue_bloc.dart';

/// "Doanh thu" for store owners: a month of sales, the platform's commission on them, and the online balance.
class RevenueScreen extends StatelessWidget {
  const RevenueScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Doanh thu')),
        body: BlocBuilder<RevenueBloc, RevenueState>(builder: (context, state) {
          final bloc = context.read<RevenueBloc>();
          final current = vnMonthOf(DateTime.now());
          final isCurrent = state.month == current;
          final header = Padding(
            padding: EdgeInsets.symmetric(horizontal: 8.w),
            child: Row(children: [
              IconButton(
                tooltip: 'Tháng trước',
                onPressed: () => bloc.add(const RevenueMonthMoved(-1)),
                icon: const Icon(Icons.chevron_left),
              ),
              Expanded(
                child: Text(
                  'Tháng ${state.month.month}/${state.month.year}',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                ),
              ),
              IconButton(
                tooltip: 'Tháng sau',
                onPressed: isCurrent ? null : () => bloc.add(const RevenueMonthMoved(1)),
                icon: const Icon(Icons.chevron_right),
              ),
            ]),
          );
          final revenue = state.revenue;
          final Widget body;
          if (revenue != null) {
            body = _Figures(revenue: revenue, refreshing: state.status == Status.loading);
          } else if (state.status == Status.failure) {
            body = StatusMessage(
              icon: state.lostAccess ? Icons.lock_outline : Icons.wifi_off_rounded,
              title: state.lostAccess ? 'Chỉ chủ quán xem được doanh thu' : 'Chưa tải được doanh thu',
              body: state.lostAccess ? 'Tài khoản của bạn không còn là chủ quán này.' : failureHint(state.failure!),
              action: state.lostAccess
                  ? null
                  : FilledButton.tonal(onPressed: () => bloc.add(const RevenueRequested()), child: const Text('Thử lại')),
            );
          } else {
            body = LoadingSkeleton(child: _Figures(revenue: _placeholder, refreshing: false));
          }
          return RefreshIndicator(
            onRefresh: () async {
              bloc.add(const RevenueRequested());
              await bloc.stream.firstWhere((s) => s.status != Status.loading);
            },
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.only(bottom: 24.h),
              children: [header, body],
            ),
          );
        }),
      );
}

const _placeholder = Revenue(
  from: '2026-01-01',
  to: '2026-01-31',
  tickets: 12,
  bags: 20,
  grossVnd: 1250000,
  commissionBps: 1000,
  sellerPayableVnd: 0,
  paidOutVnd: 0,
  availableVnd: 0,
);

class _Figures extends StatelessWidget {
  const _Figures({required this.revenue, required this.refreshing});
  final Revenue revenue;
  final bool refreshing;

  @override
  Widget build(BuildContext context) {
    final r = revenue;
    final percent = (r.commissionBps / 100).toStringAsFixed(r.commissionBps % 100 == 0 ? 0 : 1).replaceAll('.', ',');
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16.w),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SizedBox(height: 2.h, child: refreshing ? const LinearProgressIndicator() : null),
        SizedBox(height: 8.h),
        _Card(children: [
          _Line(label: 'Đã bán', value: '${r.tickets} vé · ${r.bags} túi'),
          _Line(label: 'Khách đã trả', value: formatVnd(r.grossVnd), strong: true),
          _Line(label: 'Phí nền tảng ($percent%), ước tính', value: formatVnd(r.commissionVnd)),
        ]),
        if (r.hasOnline) ...[
          SizedBox(height: 16.h),
          Text('Thanh toán online', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
          SizedBox(height: 8.h),
          _Card(children: [
            _Line(label: 'Quán được nhận', value: formatVnd(r.sellerPayableVnd)),
            _Line(label: 'Đã chi trả', value: formatVnd(r.paidOutVnd)),
            _Line(label: 'Có thể chi trả', value: formatVnd(r.availableVnd), strong: true),
          ]),
          SizedBox(height: 6.h),
          Text(
            'Tiền online được chi trả sau 7 ngày kể từ ngày bán.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.muted),
          ),
        ],
      ]),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(color: AppColors.line),
        ),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
          child: Column(children: children),
        ),
      );
}

class _Line extends StatelessWidget {
  const _Line({required this.label, required this.value, this.strong = false});
  final String label;
  final String value;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 8.h),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(child: Text(label, style: text.bodyMedium?.copyWith(color: AppColors.muted))),
        SizedBox(width: 12.w),
        Text(
          value,
          style: (strong ? text.titleMedium : text.bodyLarge)?.copyWith(
            color: AppColors.ink,
            fontWeight: strong ? FontWeight.w700 : FontWeight.w500,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ]),
    );
  }
}
