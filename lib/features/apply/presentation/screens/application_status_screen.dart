import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/abstracts/base_state.dart';
import '../../../../core/constants/routes/app_routes.dart';
import '../../../../core/constants/themes/app_theme.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../core/widgets/key_value_row.dart';
import '../../../../core/widgets/loading_skeleton.dart';
import '../../../../core/widgets/note_box.dart';
import '../../../../core/widgets/status_message.dart';
import '../../../../core/widgets/tag.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_event.dart';
import '../../../auth/presentation/bloc/auth_state.dart';
import '../../../catalog/presentation/catalog_labels.dart';
import '../../domain/entities/store_application.dart';
import '../application_labels.dart';
import '../bloc/application_bloc.dart';

/// Where the latest store application stands: waiting, rejected (with the reason) or approved.
class ApplicationStatusScreen extends StatefulWidget {
  const ApplicationStatusScreen({super.key});

  @override
  State<ApplicationStatusScreen> createState() =>
      _ApplicationStatusScreenState();
}

class _ApplicationStatusScreenState extends State<ApplicationStatusScreen> {
  bool _entering =
      false; // "Vào Quán của tôi" pressed, waiting for /me to list the store
  bool _enterFailed = false;

  Future<void> _refresh() async {
    final bloc = context.read<ApplicationBloc>()
      ..add(const ApplicationRequested());
    await bloc.stream.firstWhere((s) => s.status != Status.loading);
  }

  void _enter() {
    setState(() {
      _entering = true;
      _enterFailed = false;
    });
    context.read<AuthBloc>().add(const AuthMeRequested());
  }

  /// Rejected: open the form with the old answers, then re-check once it was sent.
  Future<void> _resubmit(StoreApplication application) async {
    final bloc = context.read<ApplicationBloc>();
    final sent = await context.push<bool>(AppRoutes.apply, extra: application);
    if (sent == true && !bloc.isClosed) bloc.add(const ApplicationRequested());
  }

  @override
  Widget build(BuildContext context) => BlocListener<AuthBloc, AuthState>(
    listenWhen: (_, auth) => _entering && auth.status != Status.loading,
    listener: (context, auth) {
      if (auth.me?.stores.isNotEmpty ?? false) {
        return context.go(AppRoutes.store);
      }
      setState(() {
        _entering = false;
        _enterFailed = true;
      });
    },
    child: Scaffold(
      appBar: AppBar(
        title: const Text('Hồ sơ đăng ký bán hàng'),
        actions: [
          IconButton(
            tooltip: 'Kiểm tra lại',
            icon: const Icon(Icons.refresh),
            onPressed: () => context.read<ApplicationBloc>().add(
              const ApplicationRequested(),
            ),
          ),
        ],
      ),
      body: BlocBuilder<ApplicationBloc, ApplicationState>(
        builder: (context, state) {
          final application = state.application;
          final Widget content;
          if (application != null) {
            content = _Details(
              application: application,
              entering: _entering,
              enterFailed: _enterFailed,
              onEnter: _enter,
              onResubmit: () => _resubmit(application),
            );
          } else if (state.status == Status.failure) {
            content = StatusMessage(
              icon: Icons.cloud_off_outlined,
              title: 'Chưa tải được hồ sơ',
              body: failureHint(state.failure!),
              action: FilledButton.tonal(
                onPressed: () => context.read<ApplicationBloc>().add(
                  const ApplicationRequested(),
                ),
                child: const Text('Thử lại'),
              ),
            );
          } else if (state.status == Status.success) {
            content = StatusMessage(
              icon: Icons.storefront_outlined,
              title: 'Bạn chưa gửi hồ sơ',
              body: 'Đăng ký để mở quán trên Vừa Ngon Vừa Hời.',
              action: FilledButton(
                onPressed: () => context.pushReplacement(AppRoutes.apply),
                child: const Text('Đăng ký bán hàng'),
              ),
            );
          } else {
            content = LoadingSkeleton(
              child: _Details(
                application: _placeholder,
                entering: false,
                enterFailed: false,
                onEnter: () {},
                onResubmit: () {},
              ),
            );
          }
          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.fromLTRB(
                16.w,
                8.h,
                16.w,
                32.h + MediaQuery.paddingOf(context).bottom,
              ),
              children: [content],
            ),
          );
        },
      ),
    ),
  );
}

