import 'dart:math' as math;

import 'package:flutter_screenutil/flutter_screenutil.dart';

/// Height of a button or other tap target: scales with the screen but never
/// drops under the 48 logical px minimum touch target.
double buttonHeight([double designHeight = 52]) => math.max(48, designHeight.h);
