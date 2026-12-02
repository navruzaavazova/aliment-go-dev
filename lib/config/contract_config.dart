/// Версия контракта, с которой собрано приложение: уходит в каждый запрос
/// заголовком `X-Contract-Version`, ниже минимума сервера — `426` и блок
/// обновления (D70).
///
/// Источник — `contract/VERSION` (AG-0055, D88); здесь копия, совпадение
/// держит `tool/contract_test/test/version_test.dart`.
const String appContractVersion = '0.2';
