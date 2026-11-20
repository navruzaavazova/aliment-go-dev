import 'package:common_base/localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:ui_kit/inputs/app_text_field.dart';
import 'package:ui_kit/inputs/code_point_length_formatter.dart';
import 'package:ui_kit/inputs/field_decoration.dart';
import 'package:ui_kit/theme/alg_theme_context.dart';
import 'package:ui_kit/theme/alg_typography.dart';

/// Многострочное поле со счётчиком — свободный текст ситуации на S5
/// (SPEC модуля 04 §3).
///
/// Коробка — как у [AppTextField] ([FieldDecoration]): `containerLow`, радиус
/// поля, в фокусе двойная граница `primary` со свечением. Высота — не меньше
/// [minHeight], дальше растёт по тексту; тап по пустому месту коробки ставит
/// фокус в поле.
///
/// Под полем строка счётчика: слева [counterLabel], справа «n / [maxLength]».
/// Счётчик краснеет за [warnBefore] символов до предела и сверх него;
/// без [warnBefore] — только сверх предела.
///
/// Предел жёсткий для ввода: набрать и вставить сверх [maxLength] нельзя.
/// Текст, поставленный в контроллер программно, может оказаться длиннее —
/// тогда поле его не режет (обрезка молча съела бы чужой текст): счётчик
/// красный, стирать можно, дописывать — нет. Длина считается в кодовых точках
/// Unicode — так же, как `maxLength` в JSON Schema контракта.
class AppTextArea extends StatefulWidget {
  const AppTextArea({
    required this.maxLength,
    this.controller,
    this.focusNode,
    this.hint,
    this.counterLabel,
    this.helperText,
    this.warnBefore = defaultWarnBefore,
    this.minHeight = defaultMinHeight,
    this.state = FieldState.normal,
    this.onChanged,
    this.readOnly = false,
    super.key,
  });

  /// Высота пустого поля (SPEC модуля 04 §3).
  static const double defaultMinHeight = 200;

  /// За сколько символов до предела счётчик краснеет.
  static const int defaultWarnBefore = 100;

  static const EdgeInsets _padding = EdgeInsets.symmetric(
    horizontal: 16,
    vertical: 14,
  );
  static const double _lineHeight = 1.45;
  static const double _counterGap = 8;

  /// Длина [text] так, как её считает поле и контракт, — кодовые точки.
  static int lengthOf(String text) => CodePointLengthFormatter.lengthOf(text);

  /// Предел ввода. Счётчик показывает его справа.
  final int maxLength;

  final TextEditingController? controller;
  final FocusNode? focusNode;

  /// Подсказка внутри пустого поля.
  final String? hint;

  /// Подпись слева в строке счётчика: «Добавьте, если подходит».
  final String? counterLabel;

  /// Серая подсказка сразу под полем, над счётчиком: «Опишите ситуацию хотя
  /// бы парой предложений…». Не ошибка — поле не краснеет.
  final String? helperText;

  /// За сколько символов до [maxLength] счётчик становится `error`.
  /// `null` — счётчик нейтральный до предела (анкета: «N / 500» на кадре
  /// `#d13-no` SPEC intake), красный только у программного текста сверх
  /// него.
  final int? warnBefore;

  final double minHeight;

  /// `focused` снаружи — только имитация фокуса (галерея, снимки);
  /// настоящий фокус поле определяет само.
  final FieldState state;

  final ValueChanged<String>? onChanged;

  /// Ввод заблокирован на время запроса: поле выглядит как обычно.
  final bool readOnly;

  @override
  State<AppTextArea> createState() => _AppTextAreaState();
}

class _AppTextAreaState extends State<AppTextArea> {
  TextEditingController? _ownedController;
  FocusNode? _ownedFocusNode;

  late TextEditingController _controller = _resolveController();
  late FocusNode _focusNode = _resolveFocusNode();

