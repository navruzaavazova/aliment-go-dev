import 'package:flutter/material.dart';
import 'package:ui_kit/gallery/gallery_section.dart';
import 'package:ui_kit/gallery/sections/admin_claim_section.dart';
import 'package:ui_kit/gallery/sections/badges_section.dart';
import 'package:ui_kit/gallery/sections/block_sections_section.dart';
import 'package:ui_kit/gallery/sections/blocks_section.dart';
import 'package:ui_kit/gallery/sections/buttons_section.dart';
import 'package:ui_kit/gallery/sections/cases_section.dart';
import 'package:ui_kit/gallery/sections/feedback_section.dart';
import 'package:ui_kit/gallery/sections/form_fields_section.dart';
import 'package:ui_kit/gallery/sections/history_section.dart';
import 'package:ui_kit/gallery/sections/inputs_section.dart';
import 'package:ui_kit/gallery/sections/lists_section.dart';
import 'package:ui_kit/gallery/sections/navigation_section.dart';
import 'package:ui_kit/gallery/sections/patterns_section.dart';
import 'package:ui_kit/gallery/sections/profile_section.dart';
import 'package:ui_kit/gallery/sections/question_cards_section.dart';
import 'package:ui_kit/gallery/sections/special_blocks_section.dart';
import 'package:ui_kit/gallery/sections/step_details_section.dart';
import 'package:ui_kit/gallery/sections/step_help_section.dart';
import 'package:ui_kit/gallery/sections/step_mark_section.dart';
import 'package:ui_kit/gallery/sections/submission_cards_section.dart';
import 'package:ui_kit/gallery/sections/theme_section.dart';
import 'package:ui_kit/theme/alg_shapes.dart';
import 'package:ui_kit/theme/alg_theme.dart';
import 'package:ui_kit/theme/alg_theme_context.dart';
import 'package:ui_kit/theme/alg_typography.dart';

/// Галерея кита: все токены и компоненты в обеих темах — только варианты
/// из SPEC. Открывается из дебаг-меню за гейтом `DebugAvailability` и живёт
/// в отдельном бареле `gallery.dart`, экраны её не импортируют.
///
/// Тексты здесь — хардкод ru, как на дебаг-экране: галерея не для конечных
/// пользователей. Строки самих компонентов при этом идут из ARB — их и видно.
///
/// Переключатель темы работает и без приложения: галерея держит свой выбор
/// и красит себя сама. [onThemeModeChanged] — для приложения, которое захочет
/// хранить выбор; в alimentgo тема приложения пока системная.
class UiKitGalleryScreen extends StatefulWidget {
  const UiKitGalleryScreen({
    this.themeMode = ThemeMode.system,
    this.onThemeModeChanged,
    super.key,
  });

  final ThemeMode themeMode;
  final ValueChanged<ThemeMode>? onThemeModeChanged;

  @override
  State<UiKitGalleryScreen> createState() => _UiKitGalleryScreenState();
}

class _UiKitGalleryScreenState extends State<UiKitGalleryScreen> {
  late ThemeMode _themeMode = widget.themeMode;

  void _selectThemeMode(ThemeMode themeMode) {
    setState(() => _themeMode = themeMode);
    widget.onThemeModeChanged?.call(themeMode);
  }

  bool get _isDark => switch (_themeMode) {
    ThemeMode.system =>
      MediaQuery.platformBrightnessOf(context) == Brightness.dark,
    ThemeMode.light => false,
    ThemeMode.dark => true,
  };

  @override
  Widget build(BuildContext context) => Theme(
    data: _isDark ? AlgTheme.dark() : AlgTheme.light(),
    child: Builder(builder: _buildContent),
  );

  Widget _buildContent(BuildContext context) => Scaffold(
    backgroundColor: context.alg.background,
    body: SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          _GalleryHeader(
            themeMode: _themeMode,
            onThemeModeChanged: _selectThemeMode,
          ),
          Expanded(
            child: ListView(
              padding: galleryPadding.copyWith(bottom: 40),
              children: const <Widget>[
                ThemeSection(),
                ButtonsSection(),
                InputsSection(),
                FormFieldsSection(),
                ListsSection(),
                BadgesSection(),
                BlocksSection(),
                PatternsSection(),
                QuestionCardsSection(),
                SpecialBlocksSection(),
                BlockSectionsSection(),
                StepDetailsSection(),
                StepHelpSection(),
                StepMarkSection(),
                AdminClaimSection(),
                SubmissionCardsSection(),
                CasesSection(),
                FeedbackSection(),
                ProfileSection(),
                HistorySection(),
                NavigationSection(),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

/// Шапка галереи: название и выбор темы.
///
/// Переключатель собран здесь, а не на `SegmentedTabs` кита: галерея должна
/// открываться и тогда, когда компонент кита сломан — иначе смотреть поломку
/// будет негде.
class _GalleryHeader extends StatelessWidget {
  const _GalleryHeader({
    required this.themeMode,
    required this.onThemeModeChanged,
  });

  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeModeChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.alg;

    return Padding(
      padding: galleryPadding.copyWith(top: 12, bottom: 4),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text(
              'Кит alimentgo',
              style: AlgTypography.h1.copyWith(color: colors.onSurface),
            ),
          ),
          for (final (ThemeMode mode, String label) in _modes)
            Padding(
              padding: const EdgeInsets.only(left: 6),
              child: _ThemeModeButton(
                label: label,
                isSelected: mode == themeMode,
                onTap: () => onThemeModeChanged(mode),
              ),
            ),
        ],
      ),
    );
  }

  static const List<(ThemeMode, String)> _modes = <(ThemeMode, String)>[
    (ThemeMode.system, 'Авто'),
    (ThemeMode.light, 'Светлая'),
    (ThemeMode.dark, 'Тёмная'),
  ];
}

class _ThemeModeButton extends StatelessWidget {
  const _ThemeModeButton({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.alg;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 34,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isSelected
              ? colors.tintOf(colors.primary)
              : colors.neutralTintFill,
          borderRadius: BorderRadius.circular(AlgShapes.radiusPill),
          border: Border.all(
            color: isSelected
                ? colors.borderOf(colors.primary)
                : colors.outlineVariant,
          ),
        ),
        child: Text(
          label,
          style: AlgTypography.hint.copyWith(
            color: isSelected ? colors.accentText : colors.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}
