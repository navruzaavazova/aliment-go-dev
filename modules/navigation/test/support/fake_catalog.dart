import 'package:common_base/di.dart';
import 'package:reference/reference.dart';

/// Каталог без сети для тестов графа: два документа, второй — по 5.35.1
/// КоАП. S4.5 и выбор документа подачи читают его (AG-0019).
class FakeCatalogRepository implements CatalogRepository {
  static const calc = CatalogItem(
    id: 'pet_debt_calc',
    title: 'Ходатайство о расчёте задолженности',
    hasTemplate: true,
    category: 'base_petitions',
  );
  static const koap = CatalogItem(
    id: 'req_koap_5_35_1',
    title: 'Заявление по 5.35.1 КоАП',
    hasTemplate: true,
    category: 'koap_5_35_1',
  );

  @override
  Future<Catalog> get({
    Set<String> ensureIds = const {},
    bool requireGroups = false,
  }) async => Catalog(
    version: 'v-test',
    items: const [calc, koap],
    groups: [
      CatalogGroup(
        code: 'base_petitions',
        title: 'Базовый алгоритм — ходатайства',
        templateIds: [calc.id],
      ),
      CatalogGroup(
        code: 'koap_5_35_1',
        title: '5.35.1 КоАП РФ',
        templateIds: [koap.id],
      ),
    ],
  );
}

/// Подменить каталог корневого скоупа — после `setUpNavigationDi`.
void useFakeCatalog() => GetIt.instance
  ..unregister<CatalogRepository>()
  ..registerFactory<CatalogRepository>(FakeCatalogRepository.new);
