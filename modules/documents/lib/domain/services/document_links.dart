/// Внешние переходы с S9.
///
/// Экран просит открыть сайт, не зная, как это делается: реализация —
/// внешним браузером, не открылось — молча (как `IntakeLinks`).
abstract interface class DocumentLinks {
  /// «Открыть сайт» в плашке ГУФССП — сайт управления региона [site]
  /// (`FsspRegionSite.url`, D65).
  Future<void> openRegionSite(Uri site);
}
