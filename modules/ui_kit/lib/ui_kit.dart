/// UI-кит alimentgo на базе Olamiz DS (D40): тема (`AlgColors`,
/// `AlgTypography`, `AlgShapes`, `AlgLayout`, `AlgIcons`) и компоненты.
///
/// Единственный дом стилей приложения: экраны берут готовый виджет и токены,
/// а не задают цвет и шрифт напрямую (`tool/check_ui_kit.dart`). Галерея
/// компонентов живёт в отдельном бареле `gallery.dart`: экраны её не импортируют,
/// вход в неё — только из дебаг-меню.
library;

export 'badges/alg_status_tone.dart';
export 'badges/status_pill.dart';
export 'badges/wait_badge.dart';
export 'buttons/app_button.dart';
export 'buttons/button_pair.dart';
export 'buttons/icon_action.dart';
export 'buttons/icon_circle_button.dart';
export 'buttons/linked_text.dart';
export 'buttons/text_link.dart';
export 'cards/account_card.dart';
export 'cards/call_to_plan.dart';
export 'cards/case_card.dart';
export 'cards/case_card_skeleton.dart';
export 'cards/case_summary_card.dart';
export 'cards/explanation_card.dart';
export 'cards/follow_up_block.dart';
export 'cards/glass_panel.dart';
export 'cards/metric_strip.dart';
export 'cards/now_card.dart';
export 'cards/plan_skeleton.dart';
export 'cards/question_card.dart';
export 'cards/question_year_period_field.dart';
export 'cards/requirements_card.dart';
export 'cards/section_link_card.dart';
export 'cards/step_card.dart';
export 'cards/submission_card.dart';
export 'cards/submission_card_skeleton.dart';
export 'cards/summary_card.dart';
export 'cards/warning_card.dart';
export 'chips/filter_pill.dart';
export 'chips/rule_chips.dart';
export 'chips/segmented_tabs.dart';
export 'controls/app_checkbox.dart';
export 'controls/app_radio.dart';
export 'controls/app_switch.dart';
export 'feedback/alert_card.dart';
export 'feedback/confirm_details_list.dart';
export 'feedback/confirm_dialog.dart';
export 'feedback/empty_state.dart';
export 'feedback/info_banner.dart';
export 'feedback/skeleton_shimmer_line.dart';
export 'feedback/spinner.dart';
export 'feedback/step_progress.dart';
export 'feedback/toast.dart';
export 'inputs/amount_field.dart';
export 'inputs/app_text_area.dart';
export 'inputs/app_text_field.dart';
export 'inputs/code_point_length_formatter.dart';
export 'inputs/date_field.dart';
export 'inputs/field_label.dart';
export 'inputs/otp_field.dart';
export 'inputs/picker_field.dart';
export 'inputs/search_field.dart';
export 'inputs/unknown_answer_field.dart';
export 'lists/checklist_row.dart';
export 'lists/collapsible_section_header.dart';
export 'lists/condition_row.dart';
export 'lists/doc_row.dart';
export 'lists/fact_list.dart';
export 'lists/fact_row.dart';
export 'lists/key_value_list.dart';
export 'lists/link_row.dart';
export 'lists/section_caps.dart';
export 'lists/settings_group.dart';
export 'lists/sheet_action_row.dart';
export 'lists/sheet_option_row.dart';
export 'navigation/root_header.dart';
export 'navigation/screen_header.dart';
export 'sheets/action_menu_sheet.dart';
export 'sheets/action_sheet.dart';
export 'sheets/option_sheet.dart';
export 'sheets/sheet_frame.dart';
export 'sheets/sticky_action_bar.dart';
export 'theme/alg_colors.dart';
export 'theme/alg_icons.dart';
export 'theme/alg_layout.dart';
export 'theme/alg_shapes.dart';
export 'theme/alg_theme.dart';
export 'theme/alg_theme_context.dart';
export 'theme/alg_typography.dart';
