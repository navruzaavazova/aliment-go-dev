import 'package:flutter/material.dart';
import 'package:ui_kit/chips/filter_pill.dart';
import 'package:ui_kit/chips/segmented_tabs.dart';
import 'package:ui_kit/controls/app_checkbox.dart';
import 'package:ui_kit/controls/app_radio.dart';
import 'package:ui_kit/gallery/gallery_section.dart';
import 'package:ui_kit/inputs/app_text_field.dart';
import 'package:ui_kit/inputs/otp_field.dart';

/// Секция «Поля, чипы, контролы» — варианты и состояния из SPEC §4.
class InputsSection extends StatelessWidget {
  const InputsSection({super.key});

  static const String _label = 'Номер исполнительного производства';
  static const String _hint = '12345/26/77001-ИП';

  @override
  Widget build(BuildContext context) => GallerySection(
    title: 'Поля, чипы, контролы',
    children: <Widget>[
      const GallerySpecimen(
        label: 'FieldState.normal — пустое, с подписью',
        child: AppTextField(label: _label, hint: _hint),
      ),
      GallerySpecimen(
        label: 'FieldState.focused',
        child: AppTextField(
          label: _label,
          hint: _hint,
          state: FieldState.focused,
          controller: TextEditingController(text: '12345/26'),
        ),
      ),
      GallerySpecimen(
        label: 'FieldState.error + errorText',
        child: AppTextField(
          label: _label,
          hint: _hint,
          state: FieldState.error,
          errorText:
              'Номер в формате 12345/26/77001-ИП — по нему пристав найдёт дело',
          controller: TextEditingController(text: '12345'),
        ),
      ),
      GallerySpecimen(
        label: 'необязательное поле · выключено (disabled)',
        child: AppTextField(
          label: 'Отчество должника · необязательно',
          state: FieldState.disabled,
          controller: TextEditingController(text: 'Александрович'),
        ),
      ),
      GallerySpecimen(
        label: 'obscureText — пароль точками, без автозамены',
        child: AppTextField(
          label: 'Пароль',
          obscureText: true,
          controller: TextEditingController(text: 'Пароль2026'),
        ),
      ),
      const GallerySpecimen(
        label: 'OtpField: 6 ячеек, пусто',
        child: OtpField(),
      ),
      GallerySpecimen(
        label: 'OtpField: focused — следующая ячейка',
        child: OtpField(
          state: FieldState.focused,
          controller: TextEditingController(text: '482'),
        ),
      ),
      GallerySpecimen(
        label: 'OtpField: error',
        child: OtpField(
          state: FieldState.error,
          controller: TextEditingController(text: '482910'),
        ),
      ),
      const GallerySpecimen(
        label: 'FilterPill · filter: чипы ситуации, выбранный светится',
        child: Wrap(
          spacing: 8,
          children: <Widget>[
            FilterPill(label: 'Не платит', onTap: _noop, selected: true),
            FilterPill(label: 'Скрывает доход', onTap: _noop),
            FilterPill(label: 'Сменил работу', onTap: _noop),
          ],
        ),
      ),
      const GallerySpecimen(
        label: 'ChipVariant.form — «чипы формы 48», одиночный выбор',
        child: Wrap(
          spacing: 8,
          runSpacing: 8,
          children: <Widget>[
            FilterPill(
              label: 'Да',
              onTap: _noop,
              variant: ChipVariant.form,
              selected: true,
            ),
            FilterPill(label: 'Нет', onTap: _noop, variant: ChipVariant.form),
            FilterPill(
              label: 'Не знаю',
              onTap: _noop,
              variant: ChipVariant.form,
            ),
          ],
        ),
      ),
      GallerySpecimen(
        label: 'SegmentedTabs: 3 сегмента, выбран первый',
        child: SegmentedTabs(
          items: const <String>['Возбуждено', 'Не возбуждено', 'Окончено'],
          selectedIndex: 0,
          onChanged: (_) {},
        ),
      ),
      GallerySpecimen(
        label: 'SegmentedTabs: 2 сегмента, выбран второй',
        child: SegmentedTabs(
          items: const <String>['Точная', 'Примерная'],
          selectedIndex: 1,
          onChanged: (_) {},
        ),
      ),
      GallerySpecimen(
        label: 'AppCheckbox · AppRadio — отмечено и нет',
        child: Row(
          children: <Widget>[
            AppCheckbox(value: true, onChanged: (_) {}),
            const SizedBox(width: 16),
            AppCheckbox(value: false, onChanged: (_) {}),
            const SizedBox(width: 24),
            const AppRadio(selected: true, onTap: _noop),
            const SizedBox(width: 16),
            const AppRadio(selected: false, onTap: _noop),
          ],
        ),
      ),
    ],
  );

  static void _noop() {}
}
