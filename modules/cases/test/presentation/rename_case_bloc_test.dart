import 'package:case_data/case_data.dart';
import 'package:cases/domain/usecases/rename_case_use_case.dart';
import 'package:cases/presentation/actions/rename/bloc/rename_case_bloc.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../support/cases_fixture.dart';
import '../support/cases_harness.dart';

void main() {
  late MockRenameCase rename;

  setUpAll(
    () => registerFallbackValue(const RenameCaseParams(caseId: 'c', title: '')),
  );

  setUp(() => rename = MockRenameCase());

  RenameCaseBloc build({bool hasCustomTitle = false}) => RenameCaseBloc(
    caseId: 'a',
    rename: rename,
    title: 'Пристав бездействует',
    hasCustomTitle: hasCustomTitle,
  );

  List<RenameCaseCommand> record(RenameCaseBloc bloc) {
    final commands = <RenameCaseCommand>[];
    bloc.uiCommandsStream.listen(commands.add);

    return commands;
  }

  test('«Сохранить» неактивна, пока текст не изменился', () async {
    final bloc = build();
    expect(bloc.state.canSave, isFalse);

    bloc.add(const RenameCaseTextChanged('Мой иск'));
    await pumpEventQueue();
    expect(bloc.state.canSave, isTrue);

    bloc.add(const RenameCaseTextChanged('Пристав бездействует'));
    await pumpEventQueue();
    expect(bloc.state.canSave, isFalse);
  });

  test('пробелы по краям — не правка', () async {
    final bloc = build()
      ..add(const RenameCaseTextChanged('Пристав бездействует '));
    await pumpEventQueue();

    expect(bloc.state.canSave, isFalse);
  });

  test('длиннее предела — «Сохранить» неактивна', () async {
    final bloc = build()
      ..add(RenameCaseTextChanged('я' * (RenameCaseUseCase.maxLength + 1)));
    await pumpEventQueue();
    expect(bloc.state.canSave, isFalse);

    bloc.add(RenameCaseTextChanged('я' * RenameCaseUseCase.maxLength));
    await pumpEventQueue();
    expect(bloc.state.canSave, isTrue);
  });

  test('сохранено — команда с делом из ответа', () async {
    final renamed = caseEntity(id: 'a');
    when(() => rename(any())).thenAnswer((_) async => Result.success(renamed));
    final bloc = build();
    final commands = record(bloc);

    bloc
      ..add(const RenameCaseTextChanged('Мой иск'))
      ..add(const RenameCaseSaved());
    await pumpEventQueue();

    verify(() => rename(const RenameCaseParams(caseId: 'a', title: 'Мой иск')))
        .called(1);
    expect(
      commands.single,
      isA<RenameCaseDoneCommand>().having((c) => c.renamed, 'renamed', renamed),
    );
  });

  test('«Вернуть название из плана» — запрос с null', () async {
    when(() => rename(any()))
        .thenAnswer((_) async => Result.success(caseEntity(id: 'a')));
    build(hasCustomTitle: true).add(const RenameCaseRestored());
    await pumpEventQueue();

    verify(() => rename(const RenameCaseParams(caseId: 'a', title: null)))
        .called(1);
  });

  test('сеть — шит остаётся, текст на месте, «Повторить» (Д-109)', () async {
    when(() => rename(any()))
        .thenAnswer((_) async => Result.failure(const NoConnectionFailure()));
    final bloc = build();
    final commands = record(bloc);

    bloc
      ..add(const RenameCaseTextChanged('Мой иск'))
      ..add(const RenameCaseSaved());
    await pumpEventQueue();

    expect(bloc.state.text, 'Мой иск');
    expect(bloc.state.isSaving, isFalse);
    expect(
      commands.single,
      isA<RenameCaseFailedCommand>().having(
        (c) => c.retry,
        'retry',
        const RenameCaseSaved(),
      ),
    );
  });

  test('409 case_archived — закрыть с тостом Д-112', () async {
    when(() => rename(any()))
        .thenAnswer((_) async => Result.failure(const CaseArchivedFailure()));
    final bloc = build();
    final commands = record(bloc);

    bloc
      ..add(const RenameCaseTextChanged('Мой иск'))
      ..add(const RenameCaseSaved());
    await pumpEventQueue();

    expect(commands.single, isA<RenameCaseArchivedCommand>());
  });
}
