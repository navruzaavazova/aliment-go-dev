import 'package:alimony_core/models/alimony.dart';
import 'package:alimony_core/models/bailiff_work.dart';
import 'package:alimony_core/models/child.dart';
import 'package:alimony_core/models/creditor.dart';
import 'package:alimony_core/models/debt.dart';
import 'package:alimony_core/models/debtor.dart';
import 'package:alimony_core/models/debtor_profile.dart';
import 'package:alimony_core/models/enforcement.dart';
import 'package:alimony_core/models/liability.dart';
import 'package:alimony_core/models/situation.dart';
import 'package:alimony_core/models/submission.dart';
import 'package:alimony_core/models/writ.dart';
import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';

part 'facts.g.dart';

/// Версия схемы фактов. До появления `contract/` схема правится на месте,
/// каждое изменение — записью в `docs/decisions.md` (D44).
///
/// Константа верхнего уровня, а не поле класса: на неё ссылается значение
/// по умолчанию в сгенерированном `fromJson`, и из `.g.dart` статика класса
/// не видна.
const currentFactsSchemaVersion = 1;

/// Состояние дела (D5) — то, что приложение знает о ситуации взыскателя.
///
/// Read-модель ответа сервера: её читают экраны и рендер документов.
/// **Патч из неё не собирается.** В фактах три состояния поля, а не два (D44):
/// значение, `null` — «не знаю», отсутствие ключа — «не заполнял»; `toJson`
/// различить их не умеет — он пишет `null` в обоих случаях. Merge-patch
/// (RFC 7396) собирает маппер анкеты из своего черновика.
///
/// Ветки, которых анкета не касается — `property`, `payments` и другие, —
/// в модели ещё нет: при разборе ответа они теряются. `liability`,
/// `debtor_profile` и `bailiff_work` разобраны частично — только поля шага
/// S4.6 (AG-0025), остальное в них тоже теряется. Это безопасно, пока факты
/// правит только анкета; ход (`turn`) придёт со своими задачами (D46).
/// `situation` разобран частично — ради «Изменить ответ» на S8 (AG-0015).
@JsonSerializable(fieldRename: FieldRename.snake, explicitToJson: true)
class Facts extends Equatable {
  const Facts({
    this.schemaVersion = currentFactsSchemaVersion,
    this.creditor,
    this.debtor,
    this.children = const [],
    this.writ,
    this.alimony,
    this.enforcement,
    this.debt,
    this.liability,
    this.debtorProfile,
    this.bailiffWork,
    this.submissions = const [],
    this.situation,
  });

  factory Facts.fromJson(Map<String, dynamic> json) => _$FactsFromJson(json);

  final int schemaVersion;
  final Creditor? creditor;
  final Debtor? debtor;

  /// Порядок — порядок ввода в анкете: он совпадает с порядком в шапке документа.
  final List<Child> children;

  final Writ? writ;
  final Alimony? alimony;
  final Enforcement? enforcement;
  final Debt? debt;
  final Liability? liability;
  final DebtorProfile? debtorProfile;
  final BailiffWork? bailiffWork;
  final List<Submission> submissions;
  final Situation? situation;

  Map<String, dynamic> toJson() => _$FactsToJson(this);

  @override
  List<Object?> get props => [
    schemaVersion,
    creditor,
    debtor,
    children,
    writ,
    alimony,
    enforcement,
    debt,
    liability,
    debtorProfile,
    bailiffWork,
    submissions,
    situation,
  ];
}
