import 'package:flutter/material.dart';
import 'package:ui_kit/chips/filter_pill.dart';
import 'package:ui_kit/chips/segmented_tabs.dart';
import 'package:ui_kit/controls/app_checkbox.dart';
import 'package:ui_kit/controls/app_radio.dart';
import 'package:ui_kit/controls/app_switch.dart';
import 'package:ui_kit/gallery/gallery_section.dart';
import 'package:ui_kit/inputs/app_text_area.dart';
import 'package:ui_kit/inputs/app_text_field.dart';
import 'package:ui_kit/inputs/otp_field.dart';
import 'package:ui_kit/inputs/search_field.dart';

/// Секция «Поля, чипы, контролы» — варианты и состояния из SPEC §4.
class InputsSection extends StatelessWidget {
  const InputsSection({super.key});

  static const String _label = 'Номер исполнительного производства';
  static const String _hint = '12345/26/77001-ИП';
  static const String _situation =
      'Производство возбуждено в июне 2024. Пристав за год ничего не '
      'сделала: на ходатайство о расчёте прислала отписку, на заявление '
      'о ходе — молчит. Должник официально не работает, но ездит '
      'на новой машине.';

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
        label: 'helperText — подсказка под полем',
        child: AppTextField(
          label: 'Почтовый идентификатор',
          helperText:
              '14 цифр. Есть в приложении и на сайте «Почта России», даже если '
              'квитанция не сохранилась',
          keyboardType: TextInputType.number,
          controller: TextEditingController(),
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
        label: 'SearchField: пусто',
        child: SearchField(
          hint: 'Название документа',
          clearLabel: 'Очистить поиск',
        ),
      ),
      GallerySpecimen(
        label: 'SearchField: с текстом — крестик «очистить»',
        child: SearchField(
          hint: 'Название документа',
          clearLabel: 'Очистить поиск',
          controller: TextEditingController(text: 'розыск'),
        ),
      ),
      GallerySpecimen(
        label: 'SearchField: focused',
        child: SearchField(
          hint: 'Название документа',
          clearLabel: 'Очистить поиск',
          state: FieldState.focused,
          controller: TextEditingController(text: 'ознакомление'),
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
        label: 'AppTextArea: пусто, подпись и счётчик',
        child: AppTextArea(
          maxLength: 2000,
          counterLabel: 'Добавьте, если подходит',
        ),
      ),
      GallerySpecimen(
        label: 'AppTextArea: focused — растёт по тексту от 200',
        child: AppTextArea(
          maxLength: 2000,
          counterLabel: 'Добавьте, если подходит',
          state: FieldState.focused,
          controller: TextEditingController(text: _situation),
        ),
      ),
      GallerySpecimen(
        label: 'AppTextArea: helperText — текста мало',
        child: AppTextArea(
          maxLength: 2000,
          minHeight: 120,
          counterLabel: 'Добавьте, если подходит',
          helperText:
              'Опишите ситуацию хотя бы парой предложений — иначе план '
              'будет общим',
          controller: TextEditingController(text: 'Пристав молчит'),
        ),
      ),
      GallerySpecimen(
        label: 'AppTextArea: у предела — счётчик error (warnBefore)',
        child: AppTextArea(
          maxLength: 240,
          warnBefore: 40,
          minHeight: 120,
          counterLabel: 'Добавьте, если подходит',
          controller: TextEditingController(text: _situation),
        ),
      ),
      GallerySpecimen(
        label: 'AppTextArea: сверх предела подставлено программно',
        child: AppTextArea(
          maxLength: 200,
          minHeight: 120,
          controller: TextEditingController(text: _situation),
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
      GallerySpecimen(
        label: 'AppSwitch — вкл., выкл., недоступен вкл. и выкл.',
        child: Row(
          children: <Widget>[
            AppSwitch(value: true, onChanged: (_) {}),
            const SizedBox(width: 16),
            AppSwitch(value: false, onChanged: (_) {}),
            const SizedBox(width: 16),
            AppSwitch(value: true, onChanged: (_) {}, isEnabled: false),
            const SizedBox(width: 16),
            AppSwitch(value: false, onChanged: (_) {}, isEnabled: false),
          ],
        ),
      ),
    ],
  );

  static void _noop() {}
}
