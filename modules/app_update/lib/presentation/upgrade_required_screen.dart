import 'package:common_base/localization.dart';
import 'package:flutter/material.dart';
import 'package:ui_kit/ui_kit.dart';

/// Блок обязательного обновления (SPEC AG-0031 §5, кадр `update`):
/// `system_update` 40, заголовок, текст и одна кнопка в магазин.
///
/// Ни «назад», ни закрытия: выход — только обновиться. «Назад» перехватывает
/// `UpgradeGate`, потому что экран стоит над навигатором, а не в нём.
/// Логики нет — подпись и действие приходят от обёртки.
class UpgradeRequiredScreen extends StatelessWidget {
  const UpgradeRequiredScreen({
    required this.actionLabel,
    required this.onUpdate,
    super.key,
  });

  static const double _iconSize = 40;
  static const double _gap = 10;
  static const double _titleGap = 6;

  /// Низ колонки на кадре: текст стоит выше центра, над липкой панелью.
  static const double _bottomInset = 160;

  /// «Обновить в App Store» / «Обновить в Google Play».
  final String actionLabel;
  final VoidCallback onUpdate;

  @override
  Widget build(BuildContext context) {
    final colors = context.alg;
    final locale = context.locale;

    return Scaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Expanded(
            child: SafeArea(
              bottom: false,
              child: LayoutBuilder(
                // По центру, а если не влезло (крупный шрифт) — скролл,
                // а не обрезка.
                builder: (context, constraints) => SingleChildScrollView(
                  padding: AlgLayout.scrollPadding,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: _bottomInset),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Icon(
                            AlgIcons.systemUpdate,
                            size: _iconSize,
                            color: colors.accentText,
                          ),
                          const SizedBox(height: _gap + _titleGap),
                          Semantics(
                            header: true,
                            child: Text(
                              locale.appUpdateTitle,
                              style: AlgTypography.h2.copyWith(
                                color: colors.onSurface,
                              ),
                            ),
                          ),
                          const SizedBox(height: _gap),
                          Text(
                            locale.appUpdateText,
                            style: AlgTypography.row.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          StickyActionBar(
            action: AppButton(
              label: actionLabel,
              onTap: onUpdate,
              variant: ButtonVariant.primaryGlow,
            ),
          ),
        ],
      ),
    );
  }
}
