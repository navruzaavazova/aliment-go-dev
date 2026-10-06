import 'package:flutter/material.dart';
import 'package:ui_kit/buttons/icon_action.dart';
import 'package:ui_kit/inputs/app_text_field.dart';
import 'package:ui_kit/theme/alg_icons.dart';
import 'package:ui_kit/theme/alg_shapes.dart';
import 'package:ui_kit/theme/alg_theme_context.dart';

/// Поле поиска по списку — `SearchField` Olamiz DS без иконки фильтра
/// (каталог S4.5a, AG-0020).
///
/// Коробка и фокус — как у [AppTextField] (`FieldDecoration`), высота 48:
/// поле стоит над списком и не спорит с полями формы. Слева лупа, справа
/// при непустом тексте — крестик «очистить» с тач-зоной
/// [AlgShapes.minTouch]; очистка зовёт [onChanged] с пустой строкой.
class SearchField extends StatefulWidget {
  const SearchField({
    required this.hint,
    required this.clearLabel,
    this.controller,
    this.onChanged,
    this.state = FieldState.normal,
    super.key,
  });

  static const double height = 48;

  final String hint;

  /// Подпись крестика для скринридера: «Очистить поиск».
  final String clearLabel;

  final TextEditingController? controller;
  final ValueChanged<String>? onChanged;

  /// Только для галереи и снимков: фокус поле определяет само.
  final FieldState state;

  @override
  State<SearchField> createState() => _SearchFieldState();
}

class _SearchFieldState extends State<SearchField> {
  /// Свой контроллер — только когда снаружи не передали чужой.
  TextEditingController? _ownedController;

  TextEditingController get _controller =>
      widget.controller ?? (_ownedController ??= TextEditingController());

  @override
  void dispose() {
    _ownedController?.dispose();
    super.dispose();
  }

  void _clear() {
    _controller.clear();
    widget.onChanged?.call('');
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;

    // Крестик зависит от того, пусто ли поле.
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: controller,
      builder: (context, value, _) => AppTextField(
        controller: controller,
        hint: widget.hint,
        state: widget.state,
        height: SearchField.height,
        textInputAction: TextInputAction.search,
        onChanged: widget.onChanged,
        prefix: Icon(
          AlgIcons.search,
          size: AlgShapes.iconSm,
          color: context.alg.onSurfaceMuted,
        ),
        suffix: value.text.isEmpty
            ? null
            : IconAction(
                icon: AlgIcons.close,
                onTap: _clear,
                semanticLabel: widget.clearLabel,
              ),
      ),
    );
  }
}
