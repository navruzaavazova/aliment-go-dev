import 'package:common_base/localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:ui_kit/inputs/app_text_field.dart';
import 'package:ui_kit/theme/alg_colors.dart';
import 'package:ui_kit/theme/alg_theme_context.dart';
import 'package:ui_kit/theme/alg_typography.dart';

/// Ввод кода подтверждения почты: ряд из 6 ячеек (SPEC §4), за которыми
/// стоит одно скрытое поле.
///
/// Ячейка в фокусе пустая и с двойной границей — так видно, куда придёт
/// следующая цифра. Таймер повторной отправки в ките не нарисован и здесь
/// не выдуман: экран входа собирает его сам.
///
/// Код читается из [controller], а не из `onChanged` поля: так подстановка
/// кода экраном (автозаполнение, вставка) проходит тот же путь, что и
/// ручной ввод, — доходит до [onChanged] и [onCompleted]. Набранный целиком
/// код новой цифрой не дополняется, а начинается заново: после «неверного
/// кода» первое нажатие очищает ячейки и ставит цифру в первую.
class OtpField extends StatefulWidget {
  const OtpField({
    this.length = defaultLength,
    this.state = FieldState.normal,
    this.onCompleted,
    this.onChanged,
    this.controller,
    this.focusNode,
    this.autofocus = false,
    this.readOnly = false,
    super.key,
  });

  /// Длина кода подтверждения в alimentgo.
  static const int defaultLength = 6;

  /// Промежуток между ячейками.
  static const double _gap = 9;

  final int length;
  final FieldState state;

  /// Вызывается, когда набрана последняя цифра.
  final ValueChanged<String>? onCompleted;

  final ValueChanged<String>? onChanged;

  /// Контроллер скрытого поля. Снаружи нужен, чтобы подставить код
  /// или очистить ячейки; без него поле заводит свой.
  final TextEditingController? controller;

  /// Фокус поля. Снаружи — когда экран сам возвращает клавиатуру
  /// (после диалога); без него поле заводит свой.
  final FocusNode? focusNode;

  /// Фокус и клавиатура сразу при появлении экрана.
  final bool autofocus;

  /// Ввод заблокирован на время проверки кода: ячейки выглядят как обычно,
  /// клавиатура остаётся, нажатия не проходят.
  final bool readOnly;

  @override
  State<OtpField> createState() => _OtpFieldState();
}

class _OtpFieldState extends State<OtpField> {
  /// Свои контроллер и узел заводятся только когда снаружи не передали
  /// чужие: чужие принадлежат экрану, и закрывать их здесь нельзя.
  TextEditingController? _ownedController;
  FocusNode? _ownedFocusNode;

  late TextEditingController _controller = _resolveController();
  late FocusNode _focusNode = _resolveFocusNode();

  String _code = '';
  bool _hasFocus = false;

  @override
  void initState() {
    super.initState();
    _code = _controller.text;
    _controller.addListener(_onControllerChanged);
    _focusNode.addListener(_onFocusChanged);
  }

