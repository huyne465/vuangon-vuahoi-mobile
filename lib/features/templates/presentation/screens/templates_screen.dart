import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/abstracts/base_state.dart';
import '../../../../core/constants/routes/app_routes.dart';
import '../../../../core/constants/themes/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../core/widgets/loading_skeleton.dart';
import '../../../../core/widgets/status_message.dart';
import '../../../catalog/presentation/widgets/bag_image.dart';
import '../../domain/entities/bag_template.dart';
import '../bloc/templates_bloc.dart';

/// "Túi mẫu": what the store sells. Owners add and edit; staff only look.
class TemplatesScreen extends StatelessWidget {
  const TemplatesScreen({super.key, required this.storeId, required this.canEdit});
  final String storeId;
  final bool canEdit;

  Future<void> _open(BuildContext context, BagTemplate? template) async {
    final bloc = context.read<TemplatesBloc>();
    await context.push(AppRoutes.editTemplate(storeId), extra: template);
    bloc.add(const TemplatesRequested()); // names, prices, photos or archiving may have changed
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Túi mẫu')),
    bottomNavigationBar: canEdit
        ? SafeArea(
            top: false,
            child: Padding(
              padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 12.h),
              child: FilledButton.icon(
                onPressed: () => _open(context, null),
                icon: const Icon(Icons.add),
                label: const Text('Thêm túi mẫu'),
                style: FilledButton.styleFrom(minimumSize: Size.fromHeight(buttonHeight())),
              ),
            ),
          )
        : null,
    body: BlocBuilder<TemplatesBloc, TemplatesState>(
      builder: (context, state) {
        final items = state.items;
        if (items == null) {
          if (state.failure case final failure?) {
            return StatusMessage(
              icon: Icons.wifi_off_rounded,
              title: 'Chưa tải được túi mẫu',
              body: failureHint(failure),
              action: FilledButton.tonal(
                onPressed: () => context.read<TemplatesBloc>().add(const TemplatesRequested()),
                child: const Text('Thử lại'),
              ),
            );
          }
          return LoadingSkeleton(
            child: ListView(
              padding: EdgeInsets.fromLTRB(16.w, 16.h, 16.w, 16.h),
              children: [for (var i = 0; i < 3; i++) _Row(template: _placeholder)],
            ),
          );
        }
        if (items.isEmpty) {
          return StatusMessage(
            icon: Icons.shopping_bag_outlined,
            title: 'Chưa có túi mẫu nào',
            body: canEdit ? 'Thêm túi đầu tiên: tên, giá gốc, giá bán và ảnh.' : 'Chủ quán chưa thêm túi mẫu nào.',
          );
        }
        return RefreshIndicator(
          onRefresh: () async {
            final bloc = context.read<TemplatesBloc>()..add(const TemplatesRequested());
            await bloc.stream.firstWhere((s) => s.status != Status.loading);
          },
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.fromLTRB(16.w, 16.h, 16.w, 16.h),
            children: [for (final t in items) _Row(template: t, onTap: canEdit ? () => _open(context, t) : null)],
          ),
        );
      },
    ),
  );
}

const _placeholder = BagTemplate(
  id: '-',
  name: 'Túi bánh mì cuối ngày',
  originalPrice: 70000,
  salePrice: 29000,
  archived: false,
  hasPhoto: false,
  imageMd: '',
);

class _Row extends StatelessWidget {
  const _Row({required this.template, this.onTap});
  final BagTemplate template;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = template;
    final text = Theme.of(context).textTheme;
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
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.all(12.r),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12.r),
                  child: SizedBox.square(
                    dimension: 64.r,
                    child: BagImage(url: t.imageMd),
                  ),
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(t.name, style: text.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
                      SizedBox(height: 4.h),
                      Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text: formatVnd(t.salePrice),
                              style: text.bodyLarge?.copyWith(
                                color: AppColors.primaryStrong,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const TextSpan(text: '  '),
                            TextSpan(
                              text: formatVnd(t.originalPrice),
                              style: text.bodyMedium?.copyWith(
                                color: AppColors.muted,
                                decoration: TextDecoration.lineThrough,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (!t.hasPhoto) Text('Chưa có ảnh', style: text.bodySmall?.copyWith(color: AppColors.muted)),
                      if (t.archived) ...[
                        SizedBox(height: 6.h),
                        DecoratedBox(
                          decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(999)),
                          child: Padding(
                            padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
                            child: Text('Ngừng bán', style: text.labelMedium?.copyWith(color: AppColors.muted)),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
