/// Пункт шита «Действия с делом» (SPEC AG-0031 §1).
enum CaseAction {
  rename,
  archive,
  restore,
  delete,

  /// Анкета без дела — удаляется только с устройства (Д-107).
  deleteDraft;

  /// Деструктивный — тон `error`, последним, грань перед ним.
  bool get isDestructive => this == delete || this == deleteDraft;
}
