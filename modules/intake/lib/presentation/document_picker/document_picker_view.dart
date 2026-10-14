import 'dart:async';

import 'package:common_base/bloc.dart';
import 'package:common_base/localization.dart';
import 'package:common_base/utils.dart';
import 'package:flutter/material.dart';
import 'package:intake/domain/catalog_sections.dart';
import 'package:intake/presentation/document_picker/bloc/document_picker_bloc.dart';
import 'package:intake/router/document_picker_router.dart';
import 'package:ui_kit/ui_kit.dart';

/// Каталог документов подачи S4.5a (AG-0020): поиск над списком, группы
/// клиента капсом, строки — радио `SheetOptionRow`. Тап по строке сразу
/// отдаёт документ роутеру, липкой кнопки нет. У документа формы
/// («Изменить») радио отмечено во всех его группах, список прокручен
/// к первой. «Своими словами» нет — ⏳ Q48.
class DocumentPickerView extends StatelessWidget {
  const DocumentPickerView({required this.router, this.currentId, super.key});

  final DocumentPickerRouter router;
  final String? currentId;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: BlocBuilder<DocumentPickerBloc, DocumentPickerState>(
      builder: (context, state) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          SafeArea(
            bottom: false,
            child: ScreenHeader(
              title: context.locale.intakeDocumentPickerTitle,
              // Число — из каталога; пока его нет — контекст «Подача»,
              // как до AG-0020: у шапки «назад» подзаголовок обязателен.
              subtitle: state.status == DocumentPickerStatus.loaded
                  ? context.locale.intakeDocumentPickerSubtitle(state.count)
                  : context.locale.intakeSubmissionFormTitle,
              onLeadingTap: () => router.close(context),
            ),
          ),
          Expanded(
            child: switch (state.status) {
              DocumentPickerStatus.loading => Center(
                child: Spinner(color: context.alg.primary),
              ),
              DocumentPickerStatus.offline ||
              DocumentPickerStatus.failed => _PickerError(
                isOffline: state.status == DocumentPickerStatus.offline,
              ),
              DocumentPickerStatus.loaded => _PickerCatalog(
                state: state,
                currentId: currentId,
                router: router,
              ),
            },
          ),
        ],
      ),
    ),
  );
}

/// Поиск закреплён, прокручиваются только группы.
class _PickerCatalog extends StatelessWidget {
  const _PickerCatalog({
    required this.state,
    required this.currentId,
    required this.router,
  });

  final DocumentPickerState state;
  final String? currentId;
  final DocumentPickerRouter router;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: <Widget>[
      Padding(
        padding: AlgLayout.scrollPadding.copyWith(bottom: AlgLayout.screenGap),
        child: SearchField(
          hint: context.locale.intakeDocumentPickerSearchHint,
          clearLabel: context.locale.intakeDocumentPickerSearchClear,
          onChanged: (query) => context.read<DocumentPickerBloc>().add(
            DocumentPickerQueryChangedEvent(query),
          ),
        ),
      ),
      Expanded(
        child: state.visible.isEmpty
            ? const _SearchEmpty()
            : _PickerList(
                sections: state.visible,
                currentId: currentId,
                router: router,
              ),
      ),
    ],
  );
}

class _PickerList extends StatefulWidget {
  const _PickerList({
    required this.sections,
    required this.currentId,
    required this.router,
  });

  final List<CatalogSection> sections;
  final String? currentId;
  final DocumentPickerRouter router;

  @override
  State<_PickerList> createState() => _PickerListState();
}

class _PickerListState extends State<_PickerList> {
  /// Заголовок над группой: `8 · -4` в макете при шаге сетки.
  static const double _capsGapTop = 8;
  static const double _capsGapBottom = 8;

  /// Между строками — как у ответов формы S4.5b: карточки не слипаются.
  static const double _rowGap = 6;

  static const EdgeInsets _panelPadding = EdgeInsets.symmetric(
    horizontal: 8,
    vertical: 6,
  );

  /// Первая отмеченная строка — к ней прокрутка при открытии из «Изменить».
  final GlobalKey _currentKey = GlobalKey();

  @override
  void initState() {
    super.initState();

    // Один раз, при появлении списка: поиск прокрутку не повторяет.
    if (widget.currentId != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _revealCurrent());
    }
  }

  void _revealCurrent() {
    final target = _currentKey.currentContext;
    if (!mounted || target == null) return;

    unawaited(Scrollable.ensureVisible(target, alignment: 0.5));
  }

  @override
  Widget build(BuildContext context) {
    final currentId = widget.currentId;
    // Дубль отмечен во всех группах, ключ — только в первой.
    final currentSection = widget.sections.indexWhere(
      (section) => section.items.any((item) => item.id == currentId),
    );

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: AlgLayout.scrollPadding.copyWith(bottom: AlgLayout.screenGap),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            for (final (index, section) in widget.sections.indexed) ...<Widget>[
              Padding(
                padding: EdgeInsets.only(
                  top: index == 0 ? 0 : AlgLayout.screenGap + _capsGapTop,
                  bottom: _capsGapBottom,
                ),
                child: SectionCaps(title: section.title),
              ),
              GlassPanel(
                padding: _panelPadding,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    for (final item in section.items)
                      SheetOptionRow(
                        key: index == currentSection && item.id == currentId
                            ? _currentKey
                            : null,
                        label: item.title,
                        selected: item.id == currentId,
                        onTap: () =>
                            unawaited(widget.router.pick(context, item)),
                      ),
                  ].divider(const SizedBox(height: _rowGap)),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Пустой поиск — только заголовок: выход — поле поиска над ним (D60).
class _SearchEmpty extends StatelessWidget {
  const _SearchEmpty();

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: SingleChildScrollView(
      child: EmptyState(title: context.locale.intakeDocumentPickerSearchEmpty),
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