  bool _hasFocus = false;
  late int _length = AppTextArea.lengthOf(_controller.text);

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_onFocusChanged);
    _controller.addListener(_onTextChanged);
  }

  @override
  void didUpdateWidget(AppTextArea oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.focusNode != widget.focusNode) {
      _focusNode.removeListener(_onFocusChanged);
      _focusNode = _resolveFocusNode();
      _focusNode.addListener(_onFocusChanged);
    }
    if (oldWidget.controller != widget.controller) {
      _controller.removeListener(_onTextChanged);
      _controller = _resolveController();
      _controller.addListener(_onTextChanged);
      _length = AppTextArea.lengthOf(_controller.text);
    }
  }

  @override
  void dispose() {
    _focusNode.removeListener(_onFocusChanged);
    _controller.removeListener(_onTextChanged);
    _ownedFocusNode?.dispose();
    _ownedController?.dispose();
    super.dispose();
  }

  TextEditingController _resolveController() =>
      widget.controller ?? (_ownedController ??= TextEditingController());

  FocusNode _resolveFocusNode() =>
      widget.focusNode ?? (_ownedFocusNode ??= FocusNode());

  void _onFocusChanged() => setState(() => _hasFocus = _focusNode.hasFocus);

  /// Счётчик следит и за программной подстановкой текста, а не только за вводом.
  void _onTextChanged() {
    final length = AppTextArea.lengthOf(_controller.text);
    if (length != _length) setState(() => _length = length);
  }

  FieldState get _effectiveState =>
      widget.state == FieldState.normal && _hasFocus
      ? FieldState.focused
      : widget.state;

  @override
  Widget build(BuildContext context) {
    final colors = context.alg;
    final state = _effectiveState;
    final isDisabled = state == FieldState.disabled;
    final length = _length;
    final warnBefore = widget.warnBefore;
    final isNearLimit = warnBefore == null
        ? length > widget.maxLength
        : widget.maxLength - length <= warnBefore;
    final counterStyle = AlgTypography.caption.copyWith(
      color: isNearLimit ? colors.error : colors.onSurfaceMuted,
    );
    final label = widget.counterLabel;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: isDisabled ? null : _focusNode.requestFocus,
          child: DecoratedBox(
            decoration: FieldDecoration.of(colors, state),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: widget.minHeight),
              child: Padding(
                padding: AppTextArea._padding,
                child: TextField(
                  controller: _controller,
                  focusNode: _focusNode,
                  enabled: !isDisabled,
                  readOnly: widget.readOnly,
                  onChanged: widget.onChanged,
                  keyboardType: TextInputType.multiline,
                  textCapitalization: TextCapitalization.sentences,
                  maxLines: null,
                  inputFormatters: <TextInputFormatter>[
                    CodePointLengthFormatter(widget.maxLength),
                  ],
                  cursorColor: colors.primary,
                  style: AlgTypography.fieldFilled.copyWith(
                    height: AppTextArea._lineHeight,
                    color: isDisabled
                        ? colors.onSurfaceDisabled
                        : colors.onSurface,
                  ),
                  decoration: InputDecoration(
                    isCollapsed: true,
                    border: InputBorder.none,
                    hintText: widget.hint,
                    hintMaxLines: 4,
                    hintStyle: AlgTypography.field.copyWith(
                      height: AppTextArea._lineHeight,
                      color: isDisabled
                          ? colors.onSurfaceDisabled
                          : colors.onSurfaceMuted,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        if (widget.helperText case final helper?) ...<Widget>[
          const SizedBox(height: AppTextArea._counterGap),
          Text(
            helper,
            style: AlgTypography.hint.copyWith(color: colors.onSurfaceMuted),
          ),
        ],
        const SizedBox(height: AppTextArea._counterGap),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Expanded(
              child: label == null
                  ? const SizedBox.shrink()
                  : Text(
                      label,
                      style: AlgTypography.caption.copyWith(
                        color: colors.onSurfaceMuted,
                      ),
                    ),
            ),
            const SizedBox(width: _labelGap),
            Text(
              context.locale.kitTextCounter(length, widget.maxLength),
              style: counterStyle,
            ),
          ],
        ),
      ],
    );
  }

  /// Промежуток между подписью и счётчиком, когда подпись длинная.
  static const double _labelGap = 12;
}
