import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/constants/themes/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/splash_overlay.dart' show splashLogo;
import '../../../catalog/presentation/widgets/directions_button.dart';
import '../../domain/entities/reservation.dart';

/// Where to go: store, "Bạn" → dotted path → pin (decorative, not a map), pickup window, and "Chỉ đường".
class RouteCard extends StatelessWidget {
  const RouteCard({super.key, required this.ticket, this.directions = true});
  final Reservation ticket;

  /// Offer "Chỉ đường" (before pickup only).
  final bool directions;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final r = ticket;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: AppColors.line),
      ),
      child: Padding(
        padding: EdgeInsets.all(16.r),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            ExcludeSemantics(child: Image.asset(splashLogo, width: 40.r, height: 40.r)),
            SizedBox(width: 10.w),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(r.store.name, style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                Text(r.store.fullAddress, style: text.bodyMedium?.copyWith(color: AppColors.muted)),
              ]),
            ),
          ]),
          Divider(height: 24.h),
          ExcludeSemantics(
            child: SizedBox(
              height: 64.h,
              child: Stack(children: [
                Positioned.fill(child: CustomPaint(painter: _PathPainter())),
                Positioned(left: 0, top: 0, child: Text('Bạn', style: text.labelLarge?.copyWith(fontWeight: FontWeight.w700))),
                Positioned(right: 0, bottom: 0, child: Icon(Icons.location_on, size: 32.r, color: AppColors.primary)),
              ]),
            ),
          ),
          SizedBox(height: 8.h),
          Text.rich(TextSpan(children: [
            TextSpan(text: 'Quầy nhận túi', style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
            TextSpan(text: ' · Nhận lúc ${vnHm(r.pickupStart)} – ${vnHm(r.pickupEnd)}', style: text.bodyMedium?.copyWith(color: AppColors.muted)),
          ])),
          if (directions && r.store.point != null) ...[
            SizedBox(height: 12.h),
            Align(alignment: Alignment.centerLeft, child: DirectionsButton(store: r.store)),
          ],
        ]),
      ),
    );
  }
}

/// Ring at the left, dotted S-curve to the right, ending under the pin.
class _PathPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final start = Offset(6.r, 22.h);
    final end = Offset(size.width - 16.r, size.height - 8.h);
    canvas.drawCircle(start, 6.r, Paint()..style = PaintingStyle.stroke..strokeWidth = 3..color = AppColors.ink);
    final path = Path()
      ..moveTo(start.dx + 10.r, start.dy - 2.h)
      ..cubicTo(size.width * 0.35, start.dy - 18.h, size.width * 0.55, size.height, end.dx - 6.r, end.dy);
    final dot = Paint()..color = AppColors.primary;
    for (final m in path.computeMetrics()) {
      for (var d = 0.0; d < m.length; d += 9) {
        canvas.drawCircle(m.getTangentForOffset(d)!.position, 1.8, dot);
      }
    }
  }

  @override
  bool shouldRepaint(_PathPainter old) => false;
}
