import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:ui_kit/inputs/field_label.dart';
import 'package:ui_kit/theme/alg_colors.dart';
import 'package:ui_kit/theme/alg_shapes.dart';
import 'package:ui_kit/theme/alg_theme_context.dart';
import 'package:ui_kit/theme/alg_typography.dart';

/// Состояние поля ввода. В alimentgo задаются `normal` и `error` (SPEC §4);
/// `focused` поле ставит само, `disabled` — состояние, а не вариант.
///
/// [focused] задаётся снаружи только там, где фокус имитируется (галерея,
/// снимки): настоящий фокус поле определяет само.
enum FieldState {
  /// Обычное.
  normal,

  /// В фокусе.
  focused,

  /// С ошибкой — вместе с `errorText`.
  error,

  /// Выключено: ввод недоступен.
  disabled,
}

/// Поле ввода кита.
///
/// Высота по умолчанию 56 (настраивается [height]) и радиус
/// [AlgShapes.radiusField]; в фокусе граница становится двойной и появляется
/// мягкое свечение — так поле видно даже на белом фоне.
///
/// Кегль 16 не уменьшать: на iOS поле мельче 16 зумит экран при фокусе.
/// Ошибка говорит, что не так и зачем поле нужно; необязательное поле —
/// «· необязательно» в [label] (SPEC §4).
///
/// Автозамены нет у пароля ([obscureText]) и почты
/// (`TextInputType.emailAddress`): замена портит адрес и пароль. Подсказок
/// клавиатуры нет у пароля: её словарь запомнил бы его.
class AppTextField extends StatefulWidget {
  const AppTextField({
    this.controller,
    this.focusNode,
    this.label,
    this.hint,
    this.state = FieldState.normal,
    this.errorText,
    this.keyboardType,
    this.textInputAction,
    this.prefix,
    this.suffix,
    this.onChanged,
    this.onSubmitted,
    this.inputFormatters,
    this.autofocus = false,
    this.autofillHints,
    this.obscureText = false,
    this.readOnly = false,
    this.height = defaultHeight,
    this.valueStyle,
    this.hintStyle,
    this.horizontalPadding = _horizontalPadding,
    super.key,
  });

  /// Высота поля экрана (SPEC §4). Публичная: соседу поля в строке
  /// (ссылка «Не знаю») надо встать по центру коробки, а не всей колонки
  /// с подписью и ошибкой.
  static const double defaultHeight = 56;
  static const double _horizontalPadding = 16;

  /// Промежуток между содержимым и иконками по краям. Публичный: экрану,
  /// который решает, помещается ли значение рядом с суффиксом, нужен тот же
  /// промежуток, что у поля.
  static const double affixGap = 10;

  /// Свечение поля в фокусе — то же, что у главной кнопки, но слабее.
  static const double _focusGlowBlur = 20;
  static const double _focusGlowAlpha = 0.11;

  final TextEditingController? controller;

  /// Фокус поля. Передаётся снаружи, когда экран ведёт пользователя по цепочке
  /// полей («телефон → далее → код»); без него поле заводит свой.
  final FocusNode? focusNode;

  /// Подпись над полем.
  final String? label;

  /// Подсказка внутри пустого поля.
  final String? hint;

  final FieldState state;

  /// Текст ошибки под полем. Показывается, когда он есть, — вне зависимости
  /// от [state]: ошибка без объяснения бесполезна.
  final String? errorText;

  final TextInputType? keyboardType;

  /// Кнопка клавиатуры: «далее», «готово», «поиск».
  final TextInputAction? textInputAction;

  /// Иконка или виджет слева от текста.
  final Widget? prefix;

  /// Иконка или виджет справа от текста.
  final Widget? suffix;

  final ValueChanged<String>? onChanged;

  /// Нажата кнопка действия на клавиатуре.
  final ValueChanged<String>? onSubmitted;

  /// Маска и фильтр ввода: только цифры, номер производства.
  final List<TextInputFormatter>? inputFormatters;

  /// Фокус при появлении экрана — там, где поле единственное и клавиатура
  /// нужна сразу (почта на входе).
  final bool autofocus;

  /// Подсказки автозаполнения системы: `AutofillHints.email`.
  final Iterable<String>? autofillHints;

  /// Скрыть ввод точками — пароль. Автозамена и подсказки клавиатуры
  /// при этом выключены.
  final bool obscureText;

  /// Ввод заблокирован на время запроса: поле выглядит как обычно, фокус
  /// и клавиатура остаются, правка не проходит — как `OtpField.readOnly`.
  /// Не путать с [FieldState.disabled]: тот гасит поле целиком.
  final bool readOnly;

  /// Высота поля. По умолчанию 56 — размер поля экрана (SPEC §4).
  final double height;

  /// Стиль введённого значения — только из [AlgTypography]. Цвет ставит
  /// поле: он зависит от состояния. `null` — [AlgTypography.fieldFilled].
  final TextStyle? valueStyle;

  /// Стиль подсказки — только из [AlgTypography]. Цвет можно задать через
  /// `context.alg`, иначе он приглушённый; у выключенного поля его всё равно
  /// ставит поле. `null` — [AlgTypography.field].
  final TextStyle? hintStyle;

