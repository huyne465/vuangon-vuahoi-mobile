import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'stamp_slam.dart';

/// A rubber stamp on the ticket ("ĐÃ GIỮ", "ĐÃ NHẬN"); with [animate] it slams down once ([StampSlam]).
/// Decorative: the headline beside it already says the same, so screen readers skip it.
class TicketStamp extends StatelessWidget {
  const TicketStamp({super.key, required this.label, required this.color, this.animate = false});
  final String label;
  final Color color;
  final bool animate;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: SizedBox.square(
          dimension: 68.r,
          child: StampSlam(
            animate: animate,
            tilt: -12,
            ringColor: color,
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: color.withValues(alpha: 0.06),
                border: Border.all(color: color, width: 2),
              ),
              child: Padding(
                padding: EdgeInsets.all(3.r),
                child: DecoratedBox(
                  decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: color)),
                  child: Padding(
                    padding: EdgeInsets.all(8.r),
                    child: Center(
                      child: FittedBox(
                        fit: BoxFit.scaleDown, // a fixed circle: large text shrinks to fit instead of spilling out
                        child: Text(
                          label,
                          textAlign: TextAlign.center,
                          style: TextStyle(color: color, fontSize: 13.sp, fontWeight: FontWeight.w800, letterSpacing: 1.5),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
}
