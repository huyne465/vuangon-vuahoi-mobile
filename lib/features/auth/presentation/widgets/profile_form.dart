import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/abstracts/base_state.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/status_message.dart';
import '../../domain/entities/me.dart';
import '../auth_labels.dart';
import '../bloc/auth_bloc.dart';
import '../bloc/auth_event.dart';
import '../bloc/profile_bloc.dart';
import '../../../../core/widgets/form_error.dart';

/// Name and phone number. Once the API saved them, tells [AuthBloc] and calls [onSaved].
class ProfileForm extends StatefulWidget {
  const ProfileForm({super.key, this.initial, this.onSaved});
  final Profile? initial;
  final VoidCallback? onSaved;

  @override
  State<ProfileForm> createState() => _ProfileFormState();
}

class _ProfileFormState extends State<ProfileForm> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.initial?.fullName);
  late final _phone = TextEditingController(text: switch (widget.initial) { final p? => vnPhone(p.phone), _ => '' });

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_form.currentState!.validate()) return;
    context.read<ProfileBloc>().add(ProfileSubmitted(Profile(fullName: _name.text, phone: _phone.text)));
  }

  @override
  Widget build(BuildContext context) => BlocConsumer<ProfileBloc, ProfileState>(
        listenWhen: (before, now) => before.status != now.status && now.status == Status.success,
        listener: (context, state) {
          context.read<AuthBloc>().add(AuthProfileChanged(state.saved!));
          widget.onSaved?.call();
        },
        builder: (context, state) {
          final busy = state.status == Status.loading;
          return Form(
            key: _form,
            child: AutofillGroup(
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                TextFormField(
                  controller: _name,
                  enabled: !busy,
                  decoration: const InputDecoration(labelText: 'Họ và tên'),
                  textCapitalization: TextCapitalization.words,
                  autofillHints: const [AutofillHints.name],
                  textInputAction: TextInputAction.next,
                  validator: nameError,
                ),
                SizedBox(height: 16.h),
                TextFormField(
                  controller: _phone,
                  enabled: !busy,
                  decoration: const InputDecoration(labelText: 'Số điện thoại', hintText: '0912 345 678'),
                  keyboardType: TextInputType.phone,
                  autofillHints: const [AutofillHints.telephoneNumber],
                  textInputAction: TextInputAction.done,
                  validator: phoneError,
                  onFieldSubmitted: (_) => _submit(),
                ),
                SizedBox(height: 24.h),
                SubmitButton(label: 'Lưu', busy: busy, onPressed: _submit),
                if (state.failure != null) FormError('Chưa lưu được. ${failureHint(state.failure!)}'),
              ]),
            ),
          );
        },
      );
}
