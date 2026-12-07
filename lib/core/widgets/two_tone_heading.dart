import 'package:flutter/material.dart';

import '../constants/themes/app_theme.dart';

/// The web's editorial heading: [lead] in ink, then [accent] in brand orange on the next line
/// ("Thành phố vẫn còn / một bữa tối ấm."). Defaults to the display face at headlineMedium.
class TwoToneHeading extends StatelessWidget {
  const TwoToneHeading({super.key, required this.lead, required this.accent, this.style, this.textAlign});
  final String lead;
  final String accent;
  final TextStyle? style;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) {
    final base = style ?? Theme.of(context).textTheme.headlineMedium;
    return Text.rich(
      TextSpan(children: [
        TextSpan(text: '$lead\n'),
        TextSpan(text: accent, style: const TextStyle(color: AppColors.primaryStrong)),
      ]),
      style: base?.copyWith(height: 1.15),
      textAlign: textAlign,
    );
  }
}
