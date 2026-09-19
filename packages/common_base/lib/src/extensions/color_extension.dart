import 'package:flutter/material.dart';

extension ColorExtension on Color {
  /// `AARRGGBB` в верхнем регистре.
  String toHexString() =>
      toARGB32().toRadixString(16).padLeft(8, '0').toUpperCase();

  bool get isBright => computeLuminance() > 0.4;

  ColorFilter get asColorFilter => ColorFilter.mode(this, BlendMode.srcIn);
}

extension ColorFactory on Color {
  /// `RRGGBB`, `#RRGGBB`, `AARRGGBB`, `#AARRGGBB`; иначе `null`.
  static Color? fromHex(String hexString) {
    final hex = hexString.replaceFirst('#', '');
    if (hex.length != 6 && hex.length != 8) return null;

    final argb = int.tryParse(hex.length == 6 ? 'FF$hex' : hex, radix: 16);

    // alg-ignore: разбор цвета из строки, а не оформление — значение приходит
    // снаружи (конфиг, ответ сервера), а не выбирается разработчиком.
    return argb == null ? null : Color(argb);
  }
}
