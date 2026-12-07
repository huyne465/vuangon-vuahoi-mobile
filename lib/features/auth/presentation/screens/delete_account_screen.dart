import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/abstracts/base_state.dart';
import '../../../../core/constants/themes/app_theme.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../core/widgets/status_message.dart';
import '../bloc/delete_account_bloc.dart';
import '../../../../core/widgets/form_error.dart';

/// Says plainly what deleting the account does, then asks once more.
class DeleteAccountScreen extends StatelessWidget {
  const DeleteAccountScreen({super.key});

  static const _effects = [
    'Vé chưa nhận sẽ bị hủy, túi được mở bán lại.',
    'Tên, số điện thoại và email của bạn bị xóa.',
    'Không thể hoàn tác.',
  ];

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final error = Theme.of(context).colorScheme.error;
    return BlocConsumer<DeleteAccountBloc, DeleteAccountState>(
      listenWhen: (_, state) => state.status == Status.success,
      listener: (context, _) {
        // The session is gone, so the account tab underneath already shows the sign-in form.
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Đã xóa tài khoản.')));
        context.pop();
      },
      builder: (context, state) {
        final busy = state.status == Status.loading || state.status == Status.success;
        return Scaffold(
          appBar: AppBar(title: const Text('Xóa tài khoản')),
          body: ListView(padding: EdgeInsets.fromLTRB(16.w, 24.h, 16.w, 32.h), children: [
            Text('Xóa tài khoản vĩnh viễn?', style: text.headlineSmall),
            SizedBox(height: 12.h),
            Text('Nếu bạn xóa:', style: text.bodyMedium?.copyWith(color: AppColors.muted)),
            SizedBox(height: 8.h),
            for (final line in _effects)
              Padding(
                padding: EdgeInsets.only(bottom: 8.h),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Padding(padding: EdgeInsets.only(top: 2.h), child: Icon(Icons.circle, size: 6.r, color: AppColors.muted)),
                  SizedBox(width: 12.w),
                  Expanded(child: Text(line, style: text.bodyLarge)),
                ]),
              ),
            SizedBox(height: 16.h),
            FilledButton(
              onPressed: busy ? null : () => context.read<DeleteAccountBloc>().add(const DeleteAccountConfirmed()),
              style: FilledButton.styleFrom(
                backgroundColor: error,
                foregroundColor: Theme.of(context).colorScheme.onError,
                minimumSize: Size.fromHeight(buttonHeight(52)),
              ),
              child: state.status == Status.loading
                  ? SizedBox.square(dimension: 20.r, child: const CircularProgressIndicator(strokeWidth: 2))
                  : Text(state.status == Status.failure ? 'Thử lại' : 'Xóa vĩnh viễn'),
            ),
            if (state.failure != null) FormError(failureHint(state.failure!)),
            SizedBox(height: 12.h),
            OutlinedButton(
              onPressed: busy ? null : () => context.pop(),
              style: OutlinedButton.styleFrom(minimumSize: Size.fromHeight(buttonHeight(52))),
              child: const Text('Giữ tài khoản'),
            ),
          ]),
        );
      },
    );
  }
}
