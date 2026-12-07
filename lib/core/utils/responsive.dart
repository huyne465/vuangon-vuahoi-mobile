
import 'package:flutter_screenutil/flutter_screenutil.dart';

/// Height of a button or other tap target: follows the screen, but never under the 48 logical px touch
/// target nor over 56 (on tall screens `.h` alone made buttons bloated).
double buttonHeight([double designHeight = 52]) => designHeight.h.clamp(48, 56).toDouble();
