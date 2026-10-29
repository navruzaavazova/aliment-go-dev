import 'package:equatable/equatable.dart';

/// Версия текста дисклеймера S0 и его отметок.
///
/// **Поднять при правке текста S0**: согласие с прежней версией перестаёт
/// считаться, и S0 показывается снова (SPEC §2).
///
/// - 1 — черновик описания (AG-0006);
/// - 2 — описание от клиента (Q25, AG-0016).
const int currentDisclaimerVersion = 2;

/// Редакция политики конфиденциальности — «редакция от {D}» в её шапке.
///
/// **Поднимать вместе с [currentDisclaimerVersion]**: на S0 соглашаются
/// с политикой, и новая редакция — новый текст согласия (D71). Дата —
/// из макета AG-0032 до текста клиента (⏳ Q26).
final DateTime privacyPolicyEdition = DateTime(2026, 10);

/// Согласие с дисклеймером S0 на этом устройстве: версия текста и когда
/// принято (SPEC §6). Хранится локально и на сервер не уходит (⏳ Q26).
class Consent extends Equatable {
  const Consent({required this.version, required this.acceptedAt});

  final int version;
  final DateTime acceptedAt;

  /// Принято с текущим текстом. Версия выше текущей (приложение откатили)
  /// тоже считается: такой текст пользователь уже видел.
  bool get isCurrent => version >= currentDisclaimerVersion;

  @override
  List<Object?> get props => <Object?>[version, acceptedAt];
}
