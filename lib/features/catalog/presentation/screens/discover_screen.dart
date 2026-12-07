import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/abstracts/base_state.dart';
import '../../../../core/constants/routes/app_routes.dart';
import '../../../../core/constants/themes/app_theme.dart';
import '../../../../core/widgets/loading_skeleton.dart';
import '../../../../core/widgets/status_message.dart';
import '../../domain/entities/bag_query.dart';
import '../bloc/discover_bloc.dart';
import '../bloc/discover_event.dart';
import '../bloc/discover_state.dart';
import '../catalog_labels.dart';
import '../widgets/bag_card.dart';
import '../widgets/bag_placeholder.dart';
import '../widgets/filter_sheet.dart';

/// Today's bags: search, filter sheet, removable filter chips, pull to refresh.
/// Reads [DiscoverBloc] and sends it events; holds no data of its own.
class DiscoverScreen extends StatelessWidget {
  const DiscoverScreen({super.key});

  @override
  Widget build(BuildContext context) => BlocListener<DiscoverBloc, DiscoverState>(
        // A failed reload keeps the list on screen; say why without hiding it.
        listenWhen: (prev, next) => next.status == Status.failure && next.bags != null && prev.status != Status.failure,
        listener: (context, state) => ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text('Chưa tải được túi. ${failureHint(state.failure!)}'))),
        child: Scaffold(
          appBar: AppBar(title: const Text('Khám phá')),
          body: Column(children: [
            const _SearchBar(),
            const _ActiveFilters(),
            Expanded(
              child: BlocBuilder<DiscoverBloc, DiscoverState>(
                builder: (context, state) => Column(children: [
                  // A new query keeps the previous results on screen with a thin progress bar.
                  SizedBox(
                    height: 2,
                    child: state.status == Status.loading && state.bags != null ? const LinearProgressIndicator() : null,
                  ),
                  Expanded(
                    child: RefreshIndicator(
                      onRefresh: () async {
                        final bloc = context.read<DiscoverBloc>()..add(const DiscoverRequested());
                        await bloc.stream.firstWhere((s) => s.status != Status.loading);
                      },
                      child: _Results(state),
                    ),
                  ),
                ]),
              ),
            ),
          ]),
        ),
      );
}

class _SearchBar extends StatelessWidget {
  const _SearchBar();

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<DiscoverBloc>();
    final query = context.select((DiscoverBloc b) => b.state.query);
    return Padding(
      padding: EdgeInsets.fromLTRB(16.w, 0.h, 16.w, 8.h),
      child: Row(children: [
        Expanded(
          child: TextField(
            onChanged: (text) => bloc.add(DiscoverSearchChanged(text)),
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'Tìm món, quán hoặc quận',
              prefixIcon: const Icon(Icons.search),
              filled: true,
              fillColor: AppColors.surface,
              contentPadding: EdgeInsets.symmetric(vertical: 12.h),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12.r), borderSide: BorderSide.none),
            ),
          ),
        ),
        SizedBox(width: 8.w),
        Badge(
          isLabelVisible: query.hasFilters,
          smallSize: 8.r,
          backgroundColor: AppColors.primary,
          child: IconButton.filledTonal(
            tooltip: 'Bộ lọc',
            icon: const Icon(Icons.tune),
            onPressed: () async {
              final picked = await showFilterSheet(context, bloc.state.query);
              if (picked != null) bloc.add(DiscoverFiltersChanged(category: picked.$1, sort: picked.$2));
            },
          ),
        ),
      ]),
    );
  }
}

/// The picked category and sort as chips; the × resets just that one.
class _ActiveFilters extends StatelessWidget {
  const _ActiveFilters();

  @override
  Widget build(BuildContext context) {
    final query = context.select((DiscoverBloc b) => b.state.query);
    if (!query.hasFilters) return const SizedBox.shrink();
    void apply(String? category, BagSort sort) =>
        context.read<DiscoverBloc>().add(DiscoverFiltersChanged(category: category, sort: sort));
    return Padding(
      padding: EdgeInsets.fromLTRB(16.w, 0.h, 16.w, 8.h),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Wrap(spacing: 8.w, children: [
          if (query.category case final category?)
            InputChip(
              label: Text(categoryLabels[category] ?? category),
              deleteIcon: Icon(Icons.close, size: 18.r),
              onDeleted: () => apply(null, query.sort),
            ),
          if (query.sort != BagSort.soonest)
            InputChip(
              label: Text(query.sort.label),
              deleteIcon: Icon(Icons.close, size: 18.r),
              onDeleted: () => apply(query.category, BagSort.soonest),
            ),
        ]),
      ),
    );
  }
}

class _Results extends StatelessWidget {
  const _Results(this.state);
  final DiscoverState state;

  @override
  Widget build(BuildContext context) {
    const physics = AlwaysScrollableScrollPhysics(); // pull to refresh works even when short
    final padding = EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 24.h);
    final bloc = context.read<DiscoverBloc>();
    final bags = state.bags;

    if (bags == null) {
      if (state.failure case final failure?) {
        return ListView(physics: physics, padding: padding, children: [
          StatusMessage(
            icon: Icons.wifi_off_rounded,
            title: 'Chưa tải được túi hôm nay',
            body: failureHint(failure),
            action: FilledButton.tonal(onPressed: () => bloc.add(const DiscoverRequested()), child: const Text('Thử lại')),
          ),
        ]);
      }
      return LoadingSkeleton(
        child: ListView(
          physics: physics,
          padding: padding,
          children: [for (var i = 0; i < 3; i++) BagCard(bag: placeholderBag, onTap: () {})],
        ),
      );
    }

    if (bags.isEmpty) {
      final query = state.query;
      return ListView(physics: physics, padding: padding, children: [
        query.hasFilters || query.q.isNotEmpty
            ? StatusMessage(
                icon: Icons.search_off_rounded,
                title: 'Không có túi khớp bộ lọc',
                body: 'Thử bỏ bớt bộ lọc hoặc tìm từ khác.',
                action: query.hasFilters
                    ? TextButton(
                        onPressed: () => bloc.add(const DiscoverFiltersChanged(category: null, sort: BagSort.soonest)),
                        child: const Text('Xoá bộ lọc'),
                      )
                    : null,
              )
            : const StatusMessage(
                icon: Icons.shopping_bag_outlined,
                title: 'Chưa có túi nào mở bán',
                body: 'Các quán thường mở bán túi vào buổi chiều. Kéo xuống để tải lại.',
              ),
      ]);
    }

    return ListView.builder(
      physics: physics,
      padding: padding,
      itemCount: bags.length + 1,
      itemBuilder: (context, i) => i == 0
          ? Padding(
              padding: EdgeInsets.only(bottom: 12.h),
              child: Text(
                'Hôm nay · ${bags.length} túi đang mở',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.muted),
              ),
            )
          : BagCard(
              bag: bags[i - 1],
              onTap: () async {
                final bloc = context.read<DiscoverBloc>();
                await context.push(AppRoutes.bag(bags[i - 1].id), extra: bags[i - 1]);
                bloc.add(const DiscoverRequested()); // stock moved while the bag was open, or the user just booked it
              },
            ),
    );
  }
}