  /// Боковые поля содержимого. По умолчанию 16.
  final double horizontalPadding;

  @override
  State<AppTextField> createState() => _AppTextFieldState();
}

class _AppTextFieldState extends State<AppTextField> {
  /// Свой узел заводится только когда снаружи не передали чужой: чужой
  /// принадлежит экрану, и закрывать его здесь нельзя.
  FocusNode? _ownedFocusNode;

  late FocusNode _focusNode = _resolveFocusNode();

  bool _hasFocus = false;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_onFocusChanged);
  }

  @override
  void didUpdateWidget(AppTextField oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.focusNode != widget.focusNode) {
      _focusNode.removeListener(_onFocusChanged);
      _focusNode = _resolveFocusNode();
      _focusNode.addListener(_onFocusChanged);
    }
  }

  @override
  void dispose() {
    _focusNode.removeListener(_onFocusChanged);
    _ownedFocusNode?.dispose();
    super.dispose();
  }

  FocusNode _resolveFocusNode() =>
      widget.focusNode ?? (_ownedFocusNode ??= FocusNode());

  /// Рамка поля зависит от фокуса — перерисовываем на каждое изменение.
  void _onFocusChanged() => setState(() => _hasFocus = _focusNode.hasFocus);

  bool get _isEmail => widget.keyboardType == TextInputType.emailAddress;

  /// Что рисуем: заданное снаружи состояние или настоящий фокус.
  FieldState get _effectiveState =>
      widget.state == FieldState.normal && _hasFocus
      ? FieldState.focused
      : widget.state;

  @override
  Widget build(BuildContext context) {
    final colors = context.alg;
    final state = _effectiveState;
    final decoration = _decorationOf(colors, state);
    final isDisabled = state == FieldState.disabled;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        if (widget.label case final label?) FieldLabel(label),
        DecoratedBox(
          decoration: decoration,
          child: SizedBox(
            height: widget.height,
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: widget.horizontalPadding,
              ),
              child: Row(
                children: <Widget>[
                  if (widget.prefix != null) ...<Widget>[
                    widget.prefix ?? const SizedBox.shrink(),
                    const SizedBox(width: AppTextField.affixGap),
                  ],
                  Expanded(
                    child: TextField(
                      controller: widget.controller,
                      focusNode: _focusNode,
                      enabled: !isDisabled,
                      keyboardType: widget.keyboardType,
                      textInputAction: widget.textInputAction,
                      onChanged: widget.onChanged,
                      onSubmitted: widget.onSubmitted,
                      inputFormatters: widget.inputFormatters,
                      autofocus: widget.autofocus,
                      autofillHints: widget.autofillHints,
                      obscureText: widget.obscureText,
                      readOnly: widget.readOnly,
                      autocorrect: !widget.obscureText && !_isEmail,
                      enableSuggestions: !widget.obscureText,
                      cursorColor: colors.primary,
                      style: (widget.valueStyle ?? AlgTypography.fieldFilled)
                          .copyWith(
                            color: isDisabled
                                ? colors.onSurfaceDisabled
                                : colors.onSurface,
                          ),
                      decoration: InputDecoration(
                        isCollapsed: true,
                        border: InputBorder.none,
                        hintText: widget.hint,
                        hintStyle: (widget.hintStyle ?? AlgTypography.field)
                            .copyWith(
                              color: isDisabled
                                  ? colors.onSurfaceDisabled
                                  : widget.hintStyle?.color ??
                                        colors.onSurfaceMuted,
                            ),
                      ),
                    ),
                  ),
                  if (widget.suffix != null) ...<Widget>[
                    const SizedBox(width: AppTextField.affixGap),
                    widget.suffix ?? const SizedBox.shrink(),
                  ],
                ],
              ),
            ),
          ),
        ),
        if (widget.errorText != null) ...<Widget>[
          const SizedBox(height: 6),
          Text(
            widget.errorText ?? '',
            style: AlgTypography.hint.copyWith(color: colors.error),
          ),
        ],
      ],
    );
  }

  static BoxDecoration _decorationOf(AlgColors colors, FieldState state) {
    final radius = BorderRadius.circular(AlgShapes.radiusField);

    return switch (state) {
      FieldState.normal => BoxDecoration(
        color: colors.containerLow,
        borderRadius: radius,
        border: Border.all(color: colors.outline),
      ),
      FieldState.focused => BoxDecoration(
        color: colors.containerLow,
        borderRadius: radius,
        border: Border.all(color: colors.primary, width: 2),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: colors.primary.withValues(
              alpha: AppTextField._focusGlowAlpha,
            ),
            blurRadius: AppTextField._focusGlowBlur,
          ),
        ],
      ),
      FieldState.error => BoxDecoration(
        color: colors.tintOf(colors.error),
        borderRadius: radius,
        border: Border.all(color: colors.error, width: 2),
      ),
      FieldState.disabled => BoxDecoration(
        color: colors.fieldDisabled,
        borderRadius: radius,
        border: Border.all(color: colors.outlineVariant),
      ),
    };
  }
}
