import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/routes/app_routes.dart';
import '../../../../core/constants/themes/app_theme.dart';

/// "Cài đặt": for now just the way to delete the account.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Cài đặt')),
        body: ListView(padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h), children: [
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.delete_outline, color: Theme.of(context).colorScheme.error),
            title: Text('Xóa tài khoản', style: TextStyle(color: Theme.of(context).colorScheme.error)),
            subtitle: const Text('Xóa vĩnh viễn tên, số điện thoại và email', style: TextStyle(color: AppColors.muted)),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push(AppRoutes.deleteAccount),
          ),
        ]),
      );
}
