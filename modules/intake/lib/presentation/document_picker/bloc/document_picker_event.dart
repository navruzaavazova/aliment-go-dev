part of 'document_picker_bloc.dart';

sealed class DocumentPickerEvent extends BaseEvent {
  const DocumentPickerEvent();
}

/// Вход на экран и «Повторить».
final class DocumentPickerRequestedEvent extends DocumentPickerEvent {
  const DocumentPickerRequestedEvent();
}
