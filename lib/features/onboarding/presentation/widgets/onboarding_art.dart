import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:rive/rive.dart' as rive;

import '../../../../core/constants/themes/app_theme.dart';
import '../../../../core/logging/app_logger.dart';

/// One per onboarding page; [artboard] is its Rive artboard name in assets/rive/onboarding.riv.
enum OnboardingScene {
  discover('Discover', Icons.shopping_bag_outlined),
  reserve('Reserve', Icons.touch_app_outlined),
  pickup('Pickup', Icons.qr_code_2),
  cancel('Cancel', Icons.event_busy_outlined);

  const OnboardingScene(this.artboard, this.icon);
  final String artboard;
  final IconData icon;
}

/// The picture above an onboarding page: the scene's Rive artboard, or a static icon whenever Rive
/// cannot show it (no [file], reduced motion, or the file does not match docs/onboarding-rive-spec.md).
class OnboardingArt extends StatefulWidget {
  const OnboardingArt(this.scene, {super.key, this.file, this.active = true});
  final OnboardingScene scene;
  final rive.File? file;

  /// True only for the page on screen: drives the artboard's `active` property (intro, then idle).
  final bool active;

  /// Tests switch this off so widget tests never touch the native Rive runtime.
  static bool riveEnabled = true;

  @override
  State<OnboardingArt> createState() => _OnboardingArtState();
}

class _OnboardingArtState extends State<OnboardingArt> {
  rive.RiveWidgetController? _controller;
  rive.ViewModelInstance? _vmi;
  rive.ViewModelInstanceBoolean? _active;
  rive.File? _tried; // a file that did not match the spec is not retried (and logged) on every rebuild

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _maybeOpen();
  }

  // The file may arrive after the first build, or reduced motion may be switched off later.
  void _maybeOpen() {
    final file = widget.file;
    if (_controller == null &&
        file != null &&
        file != _tried &&
        OnboardingArt.riveEnabled &&
        !MediaQuery.disableAnimationsOf(context)) {
      _tried = file;
      _open(file);
    }
  }

  void _open(rive.File file) {
    try {
      final c = rive.RiveWidgetController(
        file,
        artboardSelector: rive.ArtboardSelector.byName(widget.scene.artboard),
        stateMachineSelector: rive.StateMachineSelector.byName('Main'),
      );
      _controller = c;
      _vmi = c.dataBind(rive.DataBind.auto());
      _active = _vmi!.boolean('active') ?? (throw StateError('boolean property "active" not found'));
      _active!.value = widget.active;
    } catch (e) {
      _close();
      if (kDebugMode) AppLogger.w('Rive', '${widget.scene.artboard}: $e\n${_describe(file)}');
    }
  }

  void _close() {
    _vmi?.dispose();
    _controller?.dispose();
    _vmi = _active = _controller = null;
  }

  /// What the file really contains, so a designer's naming mismatch is obvious in the log.
  static String _describe(rive.File file) {
    final out = StringBuffer('file has:');
    for (var i = 0;; i++) {
      final a = file.artboardAt(i);
      if (a == null) break;
      final machines = [for (var m = 0; m < a.stateMachineCount(); m++) a.stateMachineAt(m)?.name];
      final vm = file.defaultArtboardViewModel(a);
      out.write('\n  artboard "${a.name}" state machines $machines view model ${vm?.name} properties ${vm?.properties.map((p) => '${p.name}:${p.type.name}').toList()}');
      a.dispose();
    }
    return out.toString();
  }

  @override
  void didUpdateWidget(OnboardingArt old) {
    super.didUpdateWidget(old);
    _maybeOpen();
    if (widget.active != old.active) _active?.value = widget.active;
  }

  @override
  void dispose() {
    _close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = _controller;
    final reduce = MediaQuery.disableAnimationsOf(context);
    return ExcludeSemantics(
      child: AspectRatio(
        aspectRatio: 360 / 300,
        child: c != null && !reduce
            ? rive.RiveWidget(controller: c, fit: rive.Fit.contain)
            : Center(
                child: Container(
                  width: 160.r,
                  height: 160.r,
                  decoration: const BoxDecoration(color: AppColors.soft, shape: BoxShape.circle),
                  child: Icon(widget.scene.icon, size: 84.r, color: AppColors.primaryStrong),
                ),
              ),
      ),
    );
  }
}
