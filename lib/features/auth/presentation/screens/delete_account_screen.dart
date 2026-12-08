import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/abstracts/base_state.dart';
import '../../../../core/constants/routes/app_routes.dart';
import '../../../../core/constants/themes/app_theme.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../core/widgets/form_error.dart';
import '../auth_labels.dart';
import '../bloc/auth_bloc.dart';
import '../bloc/delete_account_bloc.dart';

/// Says plainly what deleting the account does, emails a confirmation code, then deletes.
class DeleteAccountScreen extends StatefulWidget {
  const DeleteAccountScreen({super.key});

  static const resendAfter = Duration(seconds: 60);

  static const _effects = [
    'Vé chưa nhận sẽ bị hủy, túi được mở bán lại.',
    'Tên, số điện thoại và email của bạn bị xóa.',
    'Không thể hoàn tác.',
  ];

  @override
  State<DeleteAccountScreen> createState() => _DeleteAccountScreenState();
}

class _DeleteAccountScreenState extends State<DeleteAccountScreen> {
  final _form = GlobalKey<FormState>();
  final _code = TextEditingController();
  Timer? _timer;
  var _canResend = false; // ephemeral

  @override
  void dispose() {
    _timer?.cancel();
    _code.dispose();
    super.dispose();
  }

  void _codeSent() {
    _timer?.cancel();
    _code.clear();
    setState(() => _canResend = false);
    _timer = Timer(DeleteAccountScreen.resendAfter, () => setState(() => _canResend = true));
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final email = context.select((AuthBloc bloc) => bloc.state.me?.email);
    return BlocConsumer<DeleteAccountBloc, DeleteAccountState>(
      listenWhen: (prev, state) =>
          state.status == Status.success ||
          (prev.status == Status.loading && state.status == Status.initial && state.codeSentTo != null),
      listener: (context, state) {
        if (state.status != Status.success) return _codeSent();
        // The session is gone: leave Settings and show Khám phá.
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Đã xóa tài khoản')));
        context.go(AppRoutes.discover);
      },
      builder: (context, state) {
        final busy = state.status == Status.loading || state.status == Status.success;
        final sentTo = state.codeSentTo;
        final bloc = context.read<DeleteAccountBloc>();
        void send() => bloc.add(DeleteCodeRequested(email!));
        void submit() {
          if (_form.currentState!.validate()) bloc.add(DeleteCodeSubmitted(email!, _code.text));
        }

        final retryDelete = state.verified && state.status == Status.failure;
        return Scaffold(
          appBar: AppBar(title: const Text('Xóa tài khoản')),
          body: Form(
            key: _form,
            child: ListView(padding: EdgeInsets.fromLTRB(16.w, 24.h, 16.w, 32.h), children: [
              Text('Xóa tài khoản vĩnh viễn?', style: text.headlineSmall),
              SizedBox(height: 12.h),
              Text('Nếu bạn xóa:', style: text.bodyMedium?.copyWith(color: AppColors.muted)),
              SizedBox(height: 8.h),
              for (final line in DeleteAccountScreen._effects)
                Padding(
                  padding: EdgeInsets.only(bottom: 8.h),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Padding(padding: EdgeInsets.only(top: 2.h), child: Icon(Icons.circle, size: 6.r, color: AppColors.muted)),
                    SizedBox(width: 12.w),
                    Expanded(child: Text(line, style: text.bodyLarge)),
                  ]),
                ),
              SizedBox(height: 16.h),
              if (sentTo == null) ...[
                Text(
                  email == null
                      ? 'Tài khoản này không có email để nhận mã xác nhận.'
                      : 'Để chắc chắn là bạn, chúng tôi gửi mã xác nhận tới $email.',
                  style: text.bodyMedium?.copyWith(color: AppColors.muted),
                ),
                SizedBox(height: 16.h),
                _DangerButton(
                  label: 'Gửi mã xác nhận',
                  busy: state.status == Status.loading,
                  onPressed: busy || email == null ? null : send,
                ),
              ] else ...[
                Text(
                  'Mã đã gửi tới $sentTo. Thư có thể đến sau một phút, nhớ xem cả mục Spam.',
                  style: text.bodyMedium?.copyWith(color: AppColors.muted),
                ),
                SizedBox(height: 16.h),
                TextFormField(
                  controller: _code,
                  enabled: !busy && !retryDelete,
                  decoration: const InputDecoration(labelText: 'Mã trong email', counterText: ''),
                  keyboardType: TextInputType.number,
                  autofillHints: const [AutofillHints.oneTimeCode],
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  maxLength: 10,
                  validator: retryDelete ? null : codeError,
                  onFieldSubmitted: (_) => busy ? null : submit(),
                ),
                SizedBox(height: 16.h),
                _DangerButton(
                  label: retryDelete ? 'Thử lại' : 'Xóa vĩnh viễn',
                  busy: state.status == Status.loading,
                  onPressed: busy ? null : submit,
                ),
              ],
              if (state.failure != null) FormError(deleteError(state.failure!)),
              if (sentTo != null && !retryDelete) ...[
                SizedBox(height: 8.h),
                Center(
                  child: TextButton(
                    onPressed: busy || !_canResend || email == null ? null : send,
                    child: Text(_canResend ? 'Gửi lại mã' : 'Gửi lại mã (sau 60 giây)'),
                  ),
                ),
              ],
              SizedBox(height: 12.h),
              OutlinedButton(
                onPressed: busy ? null : () => context.pop(),
                style: OutlinedButton.styleFrom(
                  minimumSize: Size.fromHeight(buttonHeight(52)),
                  foregroundColor: scheme.onSurface,
                ),
                child: const Text('Giữ tài khoản'),
              ),
            ]),
          ),
        );
      },
    );
  }
}

class _DangerButton extends StatelessWidget {
  const _DangerButton({required this.label, required this.busy, required this.onPressed});
  final String label;
  final bool busy;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: scheme.error,
        foregroundColor: scheme.onError,
        minimumSize: Size.fromHeight(buttonHeight(52)),
      ),
      child: busy
          ? SizedBox.square(dimension: 20.r, child: const CircularProgressIndicator(strokeWidth: 2))
          : Text(label),
    );
  }
}
