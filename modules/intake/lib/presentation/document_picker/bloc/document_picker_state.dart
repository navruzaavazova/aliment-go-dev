part of 'document_picker_bloc.dart';

enum DocumentPickerStatus {
  loading,
  loaded,

  /// Нет сети, кэша каталога нет.
  offline,

  /// Сервер ответил ошибкой.
  failed,
}

class DocumentPickerState extends Equatable {
  const DocumentPickerState({
    this.status = DocumentPickerStatus.loading,
    this.items = const [],
  });

  final DocumentPickerStatus status;

  /// Документы каталога в его порядке.
  final List<CatalogItem> items;

  @override
  List<Object?> get props => [status, items];
}
