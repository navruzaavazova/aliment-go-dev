import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:ui_kit/inputs/app_text_field.dart';

/// [AppTextField], значение которого живёт снаружи: текст приходит [value],
/// правка уходит [onChanged]. Контроллер — внутри.
///
/// Снаружи значение меняют не только правкой: «Не знаю» очищает поле,
/// черновик восстанавливает его. Такое значение поле перенимает, курсор
/// ставит в конец; своё же эхо [onChanged] не трогает выделение.
///
/// [onChanged] `null` — ввод заблокирован (`AppTextField.readOnly`): поле
/// выглядит как обычно, правка не проходит. Иначе набранное, пока ответы
/// уходят, откатилось бы к значению снаружи.
///
/// Только для кита: поля карточки вопроса и периода (`QuestionCard`).
class ValueTextField extends StatefulWidget {
  const ValueTextField({
    required this.value,
    required this.onChanged,
    this.label,
    this.hint,
    this.state = FieldState.normal,
    this.errorText,
    this.helperText,
    this.keyboardType,
    this.textInputAction,
    this.inputFormatters,
    super.key,
  });

  final String value;
  final ValueChanged<String>? onChanged;
  final String? label;
  final String? hint;
  final FieldState state;
  final String? errorText;

  /// Подсказка под полем, пока нет ошибки — «Без имён и адресов».
  final String? helperText;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final List<TextInputFormatter>? inputFormatters;

  @override
  State<ValueTextField> createState() => _ValueTextFieldState();
}

class _ValueTextFieldState extends State<ValueTextField> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.value,
  );

  @override
  void didUpdateWidget(ValueTextField oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.value != _controller.text) {
      _controller.value = TextEditingValue(
        text: widget.value,
        selection: TextSelection.collapsed(offset: widget.value.length),
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AppTextField(
    controller: _controller,
    label: widget.label,
    hint: widget.hint,
    state: widget.state,
    errorText: widget.errorText,
    helperText: widget.helperText,
    keyboardType: widget.keyboardType,
    textInputAction: widget.textInputAction,
    inputFormatters: widget.inputFormatters,
    readOnly: widget.onChanged == null,
    onChanged: widget.onChanged,
  );
}
