import 'package:flutter/material.dart';
import 'package:ui_kit/cards/glass_panel.dart';
import 'package:ui_kit/theme/alg_icons.dart';
import 'package:ui_kit/theme/alg_theme_context.dart';
import 'package:ui_kit/theme/alg_typography.dart';

/// Чья сессия на устройстве.
enum AccountCardVariant {
  /// Аккаунт: аватар в тинте акцента, почта и «Аккаунт с …».
  account,

  /// Гость: нейтральный аватар `person` контуром, «Вы вошли как гость».
  guest,
}

/// Карточка «кто вошёл» сверху профиля S11 (SPEC AG-0032 §2–3).
///
/// Стекло, аватар 48 с иконкой 24, [title] `rowStrong` в одну строку —
/// длинная почта режется многоточием; [subtitle] `caption` — необязателен:
/// без сети подписи у аккаунта нет. Не нажимается.
class AccountCard extends StatelessWidget {
  const AccountCard({
    required this.title,
    this.subtitle,
    this.variant = AccountCardVariant.account,
    super.key,
  });

  static const EdgeInsets _padding = EdgeInsets.all(14);
  static const double _avatarSize = 48;
  static const double _iconSize = 24;
  static const double _gap = 12;
  static const double _subtitleGap = 2;

  final String title;
  final String? subtitle;
  final AccountCardVariant variant;

  @override
  Widget build(BuildContext context) {
    final colors = context.alg;
    final caption = subtitle;
    final isGuest = variant == AccountCardVariant.guest;

    return GlassPanel(
      padding: _padding,
      child: Row(
        children: <Widget>[
          Container(
            width: _avatarSize,
            height: _avatarSize,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isGuest
                  ? colors.containerHigh
                  : colors.tintOf(colors.primary),
              border: isGuest ? Border.all(color: colors.outlineVariant) : null,
            ),
            // `person_outline` из SPEC — тот же глиф Material Symbols
            // без заливки: у аккаунта он залит, у гостя — контуром.
            child: Icon(
              AlgIcons.person,
              fill: isGuest ? 0 : 1,
              size: _iconSize,
              color: isGuest ? colors.onSurfaceMuted : colors.accentText,
            ),
          ),
          const SizedBox(width: _gap),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AlgTypography.rowStrong.copyWith(
                    color: colors.onSurface,
                  ),
                ),
                if (caption != null) ...<Widget>[
                  const SizedBox(height: _subtitleGap),
                  Text(
                    caption,
                    style: AlgTypography.caption.copyWith(
                      color: colors.onSurfaceMuted,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