final _placeholder = StoreApplication(
  id: 'placeholder',
  status: 'pending',
  name: 'Tiệm bánh mẫu',
  category: 'bakery',
  address: '12 Nguyễn Huệ, Quận 1',
  phone: '0912345678',
  taxCode: '0312345678',
  createdAt: DateTime(2026),
);

class _Details extends StatelessWidget {
  const _Details({
    required this.application,
    required this.entering,
    required this.enterFailed,
    required this.onEnter,
    required this.onResubmit,
  });
  final StoreApplication application;
  final bool entering;
  final bool enterFailed;
  final VoidCallback onEnter;
  final VoidCallback onResubmit;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final a = application;
    final (label, tone) = switch (a.status) {
      'approved' => ('Quán đã được duyệt', TagTone.success),
      'rejected' => ('Hồ sơ bị từ chối', TagTone.ink),
      _ => ('Đang chờ duyệt', TagTone.brand),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: Tag(label, tone: tone),
        ),
        SizedBox(height: 12.h),
        Text(a.name, style: text.headlineSmall),
        SizedBox(height: 16.h),
        if (a.isPending) ...[
          const NoteBox(
            'VNVH duyệt trong 1–2 ngày làm việc. Kéo xuống hoặc bấm Kiểm tra lại để xem kết quả.',
          ),
          SizedBox(height: 16.h),
        ],
        if (a.isRejected) ...[
          Text('Lý do từ chối', style: text.titleSmall),
          SizedBox(height: 4.h),
          Text(
            (a.adminNote ?? '').isEmpty
                ? 'VNVH chưa ghi lý do. Liên hệ hỗ trợ nếu cần.'
                : a.adminNote!,
            style: text.bodyMedium?.copyWith(color: AppColors.ink),
          ),
          SizedBox(height: 16.h),
        ],
        KeyValueRow(
          label: 'Ngày gửi',
          value: Text(applicationDate(a.createdAt), style: text.bodyMedium),
        ),
        KeyValueRow(
          label: 'Loại quán',
          value: Text(
            categoryLabels[a.category] ?? a.category,
            style: text.bodyMedium,
          ),
        ),
        KeyValueRow(
          label: 'Địa chỉ',
          value: Text(
            [
              a.address,
              if ((a.district ?? '').isNotEmpty) a.district!,
            ].join(', '),
            style: text.bodyMedium,
          ),
        ),
        KeyValueRow(
          label: 'Điện thoại',
          value: Text(a.phone, style: text.bodyMedium),
        ),
        KeyValueRow(
          label: 'GPKD / MST',
          value: Text(a.taxCode, style: text.bodyMedium),
        ),
        SizedBox(height: 16.h),
        if (a.isRejected)
          FilledButton(
            onPressed: onResubmit,
            style: FilledButton.styleFrom(
              minimumSize: Size.fromHeight(buttonHeight()),
            ),
            child: const Text('Sửa và gửi lại'),
          ),
        if (a.isApproved) ...[
          FilledButton(
            onPressed: entering ? null : onEnter,
            style: FilledButton.styleFrom(
              minimumSize: Size.fromHeight(buttonHeight()),
            ),
            child: entering
                ? SizedBox.square(
                    dimension: 20.r,
                    child: const CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Vào Quán của tôi'),
          ),
          if (enterFailed)
            Padding(
              padding: EdgeInsets.only(top: 8.h),
              child: Text(
                'Chưa mở được Quán của tôi. Thử lại.',
                style: text.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.error,
                ),
              ),
            ),
        ],
      ],
    );
  }
}
