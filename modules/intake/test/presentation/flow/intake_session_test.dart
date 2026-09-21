import 'package:flutter_test/flutter_test.dart';
import 'package:intake/domain/entities/intake_draft.dart';
import 'package:intake/domain/entities/intake_step.dart';
import 'package:intake/presentation/flow/intake_session.dart';
import 'package:intake/presentation/shared/intake_error.dart';
import 'package:intake/presentation/shared/intake_step_form.dart';

/// Форма-заглушка: сессии важны тип и равенство, а не поля.
class _FormA implements IntakeStepForm<String> {
  const _FormA(this.value);

  final String value;

  @override
  Map<String, IntakeError> validate({required DateTime today}) => const {};

  @override
  IntakeDraft applyTo(IntakeDraft draft) => draft;
}

class _FormB implements IntakeStepForm<String> {
  const _FormB();

  @override
  Map<String, IntakeError> validate({required DateTime today}) => const {};

  @override
  IntakeDraft applyTo(IntakeDraft draft) => draft;
}

void main() {
  late IntakeSession session;

  setUp(() => session = IntakeSession());

  test('до входа — пустой черновик и ни одной формы', () {
    expect(session.draft, const IntakeDraft());
    expect(session.formOf<_FormA>(), isNull);
  });

  test('формы шагов лежат по своему типу', () {
    session
      ..keep(const _FormA('первая'))
      ..keep(const _FormB());

    expect(session.formOf<_FormA>()?.value, 'первая');
    expect(session.formOf<_FormB>(), isNotNull);
  });

  test('форма, переданная общим типом, находится по своему', () {
    const IntakeStepForm<Object> form = _FormA('общий тип');
    session.keep(form);

    expect(session.formOf<_FormA>()?.value, 'общий тип');
  });

  test('следующая правка заменяет форму шага', () {
    session
      ..keep(const _FormA('первая'))
      ..keep(const _FormA('вторая'));

    expect(session.formOf<_FormA>()?.value, 'вторая');
  });

  test(
    'вход в анкету: черновик из хранилища, несохранённые формы сброшены',
    () {
      const stored = IntakeDraft(step: IntakeStep.writ);
      session
        ..keep(const _FormA('старая'))
        ..restore(stored);

      expect(session.draft, stored);
      expect(session.formOf<_FormA>(), isNull);
    },
  );
}
