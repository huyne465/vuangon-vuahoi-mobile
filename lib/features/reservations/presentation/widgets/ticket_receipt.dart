import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/constants/themes/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/key_value_row.dart';
import '../../../../core/widgets/note_box.dart';
import '../../domain/entities/reservation.dart';

/// Receipt: unit price, quantity, a dashed rule, and either what was paid online ([paid]) or what to pay at
/// the counter (nothing is paid up front).
class TicketReceipt extends StatelessWidget {
  const TicketReceipt({super.key, required this.ticket, this.paid = false});
  final Reservation ticket;
  final bool paid;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final r = ticket;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      KeyValueRow(label: 'Đơn giá ưu đãi', value: Text(formatVnd(r.unitPrice), style: text.bodyMedium)),
      KeyValueRow(label: 'Số lượng giữ', value: Text('${r.quantity} phần', style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w700))),
      Padding(
        padding: EdgeInsets.symmetric(vertical: 8.h),
        child: CustomPaint(painter: _DashPainter(), size: const Size.fromHeight(1)),
      ),
      KeyValueRow(
        label: paid ? 'Đã thanh toán qua VNPAY' : (r.isCash ? 'Trả tại quầy' : 'Thanh toán tại cửa hàng'),
        value: Text(formatVnd(r.totalPrice), style: text.titleLarge?.copyWith(color: AppColors.primaryStrong, fontWeight: FontWeight.w800)),
      ),
      if (!paid) ...[
        Text('Trả ${formatVnd(r.totalPrice)} tại quán khi nhận túi', style: text.bodySmall?.copyWith(color: AppColors.muted)),
        SizedBox(height: 12.h),
        const NoteBox('Bạn không cần thanh toán trước · Thanh toán trực tiếp tại quán khi nhận túi', warning: true),
      ],
    ]);
  }
}

class _DashPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = AppColors.line..strokeWidth = 1.5;
    for (var x = 0.0; x < size.width; x += 10) {
      canvas.drawLine(Offset(x, 0), Offset(x + 5, 0), p);
    }
  }

  @override
  bool shouldRepaint(_DashPainter old) => false;
}
