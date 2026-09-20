// AlimentGo · AG-0005 · токены для Flutter.
// Выведено из tokens.json. Не править вручную — править JSON.
//
// Подключение:
//   MaterialApp(theme: ThemeData(extensions: [OlzTokens.light]),
//               darkTheme: ThemeData(extensions: [OlzTokens.dark]));
// Чтение:
//   final t = Theme.of(context).extension<OlzTokens>()!;
//   Container(color: t.colors.glass, ...)

import 'package:flutter/material.dart';

// ─────────────────────────────── COLORS ───────────────────────────────

class OlzColors {
  const OlzColors({
    required this.primary,
    required this.accentText,
    required this.primaryContainer,
    required this.primaryDisabled,
    required this.onPrimary,
    required this.onPrimaryDisabled,
    required this.background,
    required this.containerLow,
    required this.containerHigh,
    required this.hairline,
    required this.fieldDisabled,
    required this.glass,
    required this.outline,
    required this.outlineVariant,
    required this.neutralTintFill,
    required this.sheetHandle,
    required this.scrim,
    required this.onSurface,
    required this.onSurfaceVariant,
    required this.onSurfaceMuted,
    required this.onSurfaceDisabled,
    required this.success,
    required this.tertiary,
    required this.error,
    required this.onSuccess,
    required this.onTertiary,
    required this.tintPrimary,
    required this.tintHiPrimary,
    required this.borderPrimary,
    required this.tintSuccess,
    required this.borderSuccess,
    required this.tintError,
    required this.borderError,
    required this.shimmerBase,
    required this.shimmerHi,
  });

  final Color primary, accentText, primaryContainer, primaryDisabled, onPrimary, onPrimaryDisabled;
  final Color background, containerLow, containerHigh, hairline, fieldDisabled, glass;
  final Color outline, outlineVariant, neutralTintFill, sheetHandle, scrim;
  final Color onSurface, onSurfaceVariant, onSurfaceMuted, onSurfaceDisabled;
  final Color success, tertiary, error, onSuccess, onTertiary;
  final Color tintPrimary, tintHiPrimary, borderPrimary;
  final Color tintSuccess, borderSuccess, tintError, borderError;
  final Color shimmerBase, shimmerHi;

  static const light = OlzColors(
    primary: Color(0xFF3F6BD8),
    accentText: Color(0xFF2C55B8),
    primaryContainer: Color(0xFFDCE6FF),
    primaryDisabled: Color(0xFFCBD8F6),
    onPrimary: Color(0xFFFFFFFF),
    onPrimaryDisabled: Color(0xFF4E6394),
    background: Color(0xFFF7F7F5),
    containerLow: Color(0xFFFFFFFF),
    containerHigh: Color(0xFFE9E6E1),
    hairline: Color(0xFFEDEBE7),
    fieldDisabled: Color(0xFFF1EFEC),
    glass: Color(0xD1FFFFFF), // white .82
    outline: Color(0x1F1C1B1A), // .12
    outlineVariant: Color(0x0F1C1B1A), // .06
    neutralTintFill: Color(0x091C1B1A), // .035
    sheetHandle: Color(0x2E1C1B1A), // .18
    scrim: Color(0x73000000), // .45
    onSurface: Color(0xFF1C1B1A),
    onSurfaceVariant: Color(0xFF54575D),
    onSurfaceMuted: Color(0xFF6B6E75),
    onSurfaceDisabled: Color(0xFF8A8D93),
    success: Color(0xFF177A33),
    tertiary: Color(0xFFFFC400),
    error: Color(0xFFC5221F),
    onSuccess: Color(0xFFFFFFFF),
    onTertiary: Color(0xFF1C1B1A),
    tintPrimary: Color(0x143F6BD8), // .08
    tintHiPrimary: Color(0x243F6BD8), // .14
    borderPrimary: Color(0x383F6BD8), // .22
    tintSuccess: Color(0x14177A33),
    borderSuccess: Color(0x38177A33),
    tintError: Color(0x14C5221F),
    borderError: Color(0x38C5221F),
    shimmerBase: Color(0xFFE9E6E1),
    shimmerHi: Color(0xFFF5F3F0),
  );

