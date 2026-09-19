import 'package:flutter/material.dart';

extension BuildContextExtension on BuildContext {
  EdgeInsets get viewPadding => MediaQuery.viewPaddingOf(this);

  EdgeInsets get viewInsets => MediaQuery.viewInsetsOf(this);

  EdgeInsets get padding => MediaQuery.paddingOf(this);

  Size get screenSize => MediaQuery.sizeOf(this);

  /// Размер экрана без системных отступов.
  Size get layoutSize {
    final size = screenSize;
    final insets = viewPadding;

    return Size(size.width - insets.horizontal, size.height - insets.vertical);
  }

  Orientation get orientation => MediaQuery.orientationOf(this);

  bool get isLandscape => orientation == Orientation.landscape;

  bool get isPortrait => orientation == Orientation.portrait;

  double get shortestSide => screenSize.shortestSide;

  bool get isPhone => shortestSide < 600;

  bool get isSmallTablet => shortestSide >= 600;

  bool get isLargeTablet => shortestSide >= 720;

  bool get isTablet => isSmallTablet || isLargeTablet;
}

extension NavigatorExtension on BuildContext {
  void pop<T extends Object>([T? result]) => Navigator.pop(this, result);

  bool canPop() => Navigator.canPop(this);
}

extension PlatformExtension on BuildContext {
  TargetPlatform get targetPlatform => Theme.of(this).platform;
}