  @override
  void didUpdateWidget(OtpField oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.controller != widget.controller) {
      _controller.removeListener(_onControllerChanged);
      _controller = _resolveController();
      _controller.addListener(_onControllerChanged);
      _code = _controller.text;
    }
    if (oldWidget.focusNode != widget.focusNode) {
      _focusNode.removeListener(_onFocusChanged);
      _focusNode = _resolveFocusNode();
      _focusNode.addListener(_onFocusChanged);
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_onControllerChanged);
    _focusNode.removeListener(_onFocusChanged);
    _ownedController?.dispose();
    _ownedFocusNode?.dispose();
    super.dispose();
  }

  TextEditingController _resolveController() =>
      widget.controller ?? (_ownedController ??= TextEditingController());

  FocusNode _resolveFocusNode() =>
      widget.focusNode ?? (_ownedFocusNode ??= FocusNode());

  /// Подсветка ячейки едет за фокусом всего поля.
  void _onFocusChanged() => setState(() => _hasFocus = _focusNode.hasFocus);

  /// Один путь для ручного ввода и подстановки снаружи: контроллер
  /// уведомляет и о наборе с клавиатуры, и о `controller.text = code`.
  void _onControllerChanged() {
    final value = _controller.text;
    if (value == _code) return;

    setState(() => _code = value);
    widget.onChanged?.call(value);

    if (value.length == widget.length) {
      widget.onCompleted?.call(value);
    }
  }

  /// Ячейка, в которую придёт следующая цифра.
  int get _focusedIndex => _code.length.clamp(0, widget.length - 1);

  bool get _isEnabled => widget.state != FieldState.disabled;

  @override
  Widget build(BuildContext context) => Stack(
    children: <Widget>[
      // Ячейки — только картинка: скринридер читает само поле, а не
      // каждую цифру отдельно.
      ExcludeSemantics(
        // Шесть ячеек по 56 шире узкого экрана (360): ряд ужимается целиком,
        // а не вылезает за край. Тач-зона — всё поле, а не ячейка.
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              for (var index = 0; index < widget.length; index++) ...<Widget>[
                if (index > 0) const SizedBox(width: OtpField._gap),
                OtpCell(
                  digit: index < _code.length ? _code[index] : null,
                  state: _cellStateOf(index),
                ),
              ],
            ],
          ),
        ),
      ),
      // Настоящее поле лежит поверх ячеек прозрачным слоем: системная
      // клавиатура, автозаполнение кода и вставка работают сами.
      // Прозрачность по умолчанию прячет и семантику — а поле как раз
      // единственное, что должен видеть скринридер.
      Positioned.fill(
        child: Opacity(
          opacity: 0,
          alwaysIncludeSemantics: true,
          child: Semantics(
            label: context.locale.kitA11yOtpCode,
            child: TextField(
              controller: _controller,
              focusNode: _focusNode,
              enabled: _isEnabled,
              readOnly: widget.readOnly,
              autofocus: widget.autofocus,
              keyboardType: TextInputType.number,
              autofillHints: const <String>[AutofillHints.oneTimeCode],
              inputFormatters: <TextInputFormatter>[
                FilteringTextInputFormatter.digitsOnly,
                _OtpRestartFormatter(widget.length),
              ],
              decoration: const InputDecoration(counterText: ''),
            ),
          ),
        ),
      ),
    ],
  );

  FieldState _cellStateOf(int index) {
    if (widget.state == FieldState.error) return FieldState.error;
    if (widget.state == FieldState.disabled) return FieldState.disabled;

    final isFocused = widget.state == FieldState.focused || _hasFocus;

    return isFocused && index == _focusedIndex
        ? FieldState.focused
        : FieldState.normal;
  }
}

/// Длина кода и правило «полный код новой цифрой начинается заново».
///
/// Вместо `maxLength` поля: тот бы молча отбросил лишнюю цифру, и после
/// ошибки пользователю пришлось бы стирать четыре знака вручную.
class _OtpRestartFormatter extends TextInputFormatter {
  const _OtpRestartFormatter(this.length);

  final int length;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = newValue.text;
    if (text.length <= length) return newValue;

    // Было полное — набранное сверх него становится началом нового кода.
    // Не было полного (вставка длинной строки) — просто режем по длине.
    final restarted = oldValue.text.length >= length
        ? text.substring(length)
        : text.substring(0, length);
    final kept = restarted.length > length
        ? restarted.substring(0, length)
        : restarted;

    return TextEditingValue(
      text: kept,
      selection: TextSelection.collapsed(offset: kept.length),
    );
  }
}

/// Одна ячейка кода. Публичная: кит называет её отдельным именем, и её же
/// показывает галерея по состояниям.
class OtpCell extends StatelessWidget {
  const OtpCell({required this.state, this.digit, super.key});

  static const double width = 56;
  static const double height = 62;

  /// Радиус ячейки: 18 — своё значение кита, в шкалу радиусов не входит.
  static const double _radius = 18;

  final String? digit;
  final FieldState state;

  @override
  Widget build(BuildContext context) {
    final colors = context.alg;
    final palette = _paletteOf(colors, state);

    return Container(
      width: width,
      height: height,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: palette.background,
        borderRadius: BorderRadius.circular(_radius),
        border: Border.all(color: palette.border, width: palette.borderWidth),
      ),
      child: Text(
        digit ?? '',
        style: AlgTypography.otpDigit.copyWith(color: palette.foreground),
      ),
    );
  }

  static _CellPalette _paletteOf(AlgColors colors, FieldState state) =>
      switch (state) {
        FieldState.normal => (
          background: colors.containerLow,
          foreground: colors.onSurface,
          border: colors.outline,
          borderWidth: 1.0,
        ),
        FieldState.focused => (
          background: colors.containerLow,
          foreground: colors.onSurface,
          border: colors.primary,
          borderWidth: 2.0,
        ),
        FieldState.error => (
          background: colors.tintOf(colors.error),
          foreground: colors.onSurface,
          border: colors.error,
          borderWidth: 2.0,
        ),
        FieldState.disabled => (
          background: colors.fieldDisabled,
          foreground: colors.onSurfaceDisabled,
          border: colors.outlineVariant,
          borderWidth: 1.0,
        ),
      };
}

typedef _CellPalette = ({
  Color background,
  Color foreground,
  Color border,
  double borderWidth,
});
