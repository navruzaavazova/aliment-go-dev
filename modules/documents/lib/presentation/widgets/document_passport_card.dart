import 'package:common_base/localization.dart';
import 'package:documents/domain/entities/document_passport.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_kit/ui_kit.dart';

/// Паспорт документа (SPEC AG-0021 §3): Зачем · Адресат · Как подать ·
/// Срок ответа, а пока шаблона нет — «Когда подавать» вместо срока.
/// Пустая строка не рисуется; пустой паспорт — ничего.
class DocumentPassportCard extends StatelessWidget {
  const DocumentPassportCard({
    required this.passport,
    required this.isWaiting,
    super.key,
  });

  final DocumentPassport passport;

  /// S9-wait: «Когда подавать» вместо срока ответа.
  final bool isWaiting;

  @override
  Widget build(BuildContext context) {
    final locale = context.locale;
    final purpose = passport.purpose;
    final addressee = _addressee(context, passport.addressee);
    final howToSubmit = passport.howToSubmit;
    final responseTerm = passport.responseTerm;
    final whenToSubmit = passport.whenToSubmit;

    final entries = <KeyValueEntry>[
      if (purpose != null)
        KeyValueEntry.text(locale.documentPassportPurpose, purpose),
      if (addressee != null)
        KeyValueEntry.text(locale.documentPassportAddressee, addressee),
      if (howToSubmit != null)
        KeyValueEntry.text(locale.documentPassportHowToSubmit, howToSubmit),
      if (isWaiting && whenToSubmit != null)
        KeyValueEntry.text(locale.documentPassportWhenToSubmit, whenToSubmit),
      if (!isWaiting && responseTerm != null)
        KeyValueEntry.widget(
          locale.documentPassportResponseTerm,
          WaitBadge(label: responseTerm),
        ),
    ];
    if (entries.isEmpty) return const SizedBox.shrink();

    return GlassPanel(child: KeyValueList(entries: entries));
  }

  /// «Пристав Смирнова А. В., Тверской ОСП»; без пристава — только ОСП.
  static String? _addressee(
    BuildContext context,
    DocumentAddressee? addressee,
  ) {
    final locale = context.locale;
    final bailiff = addressee?.bailiffName;
    final osp = addressee?.ospName;

    return switch ((bailiff, osp)) {
      (final name?, final osp?) => locale.documentAddresseeBailiff(name, osp),
      (final name?, null) => locale.documentAddresseeBailiffOnly(name),
      (null, final osp) => osp,
    };
  }
}
