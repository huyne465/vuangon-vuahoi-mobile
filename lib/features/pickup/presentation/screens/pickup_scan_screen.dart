import 'package:flutter/material.dart';
import '../../../../core/utils/responsive.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/themes/app_theme.dart';
import '../bloc/pickup_bloc.dart';
import '../pickup_labels.dart';
import '../widgets/camera_scanner.dart';
import '../widgets/pickup_sheet.dart';

/// Scan a buyer's QR (or type the 8-character code), check it, hand the bags over.
class PickupScanScreen extends StatefulWidget {
  const PickupScanScreen({super.key, this.scannerBuilder = cameraScannerBuilder});

  /// Swapped for a plain widget in tests; the camera never runs there.
  final ScannerBuilder scannerBuilder;

  @override
  State<PickupScanScreen> createState() => _PickupScanScreenState();
}

class _PickupScanScreenState extends State<PickupScanScreen> {
  final _field = TextEditingController();
  bool _sheetOpen = false; // ephemeral: the camera pauses while the result sheet is up

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  void _submitTyped() {
    if (!isBackupCode(_field.text)) return;
    FocusScope.of(context).unfocus();
    context.read<PickupBloc>().add(PickupCodeSubmitted(normalizeCode(_field.text)));
  }

  Future<void> _openSheet() async {
    final bloc = context.read<PickupBloc>();
    setState(() => _sheetOpen = true);
    _field.clear();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => BlocProvider.value(value: bloc, child: const PickupSheet()),
    );
    bloc.add(const PickupReset());
    if (mounted) setState(() => _sheetOpen = false);
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return BlocListener<PickupBloc, PickupBlocState>(
      listenWhen: (prev, next) =>
          (prev.phase == PickupPhase.verifying && next.phase == PickupPhase.review) ||
          (next.failure != null && prev.failure != next.failure),
      listener: (context, state) {
        if (state.phase == PickupPhase.review) {
          _openSheet();
        } else {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(content: Text(verifyError(state.failure!))));
        }
      },
      child: Scaffold(
        appBar: AppBar(title: const Text('Quét vé')),
        body: ListView(padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 24.h), children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(16.r),
            child: SizedBox(
              height: 280.h,
              child: widget.scannerBuilder(
                context,
                active: !_sheetOpen,
                onCode: (code) => context.read<PickupBloc>().add(PickupCodeSubmitted(code)),
              ),
            ),
          ),
          BlocBuilder<PickupBloc, PickupBlocState>(
            buildWhen: (a, b) => (a.phase == PickupPhase.verifying) != (b.phase == PickupPhase.verifying),
            builder: (_, s) => Padding(
              padding: EdgeInsets.symmetric(vertical: 8.h),
              child: s.phase == PickupPhase.verifying ? const LinearProgressIndicator() : const SizedBox(height: 4),
            ),
          ),
          Text('Không quét được? Nhập mã 8 ký tự trên vé.', style: text.bodyMedium?.copyWith(color: AppColors.muted)),
          SizedBox(height: 8.h),
          TextField(
            controller: _field,
            textCapitalization: TextCapitalization.characters,
            autocorrect: false,
            enableSuggestions: false,
            textInputAction: TextInputAction.done,
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9 ]')),
              LengthLimitingTextInputFormatter(9),
            ],
            onChanged: (_) => setState(() {}),
            onSubmitted: (_) => _submitTyped(),
            style: text.titleLarge?.copyWith(letterSpacing: 3),
            decoration: const InputDecoration(labelText: 'Mã vé', hintText: '7K3M 9QXP'),
          ),
          SizedBox(height: 12.h),
          FilledButton(
            onPressed: isBackupCode(_field.text) ? _submitTyped : null,
            style: FilledButton.styleFrom(minimumSize: Size.fromHeight(buttonHeight())),
            child: const Text('Kiểm tra mã'),
          ),
        ]),
      ),
    );
  }
}
