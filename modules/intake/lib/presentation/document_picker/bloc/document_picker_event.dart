part of 'document_picker_bloc.dart';

sealed class DocumentPickerEvent extends BaseEvent {
  const DocumentPickerEvent();
}

/// Вход на экран и «Повторить».
final class DocumentPickerRequestedEvent extends DocumentPickerEvent {
  const DocumentPickerRequestedEvent();
}

/// Текст поиска изменился, в том числе очищен крестиком.
final class DocumentPickerQueryChangedEvent extends DocumentPickerEvent {
  const DocumentPickerQueryChangedEvent(this.query);

  final String query;
}
