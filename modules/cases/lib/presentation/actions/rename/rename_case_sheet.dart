import 'package:cases/domain/usecases/rename_case_use_case.dart';
import 'package:cases/presentation/actions/rename/bloc/rename_case_bloc.dart';
import 'package:cases/presentation/actions/rename/rename_outcome.dart';
import 'package:common_base/bloc.dart';
import 'package:common_base/localization.dart';
import 'package:flutter/material.dart';
import 'package:ui_kit/ui_kit.dart';

/// Шит «Название дела» (SPEC AG-0031 §2, кадры `rename`, `rename-error`).
///
/// Блок создаёт `createBloc` — фабрика из `_screen.dart` экрана, который
/// открыл шит: контейнер трогают только там. Итог — [RenameOutcome];
/// `null` — закрыли без изменений.
class RenameCaseSheet extends StatefulWidget {
  const RenameCaseSheet({super.key});

  static Future<RenameOutcome?> show(
    BuildContext context, {
    required RenameCaseBloc Function() createBloc,
  }) => SheetFrame.show<RenameOutcome>(
    context,
    builder: (_) => BlocProvider<RenameCaseBloc>(
      create: (_) => createBloc(),
      child: const RenameCaseSheet(),
    ),
  );

  @override
  State<RenameCaseSheet> createState() => _RenameCaseSheetState();
}

class _RenameCaseSheetState extends State<RenameCaseSheet>
    with AddEventStateful<RenameCaseSheet, RenameCaseBloc, RenameCaseEvent> {
  static const double _linkGap = 4;
  static const double _buttonGap = 8;

  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    final text = context.read<RenameCaseBloc>().state.initial;
    // Текст выделен целиком: чаще название пишут заново (кадр `rename`).
    _controller = TextEditingController(text: text)
      ..selection = TextSelection(baseOffset: 0, extentOffset: text.length);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onCommand(BuildContext context, RenameCaseCommand command) {
    final locale = context.locale;

    switch (command) {
      case RenameCaseDoneCommand(:final renamed):
        Navigator.of(context).pop(RenameDone(renamed));
      case RenameCaseFailedCommand(:final retry):
        Toast(
          icon: AlgIcons.error,
          tone: ToastTone.error,
          text: locale.caseRenameFailed,
          actionLabel: locale.commonRetry,
          onAction: () => add(retry),
        ).show(context);
      case RenameCaseArchivedCommand():
        Toast(
          icon: AlgIcons.error,
          tone: ToastTone.error,
          text: locale.commonCaseArchivedElsewhere,
        ).show(context);
        Navigator.of(context).pop(const RenameCaseArchived());
    }
  }

  @override
  Widget build(BuildContext context) {
    final locale = context.locale;

    return UiCommandsConsumer<RenameCaseBloc, RenameCaseCommand>(
      listener: _onCommand,
      child: BlocBuilder<RenameCaseBloc, RenameCaseState>(
        builder: (context, state) => Padding(
          // Шит едет над клавиатурой: поле и кнопка видны при вводе.
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: SheetFrame(
            title: locale.caseRenameTitle,
            closeSemanticsLabel: locale.kitA11yClose,
            onClose: () => Navigator.of(context).pop(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                AppTextField(
                  controller: _controller,
                  label: locale.caseRenameLabel,
                  helperText: locale.caseRenameHelper,
                  autofocus: true,
                  readOnly: state.isSaving,
                  textInputAction: TextInputAction.done,
                  inputFormatters: const [
                    CodePointLengthFormatter(RenameCaseUseCase.maxLength),
                  ],
                  onChanged: (text) => add(RenameCaseTextChanged(text)),
                  onSubmitted: (_) {
                    if (state.canSave) add(const RenameCaseSaved());
                  },
                ),
                if (state.hasCustomTitle) ...<Widget>[
                  const SizedBox(height: _linkGap),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TextLink(
                      label: locale.caseRenameRestore,
                      onTap: state.isSaving
                          ? null
                          : () => add(const RenameCaseRestored()),
                    ),
                  ),
                ],
                const SizedBox(height: _buttonGap),
                AppButton(
                  label: locale.caseRenameSave,
                  variant: ButtonVariant.primaryGlow,
                  isLoading: state.isSaving,
                  onTap: state.canSave
                      ? () => add(const RenameCaseSaved())
                      : null,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
