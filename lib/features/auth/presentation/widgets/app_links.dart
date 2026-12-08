import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../../../core/constants/config/env.dart';
import '../../../../core/constants/themes/app_theme.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/location/device_location.dart';

/// Policy and support links (store review requires them) and the app version. Shown signed in or out.
class AppLinks extends StatelessWidget {
  const AppLinks({super.key});

  static final _links = [
    ('Chính sách quyền riêng tư', privacyUrl),
    ('Điều khoản sử dụng', termsUrl),
    ('Hỗ trợ', supportUrl),
    ('Hướng dẫn xóa tài khoản', accountDeletionUrl),
  ];

  @override
  Widget build(BuildContext context) => Column(children: [
        SizedBox(height: 24.h),
        for (final (label, url) in _links)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(label),
            trailing: Icon(Icons.open_in_new, size: 18.r),
            onTap: () => sl<ExternalLauncher>().open(Uri.parse(url)),
          ),
        SizedBox(height: 8.h),
        FutureBuilder<PackageInfo>(
          future: PackageInfo.fromPlatform(),
          builder: (context, snapshot) {
            final info = snapshot.data;
            return Text(
              info == null ? '' : 'Phiên bản ${info.version} (${info.buildNumber})',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.muted),
            );
          },
        ),
      ]);
}