  static const dark = OlzColors(
    primary: Color(0xFF3F6BD8),
    accentText: Color(0xFFB0C6FF),
    primaryContainer: Color(0xFF25376B),
    primaryDisabled: Color(0xFF2B3552),
    onPrimary: Color(0xFFFFFFFF),
    onPrimaryDisabled: Color(0xFF7E8AA8),
    background: Color(0xFF131313),
    containerLow: Color(0xFF1C1B1B),
    containerHigh: Color(0xFF353534),
    hairline: Color(0xFF2A2A29),
    fieldDisabled: Color(0xFF232322),
    glass: Color(0xD11C1B1B),
    outline: Color(0x29FFFFFF), // .16
    outlineVariant: Color(0x17FFFFFF), // .09
    neutralTintFill: Color(0x0DFFFFFF), // .05
    sheetHandle: Color(0x3DFFFFFF), // .24
    scrim: Color(0x99000000), // .6
    onSurface: Color(0xFFF2F0ED),
    onSurfaceVariant: Color(0xFFC2C4C9),
    onSurfaceMuted: Color(0xFF9A9CA2),
    onSurfaceDisabled: Color(0xFF6E7075),
    success: Color(0xFF49E183),
    tertiary: Color(0xFFFFC400),
    error: Color(0xFFFFB4AB),
    onSuccess: Color(0xFF08240F),
    onTertiary: Color(0xFF1C1B1A),
    tintPrimary: Color(0x293F6BD8), // .16
    tintHiPrimary: Color(0x383F6BD8), // .22
    borderPrimary: Color(0x573F6BD8), // .34
    tintSuccess: Color(0x2949E183),
    borderSuccess: Color(0x5749E183),
    tintError: Color(0x29FFB4AB),
    borderError: Color(0x57FFB4AB),
    shimmerBase: Color(0xFF353534),
    shimmerHi: Color(0xFF434342),
  );

  OlzColors lerpTo(OlzColors o, double t) => t < .5 ? this : o;
}

// ───────────────────────────── TYPOGRAPHY ─────────────────────────────
// Manrope — заголовки, числа. Inter — текст, кнопки, чипы, подписи.
// Минимальный кегль 12 без исключений. Поле ввода 16.

class OlzType {
  static const _d = 'Manrope';
  static const _t = 'Inter';
  static const List<String> _fallback = ['Inter'];

  static const display = TextStyle(fontFamily: _d, fontFamilyFallback: _fallback, fontWeight: FontWeight.w800, fontSize: 30, height: 1.15, letterSpacing: -0.4);
  static const h1 = TextStyle(fontFamily: _d, fontFamilyFallback: _fallback, fontWeight: FontWeight.w700, fontSize: 21, height: 1.25, letterSpacing: -0.2);
  static const h2 = TextStyle(fontFamily: _d, fontFamilyFallback: _fallback, fontWeight: FontWeight.w700, fontSize: 17, height: 1.3);
  static const metric = TextStyle(fontFamily: _d, fontFamilyFallback: _fallback, fontWeight: FontWeight.w800, fontSize: 21, height: 1.2);
  static const cardTitle = TextStyle(fontFamily: _d, fontFamilyFallback: _fallback, fontWeight: FontWeight.w700, fontSize: 15, height: 1.3);
  static const rowStrong = TextStyle(fontFamily: _d, fontFamilyFallback: _fallback, fontWeight: FontWeight.w700, fontSize: 15, height: 1.3);
  static const otpDigit = TextStyle(fontFamily: _d, fontFamilyFallback: _fallback, fontWeight: FontWeight.w700, fontSize: 21, height: 1);
  static const emptyTitle = TextStyle(fontFamily: _d, fontFamilyFallback: _fallback, fontWeight: FontWeight.w700, fontSize: 17, height: 1.3);
  static const avatarInitials = TextStyle(fontFamily: _d, fontFamilyFallback: _fallback, fontWeight: FontWeight.w700, fontSize: 15, height: 1);
  static const avatarInitialsSm = TextStyle(fontFamily: _d, fontFamilyFallback: _fallback, fontWeight: FontWeight.w700, fontSize: 12, height: 1);
  static const splashWordmark = TextStyle(fontFamily: _d, fontFamilyFallback: _fallback, fontWeight: FontWeight.w800, fontSize: 34, height: 1, letterSpacing: 5.44);

