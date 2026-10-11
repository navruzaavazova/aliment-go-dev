import 'package:alimony_core/domain/ru_region.dart';

/// Справочник субъектов РФ для выбора региона на S4.4 — константа, как
/// производственный календарь (D54): меняется редко, сервер не нужен.
///
/// 89 субъектов по ст. 65 Конституции, Байконура нет — он не субъект.
/// Порядок — по алфавиту без «Республика» в начале названия (макет AG-0024).
/// Состав и коды подтверждаются у клиента (⏳ Q55).
abstract final class RuRegions {
  static const List<RuRegion> all = [
    RuRegion(code: '01', name: 'Республика Адыгея'),
    RuRegion(code: '04', name: 'Республика Алтай'),
    RuRegion(code: '22', name: 'Алтайский край'),
    RuRegion(code: '28', name: 'Амурская область'),
    RuRegion(code: '29', name: 'Архангельская область'),
    RuRegion(code: '30', name: 'Астраханская область'),
    RuRegion(code: '02', name: 'Республика Башкортостан'),
    RuRegion(code: '31', name: 'Белгородская область'),
    RuRegion(code: '32', name: 'Брянская область'),
    RuRegion(code: '03', name: 'Республика Бурятия'),
    RuRegion(code: '33', name: 'Владимирская область'),
    RuRegion(code: '34', name: 'Волгоградская область'),
    RuRegion(code: '35', name: 'Вологодская область'),
    RuRegion(code: '36', name: 'Воронежская область'),
    RuRegion(code: '05', name: 'Республика Дагестан'),
    RuRegion(code: '93', name: 'Донецкая Народная Республика'),
    RuRegion(code: '79', name: 'Еврейская автономная область'),
    RuRegion(code: '75', name: 'Забайкальский край'),
    RuRegion(code: '90', name: 'Запорожская область'),
    RuRegion(code: '37', name: 'Ивановская область'),
    RuRegion(code: '06', name: 'Республика Ингушетия'),
    RuRegion(code: '38', name: 'Иркутская область'),
    RuRegion(code: '07', name: 'Кабардино-Балкарская Республика'),
    RuRegion(code: '39', name: 'Калининградская область'),
    RuRegion(code: '08', name: 'Республика Калмыкия'),
    RuRegion(code: '40', name: 'Калужская область'),
    RuRegion(code: '41', name: 'Камчатский край'),
    RuRegion(code: '09', name: 'Карачаево-Черкесская Республика'),
    RuRegion(code: '10', name: 'Республика Карелия'),
    RuRegion(code: '42', name: 'Кемеровская область — Кузбасс'),
    RuRegion(code: '43', name: 'Кировская область'),
    RuRegion(code: '11', name: 'Республика Коми'),
    RuRegion(code: '44', name: 'Костромская область'),
    RuRegion(code: '23', name: 'Краснодарский край'),
    RuRegion(code: '24', name: 'Красноярский край'),
    RuRegion(code: '91', name: 'Республика Крым'),
    RuRegion(code: '45', name: 'Курганская область'),
    RuRegion(code: '46', name: 'Курская область'),
    RuRegion(code: '47', name: 'Ленинградская область'),
    RuRegion(code: '48', name: 'Липецкая область'),
    RuRegion(code: '94', name: 'Луганская Народная Республика'),
    RuRegion(code: '49', name: 'Магаданская область'),
    RuRegion(code: '12', name: 'Республика Марий Эл'),
    RuRegion(code: '13', name: 'Республика Мордовия'),
    RuRegion(code: '77', name: 'Москва'),
    RuRegion(code: '50', name: 'Московская область'),
    RuRegion(code: '51', name: 'Мурманская область'),
    RuRegion(code: '83', name: 'Ненецкий автономный округ'),
    RuRegion(code: '52', name: 'Нижегородская область'),
    RuRegion(code: '53', name: 'Новгородская область'),
    RuRegion(code: '54', name: 'Новосибирская область'),
    RuRegion(code: '55', name: 'Омская область'),
    RuRegion(code: '56', name: 'Оренбургская область'),
    RuRegion(code: '57', name: 'Орловская область'),
    RuRegion(code: '58', name: 'Пензенская область'),
    RuRegion(code: '59', name: 'Пермский край'),
    RuRegion(code: '25', name: 'Приморский край'),
    RuRegion(code: '60', name: 'Псковская область'),
    RuRegion(code: '61', name: 'Ростовская область'),
    RuRegion(code: '62', name: 'Рязанская область'),
    RuRegion(code: '63', name: 'Самарская область'),
    RuRegion(code: '78', name: 'Санкт-Петербург'),
    RuRegion(code: '64', name: 'Саратовская область'),
    RuRegion(code: '14', name: 'Республика Саха (Якутия)'),
    RuRegion(code: '65', name: 'Сахалинская область'),
    RuRegion(code: '66', name: 'Свердловская область'),
    RuRegion(code: '92', name: 'Севастополь'),
    RuRegion(code: '15', name: 'Республика Северная Осетия — Алания'),
    RuRegion(code: '67', name: 'Смоленская область'),
    RuRegion(code: '26', name: 'Ставропольский край'),
    RuRegion(code: '68', name: 'Тамбовская область'),
    RuRegion(code: '16', name: 'Республика Татарстан'),
    RuRegion(code: '69', name: 'Тверская область'),
    RuRegion(code: '70', name: 'Томская область'),
    RuRegion(code: '71', name: 'Тульская область'),
    RuRegion(code: '17', name: 'Республика Тыва'),
    RuRegion(code: '72', name: 'Тюменская область'),
    RuRegion(code: '18', name: 'Удмуртская Республика'),
    RuRegion(code: '73', name: 'Ульяновская область'),
    RuRegion(code: '27', name: 'Хабаровский край'),
    RuRegion(code: '19', name: 'Республика Хакасия'),
    RuRegion(code: '86', name: 'Ханты-Мансийский автономный округ — Югра'),
    RuRegion(code: '95', name: 'Херсонская область'),
    RuRegion(code: '74', name: 'Челябинская область'),
    RuRegion(code: '20', name: 'Чеченская Республика'),
    RuRegion(code: '21', name: 'Чувашская Республика'),
    RuRegion(code: '87', name: 'Чукотский автономный округ'),
    RuRegion(code: '89', name: 'Ямало-Ненецкий автономный округ'),
    RuRegion(code: '76', name: 'Ярославская область'),
  ];

  static final Map<String, RuRegion> _byCode = {
    for (final region in all) region.code: region,
  };

  /// Регион по коду; неизвестный код — `null`.
  static RuRegion? byCode(String code) => _byCode[code];

  /// Поиск по подстроке названия без учёта регистра и `ё`/`е` и по началу
  /// кода. Пустой запрос — весь список.
  static List<RuRegion> search(String query) {
    final needle = _normalize(query.trim());
    if (needle.isEmpty) return all;

    return all
        .where(
          (region) =>
              region.code.startsWith(needle) ||
              _normalize(region.name).contains(needle),
        )
        .toList(growable: false);
  }

  static String _normalize(String value) =>
      value.toLowerCase().replaceAll('ё', 'е');
}
