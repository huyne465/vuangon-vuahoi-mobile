import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/abstracts/base_state.dart';
import '../../../../core/constants/routes/app_routes.dart';
import '../../../../core/constants/themes/app_theme.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/loading_skeleton.dart';
import '../../../../core/widgets/status_message.dart';
import '../../../../core/widgets/tag.dart';
import '../../../apply/domain/entities/store_application.dart';
import '../../../apply/presentation/bloc/application_bloc.dart';
import '../../domain/entities/me.dart';
import '../bloc/auth_bloc.dart';
import '../bloc/auth_event.dart';
import '../bloc/auth_state.dart';
import '../bloc/profile_bloc.dart';
import '../bloc/sign_in_bloc.dart';
import '../widgets/app_links.dart';
import '../widgets/profile_form.dart';
import '../widgets/sign_in_form.dart';
import '../../../../core/utils/responsive.dart';

/// "Tài khoản" tab: sign in, then name and phone, then the account.
class AccountScreen extends StatelessWidget {
  const AccountScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Tài khoản')),
        body: BlocBuilder<AuthBloc, AuthState>(builder: (context, auth) {
          final me = auth.me;
          // The form blocs live as long as their form: signing out starts the next sign-in fresh.
          if (auth.session == AuthSession.signedOut) {
            return BlocProvider(create: (_) => sl<SignInBloc>(), child: const SignInForm());
          }
          if (auth.session == AuthSession.unknown || (me == null && auth.status != Status.failure)) {
            return const LoadingSkeleton(
              child: _Account(
                me: Me(id: 'placeholder', email: 'ten@example.com', isAdmin: false, profile: null),
                profile: Profile(fullName: 'Nguyễn Văn An', phone: '+84912345678'),
              ),
            );
          }
          if (me == null) return _LoadFailed(hint: failureHint(auth.failure!));
          if (me.profile == null) {
            return BlocProvider(create: (_) => sl<ProfileBloc>(), child: const _FirstProfile());
          }
          return _Account(me: me, profile: me.profile!);
        }),
      );
}

class _SignOutButton extends StatelessWidget {
  const _SignOutButton();

  @override
  Widget build(BuildContext context) => Center(
        child: TextButton.icon(
          onPressed: () => context.read<AuthBloc>().add(const AuthSignOutRequested()),
          icon: const Icon(Icons.logout),
          label: const Text('Đăng xuất'),
        ),
      );
}

class _SettingsEntry extends StatelessWidget {
  const _SettingsEntry();

  @override
  Widget build(BuildContext context) => ListTile(
        contentPadding: EdgeInsets.zero,
        leading: const Icon(Icons.settings_outlined),
        title: const Text('Cài đặt'),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => context.push(AppRoutes.settings),
      );
}

/// "Đăng ký bán hàng" for accounts without a store; shows where their latest application stands.
class _ApplyEntry extends StatelessWidget {
  const _ApplyEntry();

  @override
  Widget build(BuildContext context) {
    final show = context.select((AuthBloc b) => b.state.me?.stores.isEmpty ?? false);
    if (!show) return const SizedBox.shrink();
    return BlocProvider(
      create: (_) => sl<ApplicationBloc>()..add(const ApplicationRequested()),
      child: BlocBuilder<ApplicationBloc, ApplicationState>(builder: (context, state) {
        final application = state.application;
        final tag = switch (application?.status) {
          'pending' => const Tag('Chờ duyệt'),
          'rejected' => const Tag('Bị từ chối', tone: TagTone.ink),
          'approved' => const Tag('Đã duyệt', tone: TagTone.success),
          _ => null,
        };
        return ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.storefront_outlined),
          title: const Text('Đăng ký bán hàng'),
          subtitle: tag == null ? null : Align(alignment: Alignment.centerLeft, child: Padding(padding: EdgeInsets.only(top: 4.h), child: tag)),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => _open(context, application),
        );
      }),
    );
  }

  Future<void> _open(BuildContext context, StoreApplication? application) async {
    final bloc = context.read<ApplicationBloc>();
    final router = GoRouter.of(context);
    if (application == null) {
      if (await router.push<bool>(AppRoutes.apply) == true) await router.push(AppRoutes.applyStatus);
    } else {
      await router.push(AppRoutes.applyStatus);
    }
    if (!bloc.isClosed) bloc.add(const ApplicationRequested());
  }
}

class _LoadFailed extends StatelessWidget {
  const _LoadFailed({required this.hint});
  final String hint;

  @override
  Widget build(BuildContext context) => ListView(padding: EdgeInsets.fromLTRB(16.w, 0, 16.w, MediaQuery.paddingOf(context).bottom), children: [
        StatusMessage(
          icon: Icons.cloud_off_outlined,
          title: 'Chưa tải được tài khoản',
          body: hint,
          action: FilledButton.tonal(
            onPressed: () => context.read<AuthBloc>().add(const AuthMeRequested()),
            child: const Text('Thử lại'),
          ),
        ),
        SizedBox(height: 24.h),
        const _SignOutButton(),
        const AppLinks(),
      ]);
}

class _FirstProfile extends StatelessWidget {
  const _FirstProfile();

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return ListView(padding: EdgeInsets.fromLTRB(16.w, 24.h, 16.w, 32.h + MediaQuery.paddingOf(context).bottom), children: [
      Text('Thông tin nhận túi', style: text.headlineSmall),
      SizedBox(height: 8.h),
      Text(
        'Quán sẽ thấy tên và số điện thoại này khi bạn đến lấy túi.',
        style: text.bodyMedium?.copyWith(color: AppColors.muted),
      ),
      SizedBox(height: 24.h),
      const ProfileForm(),
      SizedBox(height: 24.h),
      const _SettingsEntry(),
      const _SignOutButton(),
      const AppLinks(),
    ]);
  }
}

class _Account extends StatelessWidget {
  const _Account({required this.me, required this.profile});
  final Me me;
  final Profile profile;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return ListView(padding: EdgeInsets.fromLTRB(16.w, 24.h, 16.w, 32.h + MediaQuery.paddingOf(context).bottom), children: [
      Text(profile.fullName, style: text.headlineSmall),
      if (me.email != null) ...[
        SizedBox(height: 4.h),
        Text(me.email!, style: text.bodyMedium?.copyWith(color: AppColors.muted)),
      ],
      SizedBox(height: 24.h),
      ListTile(
        contentPadding: EdgeInsets.zero,
        leading: const Icon(Icons.phone_outlined),
        title: Text(vnPhone(profile.phone)),
        subtitle: const Text('Quán gọi số này khi bạn đến lấy túi'),
      ),
      SizedBox(height: 8.h),
      OutlinedButton.icon(
        onPressed: () => context.push(AppRoutes.editProfile),
        style: OutlinedButton.styleFrom(minimumSize: Size.fromHeight(buttonHeight(48))),
        icon: const Icon(Icons.edit_outlined),
        label: const Text('Sửa thông tin'),
      ),
      SizedBox(height: 24.h),
      const _ApplyEntry(),
      const _SettingsEntry(),
      SizedBox(height: 8.h),
      const _SignOutButton(),
      const AppLinks(),
    ]);
  }
}
