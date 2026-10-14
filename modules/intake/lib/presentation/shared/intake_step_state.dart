import 'package:equatable/equatable.dart';
import 'package:intake/presentation/shared/intake_error.dart';
import 'package:intake/presentation/shared/intake_step_form.dart';

/// Состояние шага анкеты: форма, ошибки по «Дальше» и сохранение в полёте.
///
/// Общее у S4.1–S4.4 и S4.6: шаги отличаются формой [F] и полями [K], а цикл
/// «правка → Дальше → ошибки или сохранение» у них один.
class IntakeStepState<F extends IntakeStepForm<K>, K extends Object>
    extends Equatable {
  const IntakeStepState({
    required this.form,
    this.errors = const {},
    this.isSaving = false,
  });

  final F form;

  /// Ошибки последнего «Дальше» в порядке полей. Правка поля снимает его
  /// ошибку; остальные висят до следующего «Дальше».
  final Map<K, IntakeError> errors;

  /// «Дальше» нажато, черновик пишется: кнопка крутится, второе нажатие
  /// ничего не делает.
  final bool isSaving;

  IntakeError? errorOf(K field) => errors[field];

  /// Правка поля [field]: новая форма, ошибка этого поля снята.
  IntakeStepState<F, K> edited(F form, {required K field}) =>
      IntakeStepState<F, K>(
        form: form,
        errors: {...errors}..remove(field),
        isSaving: isSaving,
      );

  IntakeStepState<F, K> copyWith({
    F? form,
    Map<K, IntakeError>? errors,
    bool? isSaving,
  }) => IntakeStepState<F, K>(
    form: form ?? this.form,
    errors: errors ?? this.errors,
    isSaving: isSaving ?? this.isSaving,
  );

  @override
  List<Object?> get props => [form, errors, isSaving];
}
