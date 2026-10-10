import 'package:flutter/material.dart';
import 'package:ui_kit/buttons/icon_action.dart';
import 'package:ui_kit/cards/follow_up_block.dart';
import 'package:ui_kit/gallery/gallery_section.dart';
import 'package:ui_kit/inputs/amount_field.dart';
import 'package:ui_kit/inputs/app_text_field.dart';
import 'package:ui_kit/inputs/date_field.dart';
import 'package:ui_kit/inputs/picker_field.dart';
import 'package:ui_kit/inputs/unknown_answer_field.dart';
import 'package:ui_kit/theme/alg_icons.dart';

/// Секция «Поля анкеты» — поля шагов S4.1–S4.4 (AG-0010): дата, сумма,
/// выбор из справочника, «Не знаю», зависимый вопрос и иконка-действие.
class FormFieldsSection extends StatelessWidget {
  const FormFieldsSection({super.key});

  static const String _ospHint = 'Выберите отдел';
  static const String _ospLabel = 'Отдел судебных приставов · из справочника';

  @override
  Widget build(BuildContext context) => GallerySection(
    title: 'Поля анкеты',
    children: <Widget>[
      const GallerySpecimen(
        label: 'DateField — пусто: подсказка формата',
        child: DateField(label: 'Дата рождения'),
      ),
      GallerySpecimen(
        label: 'DateField — заполнено',
        child: DateField(
          label: 'Дата рождения',
          controller: TextEditingController(text: '02.03.2018'),
        ),
      ),
      GallerySpecimen(
        label: 'DateField — ошибка',
        child: DateField(
          label: 'Дата',
          errorText: 'Проверьте дату: такой нет',
          controller: TextEditingController(text: '31.02.2024'),
        ),
      ),
      GallerySpecimen(
        label: 'AmountField — разряды через пробел',
        child: AmountField(
          label: 'Сумма, ₽',
          controller: TextEditingController(text: '320 000'),
        ),
      ),
      GallerySpecimen(
        label: 'AmountField — ошибка',
        child: AmountField(
          label: 'Сумма в месяц, ₽',
          errorText: 'Только цифры, без копеек',
          controller: TextEditingController(text: '15 000,50'),
        ),
      ),
      const GallerySpecimen(
        label: 'PickerField — ничего не выбрано',
        child: PickerField(
          label: _ospLabel,
          icon: AlgIcons.location,
          hint: _ospHint,
          onTap: _noop,
        ),
      ),
      const GallerySpecimen(
        label: 'PickerField — выбрано, две строки',
        child: PickerField(
          label: _ospLabel,
          icon: AlgIcons.location,
          hint: _ospHint,
          value: 'Тверской ОСП ГУФССП по Москве',
          caption: '77 · Москва · ул. Долгоруковская, 33',
          onTap: _noop,
        ),
      ),
      const GallerySpecimen(
        label: 'PickerField — выбрано, сброс крестиком',
        child: PickerField(
          label: 'Регион',
          icon: AlgIcons.map,
          hint: 'Выберите регион',
          value: 'Москва',
          caption: '77',
          onTap: _noop,
          onClear: _noop,
          clearLabel: 'Сбросить регион',
        ),
      ),
      const GallerySpecimen(
        label: 'UnknownAnswerField — поле и ссылка «Не знаю»',
        child: UnknownAnswerField(
          label: 'Фактический адрес · необязательно',
          isUnknown: false,
          onUnknownTap: _noop,
          onEnterTap: _noop,
          field: AppTextField(hint: 'Если известен'),
        ),
      ),
      const GallerySpecimen(
        label: 'UnknownAnswerField — «Не знаю» проставлено, ссылка «Ввести»',
        child: UnknownAnswerField(
          label: 'Начальник ОСП',
          isUnknown: true,
          onUnknownTap: _noop,
          onEnterTap: _noop,
          field: AppTextField(),
        ),
      ),
      const GallerySpecimen(
        label: 'DateField — выключено, своя подсказка',
        child: DateField(label: 'По', hint: 'Сегодня', enabled: false),
      ),
      const GallerySpecimen(
        label: 'FollowUpBlock — зависимый вопрос с полем',
        child: FollowUpBlock(
          title: 'Дата постановления о расчёте',
          child: DateField(label: 'Дата · необязательно'),
        ),
      ),
      const GallerySpecimen(
        label: 'IconAction — иконка без кружка, тач-зона 48',
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          child: IconAction(
            icon: AlgIcons.delete,
            onTap: _noop,
            semanticLabel: 'Удалить ребёнка',
          ),
        ),
      ),
    ],
  );

  static void _noop() {}
}
