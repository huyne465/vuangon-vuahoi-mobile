import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../../core/constants/themes/app_theme.dart';

/// Builds the QR scanner. The screen takes one so tests can swap the camera for a plain widget.
/// [active] false pauses the camera (a result sheet is open); [onCode] gets each QR's content.
typedef ScannerBuilder = Widget Function(BuildContext context, {required bool active, required void Function(String code) onCode});

Widget cameraScannerBuilder(BuildContext context, {required bool active, required void Function(String code) onCode}) =>
    CameraScanner(active: active, onCode: onCode);

/// Shown when the camera cannot be used; the manual field stays right below it.
class ScannerUnavailable extends StatelessWidget {
  const ScannerUnavailable({super.key, required this.denied});
  final bool denied;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return ColoredBox(
      color: AppColors.soft,
      child: Padding(
        padding: EdgeInsets.all(24.r),
        child: Column(mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(Icons.no_photography_outlined, size: 40.r, color: AppColors.muted),
          SizedBox(height: 12.h),
          Text(
            denied ? 'Chưa cho phép dùng camera' : 'Không mở được camera',
            textAlign: TextAlign.center,
            style: text.titleMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
          SizedBox(height: 6.h),
          Text(
            denied
                ? 'Cho phép camera trong Cài đặt của máy để quét mã QR. Hoặc nhập mã 8 ký tự bên dưới.'
                : 'Bạn vẫn có thể nhập mã 8 ký tự trên vé bên dưới.',
            textAlign: TextAlign.center,
            style: text.bodyMedium?.copyWith(color: AppColors.muted),
          ),
        ]),
      ),
    );
  }
}

/// The real camera, via mobile_scanner. Not used in widget tests.
class CameraScanner extends StatefulWidget {
  const CameraScanner({super.key, required this.active, required this.onCode});
  final bool active;
  final void Function(String code) onCode;

  @override
  State<CameraScanner> createState() => _CameraScannerState();
}

class _CameraScannerState extends State<CameraScanner> {
  final _controller = MobileScannerController(formats: const [BarcodeFormat.qrCode]);

  @override
  void didUpdateWidget(CameraScanner old) {
    super.didUpdateWidget(old);
    if (old.active != widget.active) widget.active ? _controller.start() : _controller.stop();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MobileScanner(
        controller: _controller,
        onDetect: (capture) {
          final code = capture.barcodes.map((b) => b.rawValue).whereType<String>().firstOrNull;
          if (code != null && widget.active) widget.onCode(code);
        },
        errorBuilder: (_, e) => ScannerUnavailable(denied: e.errorCode == MobileScannerErrorCode.permissionDenied),
      );
}
