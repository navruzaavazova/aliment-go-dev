mixin ExpirableMixin {
  abstract final DateTime expirationDate;

  bool get isExpired => DateTime.now().isAfter(expirationDate);
}
