import 'dart:async';

import 'package:alimony_core/alimony_core.dart';
import 'package:common_base/bloc.dart';
import 'package:common_base/localization.dart';
import 'package:flutter/material.dart';
import 'package:intake/presentation/region_picker/bloc/region_picker_bloc.dart';
import 'package:intake/router/region_picker_router.dart';
import 'package:ui_kit/ui_kit.dart';

/// Выбор региона S4.4 (макет AG-0024): поиск над списком субъектов, строки
/// «название + код», текущий отмечен. Тап по строке сразу отдаёт код
/// роутеру. Пустой поиск — «Ничего не нашлось» со сбросом запроса.
class RegionPickerView extends StatefulWidget {
  const RegionPickerView({required this.router, this.currentCode, super.key});

  final RegionPickerRouter router;
  final String? currentCode;

  @override
  State<RegionPickerView> createState() => _RegionPickerViewState();
}

class _RegionPickerViewState extends State<RegionPickerView> {
  /// Свой контроллер: «Сбросить поиск» чистит и поле, не только запрос.
  final TextEditingController _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _query(String query) => context.read<RegionPickerBloc>().add(
    RegionPickerQueryChangedEvent(query),
  );

  void _resetSearch() {
    _search.clear();
    _query('');
  }

  @override
  Widget build(BuildContext context) {
    final locale = context.locale;

    return Scaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          SafeArea(
            bottom: false,
            child: ScreenHeader(
              title: locale.intakeRegionPickerTitle,
              subtitle: locale.intakeRegionPickerSubtitle,
              onLeadingTap: () => widget.router.close(context),
            ),
          ),
          Padding(
            padding: AlgLayout.scrollPadding.copyWith(
              bottom: AlgLayout.screenGap,
            ),
            child: SearchField(
              controller: _search,
              hint: locale.intakeRegionPickerSearchHint,
              clearLabel: locale.intakeRegionPickerSearchClear,
              onChanged: _query,
            ),
          ),
          Expanded(
            child: BlocBuilder<RegionPickerBloc, RegionPickerState>(
              builder: (context, state) => state.visible.isEmpty
                  ? _SearchEmpty(onReset: _resetSearch)
                  : _RegionList(
                      regions: state.visible,
                      currentCode: widget.currentCode,
                      onPick: (code) => widget.router.pick(context, code),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RegionList extends StatefulWidget {
  const _RegionList({
    required this.regions,
    required this.currentCode,
    required this.onPick,
  });

  final List<RuRegion> regions;
  final String? currentCode;
  final ValueChanged<String> onPick;

  @override
  State<_RegionList> createState() => _RegionListState();
}

class _RegionListState extends State<_RegionList> {
  static const EdgeInsets _panelPadding = EdgeInsets.symmetric(
    horizontal: 8,
    vertical: 6,
  );

  /// Отмеченная строка — к ней прокрутка при открытии с выбранным регионом.
  final GlobalKey _currentKey = GlobalKey();

  @override
  void initState() {
    super.initState();

    // Один раз, при появлении списка: поиск прокрутку не повторяет.
    if (widget.currentCode != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _revealCurrent());
    }
  }

  void _revealCurrent() {
    final target = _currentKey.currentContext;
    if (!mounted || target == null) return;

    unawaited(Scrollable.ensureVisible(target, alignment: 0.5));
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: SingleChildScrollView(
      padding: AlgLayout.scrollPadding.copyWith(bottom: AlgLayout.screenGap),
      child: GlassPanel(
        padding: _panelPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            for (final region in widget.regions)
              SheetOptionRow(
                key: region.code == widget.currentCode ? _currentKey : null,
                label: region.name,
                trailing: region.code,
                selected: region.code == widget.currentCode,
                onTap: () => widget.onPick(region.code),
              ),
          ],
        ),
      ),
    ),
  );
}

/// Ничего не нашлось — выход: сбросить поиск.
class _SearchEmpty extends StatelessWidget {
  const _SearchEmpty({required this.onReset});

  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    final locale = context.locale;

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        child: EmptyState(
          title: locale.intakeRegionPickerEmptyTitle,
          text: locale.intakeRegionPickerEmptyText,
          actionLabel: locale.intakeRegionPickerEmptyAction,
          onAction: onReset,
        ),
      ),
    );
  }
}