  static const body = TextStyle(fontFamily: _t, fontWeight: FontWeight.w400, fontSize: 15, height: 1.55);
  static const label = TextStyle(fontFamily: _t, fontWeight: FontWeight.w500, fontSize: 14, height: 1.4);
  static const row = TextStyle(fontFamily: _t, fontWeight: FontWeight.w400, fontSize: 14, height: 1.4);
  static const rowTitle = TextStyle(fontFamily: _t, fontWeight: FontWeight.w500, fontSize: 14, height: 1.35);
  static const secondary = TextStyle(fontFamily: _t, fontWeight: FontWeight.w400, fontSize: 13, height: 1.45);
  static const caption = TextStyle(fontFamily: _t, fontWeight: FontWeight.w400, fontSize: 12, height: 1.4);
  static const hint = TextStyle(fontFamily: _t, fontWeight: FontWeight.w400, fontSize: 12, height: 1.4);
  static const chip = TextStyle(fontFamily: _t, fontWeight: FontWeight.w600, fontSize: 13, height: 1);
  static const chipMuted = TextStyle(fontFamily: _t, fontWeight: FontWeight.w500, fontSize: 13, height: 1);
  static const chipSm = TextStyle(fontFamily: _t, fontWeight: FontWeight.w600, fontSize: 12, height: 1);
  static const caps = TextStyle(fontFamily: _t, fontWeight: FontWeight.w700, fontSize: 12, height: 1, letterSpacing: 0.48);
  static const tabLabel = TextStyle(fontFamily: _t, fontWeight: FontWeight.w600, fontSize: 12, height: 1, letterSpacing: 0.24);
  static const button = TextStyle(fontFamily: _t, fontWeight: FontWeight.w600, fontSize: 16, height: 1);
  static const buttonSm = TextStyle(fontFamily: _t, fontWeight: FontWeight.w600, fontSize: 14, height: 1);
  static const buttonDense = TextStyle(fontFamily: _t, fontWeight: FontWeight.w600, fontSize: 13, height: 1);
  static const buttonText = TextStyle(fontFamily: _t, fontWeight: FontWeight.w600, fontSize: 15, height: 1);
  static const field = TextStyle(fontFamily: _t, fontWeight: FontWeight.w400, fontSize: 16, height: 1.35);
  static const fieldFilled = TextStyle(fontFamily: _t, fontWeight: FontWeight.w500, fontSize: 16, height: 1.35);
  static const formRow = TextStyle(fontFamily: _t, fontWeight: FontWeight.w400, fontSize: 15, height: 1.35);
  static const formRowSelected = TextStyle(fontFamily: _t, fontWeight: FontWeight.w600, fontSize: 15, height: 1.35);
  static const emptyText = TextStyle(fontFamily: _t, fontWeight: FontWeight.w400, fontSize: 14, height: 1.5);
  static const splashCaption = TextStyle(fontFamily: _t, fontWeight: FontWeight.w500, fontSize: 12, height: 1, letterSpacing: 1.92);
}

// ─────────────────────────── SHAPE & LAYOUT ───────────────────────────
// Шкалы spacing нет намеренно: отступы заданы в конкретных компонентах.

class OlzShape {
  static const radiusCard = 20.0;
  static const radiusSheet = 26.0;
  static const radiusField = 16.0;
  static const radiusTile = 18.0;
  static const radiusPill = 100.0;
  static const radiusBadge = 6.0;

  static const minTouch = 48.0;
  static const screenPadding = 20.0;
  static const gridGap = 12.0;

  static const iconDense = 18.0;
  static const iconDefault = 20.0;
  static const iconAction = 22.0;
  static const iconEmpty = 26.0;
  static const iconInBadge = 14.0;

  static const controlCheckbox = 26.0;
  static const controlSwitchW = 48.0;
  static const controlSwitchH = 29.0;
  static const controlCircleButton = 38.0;
  static const controlChip = 36.0;
}

class OlzLayout {
  static const safeTop = 58.0;
  static const safeBottom = 34.0;
  static const headerPadding = EdgeInsets.fromLTRB(20, 4, 20, 12);
  static const headerRootPadding = EdgeInsets.fromLTRB(20, 8, 20, 12);
  static const stickyPadding = EdgeInsets.fromLTRB(20, 12, 20, 42);
  static const progressGapTop = 10.0;
  static const twoUpGap = 10.0;
  static const stepNumberSize = 28.0;
  static const docRowHeight = 40.0;
  static const factKeyWidth = 112.0;
  static const pillSmHeight = 24.0;
  static const pillMdHeight = 28.0;
}

// ──────────────────────── DEPTH & MOTION ────────────────────────
// Глубина — четыре слоя, не тени. У карточек тени нет вовсе.

