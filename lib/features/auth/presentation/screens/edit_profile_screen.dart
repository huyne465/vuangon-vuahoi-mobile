import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../domain/entities/me.dart';
import '../bloc/auth_bloc.dart';
import '../widgets/profile_form.dart';

class EditProfileScreen extends StatelessWidget {
  const EditProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final profile = context.select<AuthBloc, Profile?>((bloc) => bloc.state.me?.profile);
    return Scaffold(
      appBar: AppBar(title: const Text('Sửa thông tin')),
      body: ListView(padding: EdgeInsets.fromLTRB(16.w, 24.h, 16.w, 32.h), children: [
        ProfileForm(initial: profile, onSaved: () {
          final messenger = ScaffoldMessenger.of(context);
          context.pop();
          messenger
            ..hideCurrentSnackBar()
            ..showSnackBar(const SnackBar(content: Text('Đã lưu thông tin.')));
        }),
      ]),
    );
  }
}
