/// UI-кит alimentgo на базе Olamiz DS (D40): тема (`AlgColors`,
/// `AlgTypography`, `AlgShapes`, `AlgLayout`, `AlgIcons`) и компоненты.
///
/// Единственный дом стилей приложения: экраны берут готовый виджет и токены,
/// а не задают цвет и шрифт напрямую (`tool/check_ui_kit.dart`). Галерея
/// компонентов живёт в отдельном бареле `gallery.dart`: экраны её не импортируют,
/// вход в неё — только из дебаг-меню.
library;

export 'theme/alg_colors.dart';
export 'theme/alg_icons.dart';
export 'theme/alg_layout.dart';
export 'theme/alg_shapes.dart';
export 'theme/alg_theme.dart';
export 'theme/alg_theme_context.dart';
export 'theme/alg_typography.dart';
