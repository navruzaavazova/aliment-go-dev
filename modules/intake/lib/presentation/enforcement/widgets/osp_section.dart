import 'dart:async';

import 'package:alimony_core/alimony_core.dart';
import 'package:common_base/localization.dart';
import 'package:common_base/utils.dart';
import 'package:flutter/material.dart';
import 'package:intake/domain/services/intake_links.dart';
import 'package:intake/presentation/enforcement/bloc/enforcement_bloc.dart';
import 'package:intake/presentation/enforcement/enforcement_form.dart';
import 'package:intake/presentation/enforcement/widgets/enforcement_fields.dart';
import 'package:intake/presentation/enforcement/widgets/osp_head_field.dart';
import 'package:intake/presentation/shared/intake_block_error.dart';
import 'package:intake/presentation/shared/intake_text_field.dart';
import 'package:ui_kit/ui_kit.dart';

/// ОТДЕЛ СУДЕБНЫХ ПРИСТАВОВ на S4.4 — при любом статусе, кроме «не
/// возбуждено» с направленным листом (D84): регион из списка субъектов
/// (обязателен, D67), под ним мини-инструкция клиента с «Открыть сайт»
/// управления региона (без региона — без кнопки), и два необязательных поля
/// ручного ввода — отдел из справочника, как в макете, не делаем (⏳ Q13,
/// D55). [showsHead] — «Начальник ОСП» здесь же: в «Подаче листа»
/// производства нет, и его поле живёт в секции отдела (SPEC AG-0048 §4).
class OspSection extends StatelessWidget {
  const OspSection({
    required this.fields,
    required this.links,
    required this.onPickRegion,
    this.showsHead = false,
    super.key,
  });

  final EnforcementFields fields;
  final IntakeLinks links;

  /// «Начальник ОСП» последним полем секции.
  final bool showsHead;

  /// Выбор региона экраном поверх анкеты — его открывает вид.
  final VoidCallback onPickRegion;

  @override
  Widget build(BuildContext context) {
    final locale = context.locale;
    final form = fields.form;
    final regionError = fields.state.errorOf(EnforcementField.region);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        SectionCaps(title: locale.intakeEnforcementOspCaps),
        Column(
          key: fields.keyOf(EnforcementField.region),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            _RegionField(
              code: form.region,
              onTap: onPickRegion,
              onClear: () =>
                  fields.add(const EnforcementRegionChangedEvent(null)),
            ),
            if (regionError != null) IntakeBlockError(regionError),
          ],
        ),
        InfoBanner(
          icon: AlgIcons.info,
          text: locale.intakeEnforcementOspBanner,
          actionLabel: form.regionSite == null
              ? null
              : locale.intakeEnforcementOspOpenSite,
          onAction: switch (form.regionSite) {
            final site? => () => unawaited(links.openRegionSite(site)),
            null => null,
          },
        ),
        IntakeTextField(
          key: fields.keyOf(EnforcementField.ospName),
          controller: fields.controllerOf(EnforcementField.ospName),
          label: locale.intakeEnforcementOspNameLabel,
          onChanged: (text) => fields.onChanged(EnforcementField.ospName, text),
        ),
        IntakeTextField(
          key: fields.keyOf(EnforcementField.ospAddress),
          controller: fields.controllerOf(EnforcementField.ospAddress),
          label: locale.intakeEnforcementOspAddressLabel,
          keyboardType: TextInputType.streetAddress,
          onChanged: (text) =>
              fields.onChanged(EnforcementField.ospAddress, text),
        ),
        if (showsHead) OspHeadField(fields: fields),
      ].divider(const SizedBox(height: AlgLayout.screenGap)),
    );
  }
}

/// Регион: название и код из `RuRegions`. Обязателен (D67), крестик
/// оставлен: сброшенный регион «Дальше» не пропустит, ошибка встанет у поля.
/// Неизвестный код (список поменялся) показывается как есть, без названия.
class _RegionField extends StatelessWidget {
  const _RegionField({
    required this.code,
    required this.onTap,
    required this.onClear,
  });

  final String? code;
  final VoidCallback onTap;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final locale = context.locale;
    final selected = code;
    final region = selected == null ? null : RuRegions.byCode(selected);

    return PickerField(
      label: locale.intakeEnforcementRegionLabel,
      icon: AlgIcons.map,
      hint: locale.intakeEnforcementRegionHint,
      value: region?.name ?? selected,
      caption: region?.code,
      onTap: onTap,
      onClear: onClear,
      clearLabel: locale.intakeEnforcementRegionClear,
    );
  }
}
