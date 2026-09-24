import 'dart:async';

import 'package:common_base/localization.dart';
import 'package:flutter/material.dart';
import 'package:ui_kit/ui_kit.dart';

/// Заглушка списка дел S2 — корневой экран после старта: граф должен куда-то
/// вести, а фичи `cases` ещё нет.
///
/// «Заполнить анкету» открывает анкету — гостю тоже (D51). Гостю под ней
/// «У меня уже есть аккаунт» — вход S1.1 без анкеты; вошедший её не видит.
///
/// Сессия проверяется при открытии и каждый раз, когда заглушка снова
/// наверху: вход со стены S5 возвращает на S5, а не пересобирает стек, и S2
/// под анкетой узнаёт о входе, только когда к нему вернулись «назад».
/// Тексты черновые, место и вид второй кнопки — ⏳ Q32.
// TODO(Javoh): удалить вместе с приходом фичи `cases`; роут `/cases`
// и его место в графе остаются.
class CasesStubScreen extends StatefulWidget {
  const CasesStubScreen({
    required this.hasSession,
    required this.onFillIntake,
    required this.onLogin,
    super.key,
  });

  final Future<bool> Function() hasSession;
  final VoidCallback onFillIntake;
  final VoidCallback onLogin;

  @override
  State<CasesStubScreen> createState() => _CasesStubScreenState();
}

class _CasesStubScreenState extends State<CasesStubScreen> {
  /// `null` — сессия ещё проверяется: кнопки входа нет, чтобы вошедший
  /// не увидел её на мгновение.
  bool? _isGuest;

  /// Анимация экрана поверх заглушки: вернулась в `dismissed` — экран
  /// сверху сняли, заглушка снова наверху. Роутер auto_route о снятии
  /// страницы «назад» слушателей не оповещает, поэтому — через маршрут.
  Animation<double>? _covered;

  @override
  void initState() {
    super.initState();
    unawaited(_checkSession());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    final covered = ModalRoute.of(context)?.secondaryAnimation;
    if (covered == _covered) return;

    _covered?.removeStatusListener(_onCoveredStatus);
    _covered = covered?..addStatusListener(_onCoveredStatus);
  }

  @override
  void dispose() {
    _covered?.removeStatusListener(_onCoveredStatus);
    super.dispose();
  }

  void _onCoveredStatus(AnimationStatus status) {
    if (status == AnimationStatus.dismissed) unawaited(_checkSession());
  }

  Future<void> _checkSession() async {
    final hasSession = await widget.hasSession();
    if (mounted) setState(() => _isGuest = !hasSession);
  }

  @override
  Widget build(BuildContext context) {
    final locale = context.locale;

    return Scaffold(
      body: SafeArea(
        // `EmptyState` — колонка по содержимому: голым он прилипает к верху
        // экрана. Скролл — на случай маленького экрана с крупным шрифтом.
        child: Center(
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                EmptyState(
                  title: locale.stubCasesTitle,
                  text: locale.stubCasesText,
                  actionLabel: locale.stubCasesAction,
                  onAction: widget.onFillIntake,
                ),
                if (_isGuest ?? false)
                  AppButton(
                    label: locale.commonHaveAccount,
                    onTap: widget.onLogin,
                    variant: ButtonVariant.text,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
