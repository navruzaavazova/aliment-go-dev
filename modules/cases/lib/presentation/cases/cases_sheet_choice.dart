import 'package:cases/domain/entities/now_item.dart';

/// Что выбрали в шите: кнопку повода или карточку дела.
sealed class CasesSheetChoice {
  const CasesSheetChoice(this.item);

  final NowItem item;
}

/// Кнопка — прямо к поводу.
final class CasesSheetAction extends CasesSheetChoice {
  const CasesSheetAction(super.item);
}

/// Карточка вне кнопки — S3 дела.
final class CasesSheetCase extends CasesSheetChoice {
  const CasesSheetCase(super.item);
}
