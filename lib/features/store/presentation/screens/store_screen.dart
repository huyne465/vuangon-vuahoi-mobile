import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/abstracts/base_state.dart';
import '../../../../core/constants/routes/app_routes.dart';
import '../../../../core/constants/themes/app_theme.dart';
import '../../../../core/widgets/info_row.dart';
import '../../../../core/widgets/status_message.dart';
import '../../../auth/domain/entities/me.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_event.dart';
import '../../../auth/presentation/bloc/auth_state.dart';
import '../../domain/entities/store_info.dart';
import '../bloc/store_bloc.dart';

String roleLabel(StoreRole role) => role == StoreRole.owner ? 'Chủ quán' : 'Nhân viên';

/// "Quán của tôi" tab: the store card, with a picker when the account has several stores.
class StoreScreen extends StatefulWidget {
  const StoreScreen({super.key});

  @override
  State<StoreScreen> createState() => _StoreScreenState();
}

class _StoreScreenState extends State<StoreScreen> {
  String? _selectedId; // ephemeral: which store the picker points at

  List<StoreMembership> get _stores => context.read<AuthBloc>().state.me?.stores ?? const [];

  @override
  void initState() {
    super.initState();
    final stores = _stores;
    if (stores.isNotEmpty) _select(stores.first.id);
  }

  void _select(String id) {
    _selectedId = id;
    context.read<StoreBloc>().add(StoreRequested(id));
  }

  @override
  Widget build(BuildContext context) {
    final stores = context.select((AuthBloc bloc) => bloc.state.me?.stores ?? const <StoreMembership>[]);
    return BlocListener<AuthBloc, AuthState>(
      // A new sign-in or a reloaded account: keep the picked store if it is still there, else the first.
      listenWhen: (prev, next) => prev.me?.id != next.me?.id || prev.me?.stores != next.me?.stores,
      listener: (context, auth) {
        final stores = auth.me?.stores ?? const <StoreMembership>[];
        if (stores.isEmpty) return;
        _select(stores.any((s) => s.id == _selectedId) ? _selectedId! : stores.first.id);
      },
      child: Scaffold(
      appBar: AppBar(title: const Text('Quán của tôi')),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: [
        if (stores.length > 1)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Wrap(spacing: 8, runSpacing: 8, children: [
              for (final s in stores)
                ChoiceChip(
                  label: Text(s.name),
                  selected: s.id == _selectedId,
                  onSelected: (_) => setState(() => _select(s.id)),
                ),
            ]),
          ),
        BlocBuilder<StoreBloc, StoreState>(builder: (context, state) {
          if (state.store case final store?) {
            return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              _StoreCard(store: store),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () => context.push(AppRoutes.scan(store.id)),
                icon: const Icon(Icons.qr_code_scanner),
                label: const Text('Quét vé'),
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
              ),
            ]);
          }
          if (state.status == Status.failure) {
            return state.lostAccess
                ? StatusMessage(
                    icon: Icons.lock_outline,
                    title: 'Bạn không còn quyền với quán này',
                    body: 'Nhờ chủ quán thêm lại tài khoản của bạn, rồi tải lại.',
                    action: FilledButton.tonal(
                      onPressed: () => context.read<AuthBloc>().add(const AuthMeRequested()),
                      child: const Text('Tải lại tài khoản'),
                    ),
                  )
                : StatusMessage(
                    icon: Icons.wifi_off_rounded,
                    title: 'Chưa tải được thông tin quán',
                    body: failureHint(state.failure!),
                    action: FilledButton.tonal(
                      onPressed: _selectedId == null ? null : () => context.read<StoreBloc>().add(StoreRequested(_selectedId!)),
                      child: const Text('Thử lại'),
                    ),
                  );
          }
          return const Padding(padding: EdgeInsets.only(top: 72), child: Center(child: CircularProgressIndicator()));
        }),
      ]),
    ));
  }
}

class _StoreCard extends StatelessWidget {
  const _StoreCard({required this.store});
  final StoreInfo store;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return DecoratedBox(
      decoration: BoxDecoration(color: AppColors.soft, borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(store.name, style: text.titleLarge),
          const SizedBox(height: 12),
          InfoRow(icon: Icons.place_outlined, title: store.fullAddress),
          InfoRow(icon: Icons.badge_outlined, title: roleLabel(store.role)),
        ]),
      ),
    );
  }
}
