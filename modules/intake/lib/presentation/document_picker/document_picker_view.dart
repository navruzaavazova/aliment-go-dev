import 'dart:async';

import 'package:common_base/bloc.dart';
import 'package:common_base/localization.dart';
import 'package:flutter/material.dart';
import 'package:intake/presentation/document_picker/bloc/document_picker_bloc.dart';
import 'package:intake/router/document_picker_router.dart';
import 'package:ui_kit/ui_kit.dart';

/// Временный выбор документа подачи (вместо S4.5a до AG-0020): плоский
/// список названий каталога, без групп, поиска и «своими словами». Макета
/// нет — заголовок как у каталога S4.5a, подзаголовок-контекст «Подача»,
/// строки — радио `SheetOptionRow`;
/// у документа формы («Изменить») радио отмечено.
class DocumentPickerView extends StatelessWidget {
  const DocumentPickerView({required this.router, this.currentId, super.key});

  final DocumentPickerRouter router;
  final String? currentId;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        SafeArea(
          bottom: false,
          child: ScreenHeader(
            title: context.locale.intakeDocumentPickerTitle,
            // Контекст — подача: выбор открыт из S4.5 или из формы.
            subtitle: context.locale.intakeSubmissionFormTitle,
            onLeadingTap: () => router.close(context),
          ),
        ),
        Expanded(
          child: BlocBuilder<DocumentPickerBloc, DocumentPickerState>(
            builder: (context, state) => switch (state.status) {
              DocumentPickerStatus.loading => Center(
                child: Spinner(color: context.alg.primary),
              ),
              DocumentPickerStatus.offline ||
              DocumentPickerStatus.failed => _PickerError(
                isOffline: state.status == DocumentPickerStatus.offline,
              ),
              DocumentPickerStatus.loaded => _PickerList(
                state: state,
                currentId: currentId,
                router: router,
              ),
            },
          ),
        ),
      ],
    ),
  );
}

class _PickerList extends StatelessWidget {
  const _PickerList({
    required this.state,
    required this.currentId,
    required this.router,
  });

  static const double _gap = 6;

  final DocumentPickerState state;
  final String? currentId;
  final DocumentPickerRouter router;

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: ListView.separated(
      padding: AlgLayout.scrollPadding.copyWith(bottom: AlgLayout.screenGap),
      itemCount: state.items.length,
      separatorBuilder: (_, _) => const SizedBox(height: _gap),
      itemBuilder: (context, index) {
        final item = state.items[index];

        return SheetOptionRow(
          label: item.title,
          selected: item.id == currentId,
          onTap: () => unawaited(router.pick(context, item)),
        );
      },
    ),
  );
}

/// Каталог не загрузился и кэша нет — как ошибка банка вопросов на S7.
class _PickerError extends StatelessWidget {
  const _PickerError({required this.isOffline});

  final bool isOffline;

  @override
  Widget build(BuildContext context) {
    final locale = context.locale;

    return SafeArea(
      top: false,
      child: Center(
        child: SingleChildScrollView(
          child: EmptyState(
            illustration: EmptyKind.offline,
            title: locale.intakeDocumentPickerErrorTitle,
            text: isOffline
                ? locale.commonNoConnection
                : locale.commonSomethingWentWrong,
            actionLabel: locale.commonRetry,
            onAction: () => context.read<DocumentPickerBloc>().add(
              const DocumentPickerRequestedEvent(),
            ),
          ),
        ),
      ),
    );
  }
}
