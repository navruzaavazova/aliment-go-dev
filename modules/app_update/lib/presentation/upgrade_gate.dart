import 'dart:async';

import 'package:app_update/domain/entities/store_links.dart';
import 'package:app_update/domain/services/upgrade_requirement.dart';
import 'package:app_update/presentation/upgrade_required_screen.dart';
import 'package:common_base/localization.dart';
import 'package:common_base/services.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Обёртка корня приложения: пока [UpgradeRequirement] требует обновиться,
/// поверх [child] стоит [UpgradeRequiredScreen] (D70).
///
/// Ставится в `MaterialApp.router(builder:)` — над навигатором, поэтому
/// закрывает всё, S0 и S1 тоже, а тосты и диалоги экранов остаются под ним.
/// Навигатор под блоком живёт: его запросы — та же проверка версии,
/// и ответ, принявший её, снимает блок сам.
///
/// Системную «назад» навигатор получает от `Router`, а не через `PopScope`,
/// поэтому блок перехватывает её у [backButtonDispatcher] роутера: дочерний
/// диспетчер с приоритетом, который «назад» глотает.
class UpgradeGate extends StatefulWidget {
  const UpgradeGate({
    required this.requirement,
    required this.links,
    required this.urlLauncher,
    required this.child,
    this.backButtonDispatcher,
    super.key,
  });

  final UpgradeRequirement requirement;
  final StoreLinks links;
  final AppUrlLauncher urlLauncher;
  final BackButtonDispatcher? backButtonDispatcher;
  final Widget child;

  @override
  State<UpgradeGate> createState() => _UpgradeGateState();
}

class _UpgradeGateState extends State<UpgradeGate> {
  late bool _isRequired = widget.requirement.isRequired;
  StreamSubscription<bool>? _subscription;
  ChildBackButtonDispatcher? _backBlocker;

  @override
  void initState() {
    super.initState();
    _subscription = widget.requirement.changes.listen(_onChanged);
    // После кадра: `Router` под блоком подписывается на корневой диспетчер
    // позже нашего `initState`, а перехват встаёт только за ним.
    if (_isRequired) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _isRequired) _blockBack();
      });
    }
  }

  @override
  void dispose() {
    unawaited(_subscription?.cancel());
    _releaseBack();
    super.dispose();
  }

  void _onChanged(bool isRequired) {
    if (isRequired == _isRequired) return;

    if (isRequired) {
      // Клавиатура поля под блоком иначе осталась бы открытой.
      FocusManager.instance.primaryFocus?.unfocus();
      _blockBack();
    } else {
      _releaseBack();
    }
    setState(() => _isRequired = isRequired);
  }

  void _blockBack() {
    final dispatcher = widget.backButtonDispatcher;
    if (dispatcher == null || _backBlocker != null) return;

    _backBlocker = dispatcher.createChildBackButtonDispatcher()
      ..addCallback(_swallowBack)
      ..takePriority();
  }

  void _releaseBack() {
    final blocker = _backBlocker;
    if (blocker == null) return;

    blocker.removeCallback(_swallowBack);
    widget.backButtonDispatcher?.forget(blocker);
    _backBlocker = null;
  }

  Future<bool> _swallowBack() => SynchronousFuture<bool>(true);

  @override
  Widget build(BuildContext context) {
    final isApple = switch (Theme.of(context).platform) {
      TargetPlatform.iOS || TargetPlatform.macOS => true,
      _ => false,
    };
    final locale = context.locale;

    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        // Под блоком — без анимаций и без озвучки: человеку там делать нечего.
        TickerMode(
          enabled: !_isRequired,
          child: ExcludeSemantics(excluding: _isRequired, child: widget.child),
        ),
        if (_isRequired)
          UpgradeRequiredScreen(
            actionLabel: isApple
                ? locale.appUpdateAppStore
                : locale.appUpdateGooglePlay,
            onUpdate: () => unawaited(
              widget.urlLauncher.open(
                isApple ? widget.links.appStore : widget.links.googlePlay,
              ),
            ),
          ),
      ],
    );
  }
}
