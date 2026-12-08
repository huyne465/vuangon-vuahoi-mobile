import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/abstracts/base_state.dart';
import '../../../../core/widgets/form_error.dart';
import '../../domain/entities/store_orders.dart';
import '../bloc/orders_bloc.dart';
import '../orders_labels.dart';

/// Reason and optional note, then the cancel. Pops `true` once the server accepted it.
class CancelOrderDialog extends StatefulWidget {
  const CancelOrderDialog({super.key, required this.order});
  final StoreOrder order;

  @override
  State<CancelOrderDialog> createState() => _CancelOrderDialogState();
}

class _CancelOrderDialogState extends State<CancelOrderDialog> {
  CancelReason _reason = CancelReason.soldOut; // ephemeral
  final _note = TextEditingController();
  var _sent = false; // show the bloc's cancel result only for this dialog's attempt

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  void _submit() {
    setState(() => _sent = true);
    final note = _note.text.trim();
    context.read<OrdersBloc>().add(
      OrderCancelRequested(
        widget.order.id,
        _reason,
        note.isEmpty ? null : note,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final error = Theme.of(context).colorScheme.error;
    return BlocConsumer<OrdersBloc, OrdersState>(
      listenWhen: (_, s) => _sent && s.cancelStatus == Status.success,
      listener: (context, _) => Navigator.of(context).pop(true),
      builder: (context, state) {
        final busy = _sent && state.cancelStatus == Status.loading;
        return AlertDialog(
          title: const Text('Hủy đơn này?'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                RadioGroup<CancelReason>(
                  groupValue: _reason,
                  onChanged: (r) => setState(() => _reason = r ?? _reason),
                  child: Column(
                    children: [
                      for (final r in CancelReason.values)
                        RadioListTile<CancelReason>(
                          contentPadding: EdgeInsets.zero,
                          value: r,
                          enabled: !busy,
                          title: Text(r.label),
                        ),
                    ],
                  ),
                ),
                TextField(
                  controller: _note,
                  enabled: !busy,
                  maxLength: 500,
                  maxLines: 3,
                  minLines: 1,
                  decoration: const InputDecoration(labelText: 'Ghi chú (không bắt buộc)'),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Khách sẽ được hoàn tiền nếu đã thanh toán và nhận email thông báo.',
                ),
                if (_sent && state.cancelFailure != null)
                  FormError(cancelError(state.cancelFailure!)),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: busy ? null : () => Navigator.of(context).pop(false),
              child: const Text('Giữ đơn'),
            ),
            FilledButton(
              onPressed: busy ? null : _submit,
              style: FilledButton.styleFrom(
                backgroundColor: error,
                foregroundColor: Theme.of(context).colorScheme.onError,
              ),
              child: busy
                  ? const SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Hủy đơn'),
            ),
          ],
        );
      },
    );
  }
}
