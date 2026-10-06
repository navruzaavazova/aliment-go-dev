import 'package:common_base/bloc.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:equatable/equatable.dart';
import 'package:intake/domain/usecases/load_catalog_use_case.dart';
import 'package:reference/reference.dart';

part 'document_picker_event.dart';
part 'document_picker_state.dart';

/// Временный выбор документа подачи — плоский список каталога в его
/// порядке, пока нет каталога S4.5a (AG-0020). Документы без шаблона тоже
/// в списке: подавать их человек мог.
///
/// Офлайн с кэшем каталога список открывается; без кэша — ошибка
/// с «Повторить».
class DocumentPickerBloc
    extends BaseBloc<DocumentPickerEvent, DocumentPickerState> {
  DocumentPickerBloc({required this._loadCatalog})
    : super(const DocumentPickerState()) {
    on<DocumentPickerRequestedEvent>(_onRequested);
  }

  final LoadCatalogUseCase _loadCatalog;

  Future<void> _onRequested(
    DocumentPickerRequestedEvent event,
    Emitter<DocumentPickerState> emit,
  ) async {
    emit(const DocumentPickerState());

    final result = await _loadCatalog(const <String>{});
    if (isClosed) return;

    result.fold(
      onSuccess: (catalog) => emit(
        DocumentPickerState(
          status: DocumentPickerStatus.loaded,
          items: catalog.items,
        ),
      ),
      onFailure: (failure) => emit(
        DocumentPickerState(
          status: failure is NoConnectionFailure
              ? DocumentPickerStatus.offline
              : DocumentPickerStatus.failed,
        ),
      ),
    );
  }
}
