import 'package:common_base/localization.dart';
import 'package:flutter/material.dart';
import 'package:ui_kit/ui_kit.dart';

/// Куда ведут выходы S6 и S7, пока нет своих экранов: хаб дела S3 и план S8.
/// Одна заглушка на оба экрана: у них одинаковая форма — что случилось
/// и единственный выход на список дел.
///
/// Выход обязателен: пустое состояние без действия — дефект. Тексты черновые.
// TODO(Javoh): S3 — вместе с фичей `cases`, S8 — вместе с экраном плана.
class ResultStubScreen extends StatelessWidget {
  const ResultStubScreen({
    required this.title,
    required this.text,
    required this.onBackToCases,
    super.key,
  });

  final String title;
  final String text;
  final VoidCallback onBackToCases;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      // `EmptyState` — колонка по содержимому: голым он прилипает к верху
      // экрана. Скролл — на случай маленького экрана с крупным шрифтом.
      child: Center(
        child: SingleChildScrollView(
          child: EmptyState(
            title: title,
            text: text,
            actionLabel: context.locale.stubBackToCases,
            onAction: onBackToCases,
          ),
        ),
      ),
    ),
  );
}
