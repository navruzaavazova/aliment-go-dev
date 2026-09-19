import 'package:core_contracts/src/failures/app_failure.dart';
import 'package:core_contracts/src/usecase/base_use_case.dart';

/// Use case приложения: ошибки — только [AppFailure].
///
/// Всё, что не [AppFailure], пробрасывается дальше с исходным стек-трейсом:
/// это баг, а не бизнес-ошибка, и его должен увидеть `BaseBloc.onError`.
abstract class UseCase<T, P> extends BaseUseCase<T, P, AppFailure> {
  const UseCase();

  @override
  AppFailure convertError(Object error, StackTrace stackTrace) {
    if (error is AppFailure) return error;

    Error.throwWithStackTrace(error, stackTrace);
  }
}