class OlzDepth {
  static const blurSigma = 10.0; // соответствует CSS blur(20px)
  static const glowPrimary = BoxShadow(color: Color(0x663F6BD8), blurRadius: 24);
  static const glowChip = BoxShadow(color: Color(0x593F6BD8), blurRadius: 18);
  static const glowFieldFocus = BoxShadow(color: Color(0x1C3F6BD8), blurRadius: 20);
  static const shadowToastLight = BoxShadow(color: Color(0x1A000000), blurRadius: 20, offset: Offset(0, 6));
  static const shadowToastDark = BoxShadow(color: Color(0x73000000), blurRadius: 20, offset: Offset(0, 6));
  static const stickyFillOpacity = 0.94;
}

class OlzMotion {
  static const press = Duration(milliseconds: 160);
  static const fillRun = Duration(milliseconds: 550);
  static const fillComplete = Duration(milliseconds: 120);
  static const shimmer = Duration(milliseconds: 1500);
  static const pulse = Duration(milliseconds: 2200);
  static const sheet = Duration(milliseconds: 200);
  static const toast = Duration(milliseconds: 200);
  static const toastVisible = Duration(seconds: 3);
  static const easingFill = Cubic(.25, .8, .35, 1);
  static const easingStandard = Cubic(.2, 0, 0, 1);
  static const fillRunExtent = 0.9;
}

// ───────────────────── СЛОВАРЬ СТАТУСОВ ПРИЛОЖЕНИЯ ─────────────────────
// Формулировки живут здесь. Экран их не переписывает.
// Капс — свойство стиля: label.toUpperCase() в виджете, не в строке.

enum DocStatus { ready, missingFields, templatePending, formalReply, noResponse }

extension DocStatusX on DocStatus {
  String get label => switch (this) {
        DocStatus.ready => 'Готов',
        DocStatus.missingFields => 'Нужны данные',
        DocStatus.templatePending => 'В работе',
        DocStatus.formalReply => 'Отписка',
        DocStatus.noResponse => 'Ответа нет',
      };

  IconData? get icon => switch (this) {
        DocStatus.ready => Icons.check_circle,
        DocStatus.missingFields => Icons.edit_note,
        DocStatus.templatePending => Icons.schedule,
        DocStatus.formalReply => Icons.arrow_forward,
        DocStatus.noResponse => null,
      };
}

enum CaseStatus { draft, awaitingReply, planStale, stop }

extension CaseStatusX on CaseStatus {
  String get label => switch (this) {
        CaseStatus.draft => 'Черновик',
        CaseStatus.awaitingReply => 'Ждём ответ',
        CaseStatus.planStale => 'План устарел',
        CaseStatus.stop => 'Нужен юрист',
      };
}

/// Тон статуса. Правило: жёлтый (tertiary) — только ожидание ответа второй
/// стороны. Красный тинт — тупик, из которого есть выход.
enum StatusTone { awaitingOtherSide, needsUser, inProgress, done, deadEnd }

class StatusPalette {
  const StatusPalette({required this.fill, required this.on, this.border});
  final Color fill;
  final Color on;
  final Color? border;

  static StatusPalette of(StatusTone tone, OlzColors c) => switch (tone) {
        StatusTone.awaitingOtherSide => StatusPalette(fill: c.tertiary, on: c.onTertiary),
        StatusTone.needsUser => StatusPalette(fill: c.tintPrimary, on: c.accentText, border: c.borderPrimary),
        StatusTone.inProgress => StatusPalette(fill: c.containerHigh, on: c.onSurfaceVariant),
        StatusTone.done => StatusPalette(fill: c.tintSuccess, on: c.success, border: c.borderSuccess),
        StatusTone.deadEnd => StatusPalette(fill: c.tintError, on: c.error, border: c.borderError),
      };
}

// ───────────────────────────── EXTENSION ─────────────────────────────

class OlzTokens extends ThemeExtension<OlzTokens> {
  const OlzTokens({required this.colors, required this.isDark});

  final OlzColors colors;
  final bool isDark;

  static const light = OlzTokens(colors: OlzColors.light, isDark: false);
  static const dark = OlzTokens(colors: OlzColors.dark, isDark: true);

  @override
  OlzTokens copyWith({OlzColors? colors, bool? isDark}) =>
      OlzTokens(colors: colors ?? this.colors, isDark: isDark ?? this.isDark);

  @override
  OlzTokens lerp(ThemeExtension<OlzTokens>? other, double t) {
    if (other is! OlzTokens) return this;
    return t < .5 ? this : other;
  }
}
