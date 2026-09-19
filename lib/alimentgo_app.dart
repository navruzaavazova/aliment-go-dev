import 'package:common_base/localization.dart';
import 'package:flutter/material.dart';

/// Корневой виджет: локализация и пустой экран.
///
/// Язык один — ru; любая локаль устройства уходит на него ([AppLocale.resolve]).
/// Навигация и тема появятся с `modules/navigation` и китом
/// (`docs/followups.md` §2, §5).
class AlimentgoApp extends StatelessWidget {
  const AlimentgoApp({super.key});

  @override
  Widget build(BuildContext context) => const MaterialApp(
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    localeListResolutionCallback: AppLocale.resolve,
    home: Scaffold(),
  );
}
