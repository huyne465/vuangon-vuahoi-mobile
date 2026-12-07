import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'catalog.dart';
import 'core/constants/routes/app_router.dart';
import 'core/constants/themes/app_theme.dart';
import 'core/di/injection.dart';

class VnvhApp extends StatefulWidget {
  const VnvhApp({super.key, this.showStoreTab = false, this.catalog});

  /// True when the signed-in account belongs to a store (wired to `GET /me` in T09).
  final bool showStoreTab;

  /// Injected in tests; the real app uses the shared Dio from DI.
  final CatalogApi? catalog;

  @override
  State<VnvhApp> createState() => _VnvhAppState();
}

class _VnvhAppState extends State<VnvhApp> {
  late final GoRouter _router = buildRouter(
    showStoreTab: widget.showStoreTab,
    catalog: widget.catalog ?? CatalogApi(sl()),
  );

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp.router(
        title: 'Vừa Ngon Vừa Hời',
        theme: buildTheme(),
        routerConfig: _router,
        debugShowCheckedModeBanner: false,
      );
}
