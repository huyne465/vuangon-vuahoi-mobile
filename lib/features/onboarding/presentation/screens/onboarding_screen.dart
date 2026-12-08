import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:rive/rive.dart' as rive;

import '../../../../core/config/app_config.dart';
import '../../../../core/constants/routes/app_routes.dart';
import '../../../../core/constants/themes/app_theme.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/logging/app_logger.dart';
import '../../../../core/utils/responsive.dart';
import '../../data/onboarding_seen.dart';
import '../widgets/onboarding_art.dart';

/// First launch only: four pages on how a bag goes from the shelf to your hands.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _controller = PageController();
  int _page = 0;
  rive.File? _file;

  static const _pages = 4;
  static const _slide = Duration(milliseconds: 250);

  @override
  void initState() {
    super.initState();
    _loadRive();
  }

  /// Decoded once and shared by the four pages. Any failure (no file yet, bad file) keeps the static art.
  Future<void> _loadRive() async {
    if (!OnboardingArt.riveEnabled) return;
    try {
      final bytes = (await rootBundle.load('assets/rive/onboarding.riv')).buffer.asUint8List();
      final file = await rive.File.decode(bytes, riveFactory: rive.Factory.rive);
      if (!mounted) return file?.dispose();
      setState(() => _file = file);
    } catch (e) {
      AppLogger.d('Rive', 'onboarding.riv not used: $e');
    }
  }

  @override
  void dispose() {
    _file?.dispose();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    await sl<OnboardingSeen>().markSeen();
    if (mounted) context.go(AppRoutes.discover);
  }

  void _goTo(int page) => _controller.animateToPage(page, duration: _slide, curve: Curves.easeOut);

  @override
  Widget build(BuildContext context) {
    final last = _page == _pages - 1;
    return PopScope(
      canPop: _page == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _goTo(_page - 1);
      },
      child: Scaffold(
        body: SafeArea(
          child: ListenableBuilder(
            listenable: Listenable.merge([sl<AppConfig>().paymentsOn, sl<AppConfig>().paymentMethods]),
            builder: (context, _) {
              final config = sl<AppConfig>();
              final copy = _copy(config.paymentsOn.value, cash: config.canChoosePayment);
              return Column(children: [
                Align(
                  alignment: Alignment.centerRight,
                  child: Padding(
                    padding: EdgeInsets.only(right: 8.w),
                    // Gone on the last page, but the row keeps its height so the art does not jump.
                    child: last
                        ? const SizedBox(height: 48)
                        : TextButton(onPressed: _finish, child: const Text('Bỏ qua')),
                  ),
                ),
                Expanded(
                  child: PageView.builder(
                    controller: _controller,
                    itemCount: _pages,
                    onPageChanged: (i) => setState(() => _page = i),
                    itemBuilder: (_, i) => _Page(scene: OnboardingScene.values[i], file: _file, active: i == _page, title: copy[i].$1, body: copy[i].$2),
                  ),
                ),
                Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  for (var i = 0; i < _pages; i++)
                    AnimatedContainer(
                      duration: _slide,
                      margin: EdgeInsets.symmetric(horizontal: 4.w),
                      width: (i == _page ? 20 : 8).w,
                      height: 8.h,
                      decoration: BoxDecoration(
                        // Inactive dots must still show on white (the soft tint alone vanished).
                        color: i == _page ? AppColors.primaryStrong : AppColors.primary.withValues(alpha: 0.25),
                        borderRadius: BorderRadius.circular(4.r),
                      ),
                    ),
                ]),
                Padding(
                  padding: EdgeInsets.all(16.w),
                  child: SizedBox(
                    width: double.infinity,
                    height: buttonHeight(),
                    child: FilledButton(
                      onPressed: last ? _finish : () => _goTo(_page + 1),
                      child: Text(last ? 'Bắt đầu khám phá' : 'Tiếp'),
                    ),
                  ),
                ),
              ]);
            },
          ),
        ),
      ),
    );
  }

  /// (title, body) per page; the reserve and pickup pages follow whether the API takes online payment.
  /// [cash]: buyers may also pay in cash at pickup instead of online.
  List<(String, String)> _copy(bool paymentsOn, {bool cash = false}) => [
        (
          'Bữa tối ngon, giá hời',
          'Cuối ngày, quán quanh bạn gom món còn ngon vào túi, bán rẻ hơn nửa giá. Món trong túi do quán chọn, mỗi hôm một kiểu.',
        ),
        if (paymentsOn && cash)
          (
            'Giữ túi, trả online hoặc tiền mặt',
            'Chọn 1–3 túi rồi chọn cách trả: thanh toán VNPAY trong 5 phút, hoặc trả tiền mặt tại quầy khi nhận túi.',
          )
        else if (paymentsOn)
          (
            'Giữ túi, thanh toán trong 5 phút',
            'Chọn túi, chọn 1–3 túi rồi thanh toán qua VNPAY. Quá 5 phút chưa thanh toán thì túi được mở lại cho người khác.',
          )
        else
          (
            'Đặt giữ 0đ',
            'Chọn túi, chọn 1–3 túi rồi bấm Đặt giữ. Mỗi lần giữ tối đa 3 túi, và nhận đặt đến 15 phút trước giờ lấy.',
          ),
        (
          'Tới quán, đưa mã QR',
          paymentsOn && cash
              ? 'Giữ xong bạn nhận vé có mã QR và mã dự phòng. Đến đúng khung giờ, đưa mã cho quán là nhận túi; chọn tiền mặt thì trả tại quầy.'
              : paymentsOn
              ? 'Thanh toán xong bạn nhận vé có mã QR và mã dự phòng. Đến đúng khung giờ, đưa mã cho quán là nhận túi — không trả thêm tiền tại quầy.'
              : 'Đến đúng khung giờ trên vé, đưa mã QR (hoặc đọc mã dự phòng) cho quán, nhận túi rồi trả tiền tại quán.',
        ),
        if (paymentsOn)
          (
            'Túi có vấn đề? Báo trong 2 giờ',
            'Túi hư, thiếu hoặc khác nhiều so với mô tả: gửi ảnh trong ứng dụng trong vòng 2 giờ sau khi nhận để được hoàn tiền.',
          )
        else
          (
            'Túi có vấn đề? Báo trong 2 giờ',
            'Túi hư, thiếu hoặc khác nhiều so với mô tả: gửi ảnh trong ứng dụng trong vòng 2 giờ sau khi nhận để quán và chúng tôi xem xét.',
          ),
      ];
}

class _Page extends StatelessWidget {
  const _Page({required this.scene, required this.file, required this.active, required this.title, required this.body});
  final OnboardingScene scene;
  final rive.File? file;
  final bool active;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    // Scrolls when large text outgrows a short screen.
    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(horizontal: 16.w),
      child: Column(children: [
        OnboardingArt(scene, file: file, active: active),
        SizedBox(height: 16.h),
        Text(title, textAlign: TextAlign.center, style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
        SizedBox(height: 12.h),
        Text(body, textAlign: TextAlign.center, style: text.bodyLarge?.copyWith(color: AppColors.muted)),
      ]),
    );
  }
}
