import 'package:floating_modern_navbar/floating_modern_navbar.dart';
import 'package:flutter/foundation.dart';

// Getters (not constants) so tests can flip `debugDefaultTargetPlatformOverride`.

/// True on iOS.
bool get kIOS => defaultTargetPlatform == TargetPlatform.iOS;

/// True on Android.
bool get kAndroid => defaultTargetPlatform == TargetPlatform.android;

/// Glass on iOS, Modern everywhere else.
FloatingNavBarVariant get navBarVariant =>
    kIOS ? FloatingNavBarVariant.glassmorphism : FloatingNavBarVariant.modern;
