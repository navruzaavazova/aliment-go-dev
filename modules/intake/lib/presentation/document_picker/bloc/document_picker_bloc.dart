import 'package:common_base/bloc.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:equatable/equatable.dart';
import 'package:intake/domain/catalog_sections.dart';
import 'package:intake/domain/usecases/load_document_catalog_use_case.dart';

part 'document_picker_event.dart';
part 'document_picker_state.dart';

/// Каталог документов подачи S4.5a (AG-0020): группы клиента из `/catalog`
/// и поиск по названию (D60). Документы без шаблона тоже в списке: подавать
/// их человек мог.
///
/// Офлайн с кэшем каталога в формате AG-0020 список открывается; без кэша
/// или с кэшем без групп — ошибка с «Повторить».
class DocumentPickerBloc
    extends BaseBloc<DocumentPickerEvent, DocumentPickerState> {
  DocumentPickerBloc({required this._loadCatalog})
    : super(const DocumentPickerState()) {
    on<DocumentPickerRequestedEvent>(_onRequested);
    on<DocumentPickerQueryChangedEvent>(_onQueryChanged);
  }

  final LoadDocumentCatalogUseCase _loadCatalog;

  Future<void> _onRequested(
    DocumentPickerRequestedEvent event,
    Emitter<DocumentPickerState> emit,
  ) async {
    emit(DocumentPickerState(query: state.query));

    final result = await _loadCatalog(const EmptyUseCaseParams());
    if (isClosed) return;

    result.fold(
      onSuccess: (catalog) => emit(
        DocumentPickerState(
          status: DocumentPickerStatus.loaded,
          catalog: catalog,
          query: state.query,
          visible: catalog.filter(state.query),
        ),
      ),
      onFailure: (failure) => emit(
        DocumentPickerState(
          status: failure is NoConnectionFailure
              ? DocumentPickerStatus.offline
              : DocumentPickerStatus.failed,
          query: state.query,
        ),
      ),
    );
  }

  /// Поиск по мере ввода: десятки строк, пересчёт синхронный, без задержки.
  void _onQueryChanged(
    DocumentPickerQueryChangedEvent event,
    Emitter<DocumentPickerState> emit,
  ) => emit(
    DocumentPickerState(
      status: state.status,
      catalog: state.catalog,
      query: event.query,
      visible: state.catalog?.filter(event.query) ?? const [],
    ),
  );
}
