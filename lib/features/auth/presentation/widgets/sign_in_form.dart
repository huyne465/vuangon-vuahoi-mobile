import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/abstracts/base_state.dart';
import '../../../../core/constants/themes/app_theme.dart';
import '../auth_labels.dart';
import '../bloc/sign_in_bloc.dart';
import '../bloc/sign_in_event.dart';
import '../bloc/sign_in_state.dart';
import 'app_links.dart';
import '../../../../core/widgets/form_error.dart';

/// Email → code, or email + password for store staff and the App Store reviewer.
class SignInForm extends StatefulWidget {
  const SignInForm({super.key});

  @override
  State<SignInForm> createState() => _SignInFormState();
}

class _SignInFormState extends State<SignInForm> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _code = TextEditingController();
  final _password = TextEditingController();
  var _usePassword = false;
  var _showPassword = false;

  @override
  void dispose() {
    _email.dispose();
    _code.dispose();
    _password.dispose();
    super.dispose();
  }

  void _submit(SignInState state) {
    if (!_form.currentState!.validate()) return;
    final bloc = context.read<SignInBloc>();
    if (state.codeSentTo != null) {
      bloc.add(SignInCodeSubmitted(_code.text));
    } else if (_usePassword) {
      bloc.add(SignInPasswordSubmitted(_email.text, _password.text));
    } else {
      bloc.add(SignInCodeRequested(_email.text));
    }
  }

  void _restart({bool togglePassword = false}) {
    _code.clear();
    _password.clear();
    setState(() => _usePassword = togglePassword ? !_usePassword : _usePassword);
    context.read<SignInBloc>().add(const SignInReset());
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return BlocBuilder<SignInBloc, SignInState>(builder: (context, state) {
      final busy = state.status == Status.loading;
      final sentTo = state.codeSentTo;
      final (title, help) = switch ((sentTo, _usePassword)) {
        (final String to, _) => ('Nhập mã đăng nhập', 'Mã đã gửi tới $to. Thư có thể đến sau một phút, nhớ xem cả mục Spam.'),
        (null, true) => ('Đăng nhập bằng mật khẩu', 'Dành cho tài khoản quán và tài khoản được cấp mật khẩu.'),
        (null, false) => ('Đăng nhập để giữ túi', 'Nhập email để nhận mã đăng nhập. Không cần mật khẩu.'),
      };

      return Form(
        key: _form,
        child: AutofillGroup(
          child: ListView(padding: EdgeInsets.fromLTRB(16.w, 24.h, 16.w, 32.h), children: [
            Text(title, style: text.headlineSmall),
            SizedBox(height: 8.h),
            Text(help, style: text.bodyMedium?.copyWith(color: AppColors.muted)),
            SizedBox(height: 24.h),
            if (sentTo == null) ...[
              TextFormField(
                controller: _email,
                enabled: !busy,
                decoration: const InputDecoration(labelText: 'Email'),
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
                autocorrect: false,
                textInputAction: _usePassword ? TextInputAction.next : TextInputAction.done,
                validator: emailError,
                onFieldSubmitted: _usePassword ? null : (_) => _submit(state),
              ),
              if (_usePassword) ...[
                SizedBox(height: 16.h),
                TextFormField(
                  controller: _password,
                  enabled: !busy,
                  decoration: InputDecoration(
                    labelText: 'Mật khẩu',
                    suffixIcon: IconButton(
                      tooltip: _showPassword ? 'Ẩn mật khẩu' : 'Hiện mật khẩu',
                      icon: Icon(_showPassword ? Icons.visibility_off : Icons.visibility),
                      onPressed: () => setState(() => _showPassword = !_showPassword),
                    ),
                  ),
                  obscureText: !_showPassword,
                  autofillHints: const [AutofillHints.password],
                  textInputAction: TextInputAction.done,
                  validator: passwordError,
                  onFieldSubmitted: (_) => busy ? null : _submit(state),
                ),
              ],
            ] else
              TextFormField(
                controller: _code,
                enabled: !busy,
                autofocus: true,
                decoration: const InputDecoration(labelText: 'Mã trong email', counterText: ''),
                keyboardType: TextInputType.number,
                autofillHints: const [AutofillHints.oneTimeCode],
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                maxLength: 10,
                validator: codeError,
                onFieldSubmitted: (_) => _submit(state),
              ),
            SizedBox(height: 24.h),
            SubmitButton(
              label: sentTo != null || _usePassword ? 'Đăng nhập' : 'Gửi mã',
              busy: busy,
              onPressed: () => _submit(state),
            ),
            if (state.failure != null) FormError(signInError(state.failure!)),
            SizedBox(height: 12.h),
            if (sentTo != null)
              Wrap(alignment: WrapAlignment.center, spacing: 8.w, children: [
                TextButton(onPressed: busy ? null : _restart, child: const Text('Đổi email')),
                TextButton(
                  onPressed: busy ? null : () => context.read<SignInBloc>().add(SignInCodeRequested(sentTo)),
                  child: const Text('Gửi lại mã'),
                ),
              ])
            else
              Center(
                child: TextButton(
                  onPressed: busy ? null : () => _restart(togglePassword: true),
                  child: Text(_usePassword ? 'Đăng nhập bằng mã qua email' : 'Đăng nhập bằng mật khẩu'),
                ),
              ),
            const AppLinks(),
          ]),
        ),
      );
    });
  }
}
